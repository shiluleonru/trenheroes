import {initializeApp} from "firebase-admin/app";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import {setGlobalOptions} from "firebase-functions/v2";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {
  AuthBlockingEvent,
  beforeUserCreated,
  beforeUserSignedIn,
  HttpsError as AuthError,
} from "firebase-functions/v2/identity";
import {onSchedule} from "firebase-functions/v2/scheduler";
import * as logger from "firebase-functions/logger";

import {rejectionReason} from "./domain";

// BLAZE PLAN ONLY. These functions are not deployed while TrenHeroes runs on
// the free Spark plan (firebase.json has no "functions" entry). See
// docs/setup.md "Moving to Blaze" for what they add and how to turn them on.

initializeApp();
const db = getFirestore();

const REGION = "asia-south1";
const CHEERS_TOPIC = "cheers";
setGlobalOptions({region: REGION, maxInstances: 10});

// ---------------------------------------------------------------------------
// Trensians-only access: Auth blocking functions. These run on Google's side
// before any account is created or any ID token is issued, so a non-Trenser
// account can never get a Firebase session, whatever the client does.
// ---------------------------------------------------------------------------

async function isAdminEmail(email: string | undefined): Promise<boolean> {
  if (!email) return false;
  return (await db.collection("admins").doc(email.toLowerCase()).get()).exists;
}

async function gate(event: AuthBlockingEvent) {
  const user = event.data;
  const reason = rejectionReason({
    email: user?.email,
    emailVerified: user?.emailVerified,
    providerId: event.additionalUserInfo?.providerId,
  });
  if (reason) {
    logger.warn("Blocked sign-in", {email: user?.email, reason});
    throw new AuthError("permission-denied", reason);
  }
}

export const beforecreated = beforeUserCreated(gate);
export const beforesignedin = beforeUserSignedIn(gate);

// ---------------------------------------------------------------------------
// Push a notification for each new milestone cheer (cheers are created by the
// admin's app when match figures are saved).
// ---------------------------------------------------------------------------

export const onCheerCreated = onDocumentCreated("cheers/{cheerId}", async (event) => {
  const cheer = event.data?.data();
  if (!cheer) return;
  await getMessaging().send({
    topic: CHEERS_TOPIC,
    notification: {title: `🏏 ${cheer.title}`, body: cheer.detail ?? ""},
    data: {type: "cheer", uid: String(cheer.uid ?? "")},
  });
});

// ---------------------------------------------------------------------------
// Practice reminders to players who have not replied.
// ---------------------------------------------------------------------------

async function remindNonResponders(practiceId: string): Promise<number> {
  const practiceRef = db.collection("practices").doc(practiceId);
  const practice = await practiceRef.get();
  if (!practice.exists) throw new HttpsError("not-found", "No such practice.");

  const replied = new Set(
    (await practiceRef.collection("rsvps").get()).docs.map((d) => d.id));
  const users = await db.collection("users").get();
  const pending = users.docs.filter((u) => !replied.has(u.id));

  const tokenOwners = new Map<string, string>();
  await Promise.all(pending.map(async (u) => {
    const doc = await u.ref.collection("private").doc("messaging").get();
    for (const t of (doc.get("tokens") as string[] | undefined) ?? []) {
      tokenOwners.set(t, u.id);
    }
  }));
  const tokens = [...tokenOwners.keys()];
  if (tokens.length === 0) return 0;

  const when = (practice.get("startsAt") as FirebaseFirestore.Timestamp)
    .toDate()
    .toLocaleString("en-IN", {
      weekday: "short", day: "numeric", month: "short",
      hour: "numeric", minute: "2-digit", timeZone: "Asia/Kolkata",
    });
  const reached = new Set<string>();
  for (let i = 0; i < tokens.length; i += 500) {
    const batch = tokens.slice(i, i + 500);
    const res = await getMessaging().sendEachForMulticast({
      tokens: batch,
      notification: {
        title: "Are you coming to practice?",
        body: `${when} · ${practice.get("venue") ?? ""}. Tap to RSVP.`,
      },
      data: {type: "practice", practiceId},
    });
    res.responses.forEach((r, j) => {
      const token = batch[j];
      const owner = tokenOwners.get(token)!;
      if (r.success) {
        reached.add(owner);
      } else if (r.error?.code === "messaging/registration-token-not-registered") {
        db.collection("users").doc(owner).collection("private").doc("messaging")
          .update({tokens: FieldValue.arrayRemove(token)}).catch(() => undefined);
      }
    });
  }
  await practiceRef.update({lastReminderAt: FieldValue.serverTimestamp()});
  return reached.size;
}

export const sendPracticeReminder = onCall(async (request) => {
  if (!(await isAdminEmail(request.auth?.token.email))) {
    throw new HttpsError("permission-denied", "Only admins can send reminders.");
  }
  const practiceId = request.data?.practiceId;
  if (typeof practiceId !== "string" || practiceId.length === 0) {
    throw new HttpsError("invalid-argument", "practiceId is required.");
  }
  return {sent: await remindNonResponders(practiceId)};
});

/** Every evening, remind non-responders about practices in the next 24h. */
export const dailyPracticeReminder = onSchedule(
  {schedule: "0 18 * * *", timeZone: "Asia/Kolkata"},
  async () => {
    const now = new Date();
    const soon = new Date(now.getTime() + 24 * 60 * 60 * 1000);
    const practices = await db.collection("practices")
      .where("startsAt", ">", now)
      .where("startsAt", "<=", soon)
      .get();
    for (const p of practices.docs) {
      const sent = await remindNonResponders(p.id);
      logger.info("Auto reminder", {practiceId: p.id, sent});
    }
  },
);
