// Firestore rules tests. Run with `npm test` (starts the Firestore emulator).
import {after, before, beforeEach, test} from "node:test";
import {readFileSync} from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {doc, getDoc, getDocs, setDoc, serverTimestamp, updateDoc, deleteDoc, collection, addDoc} from "firebase/firestore";

let env;

const google = (email, extra = {}) => ({
  email,
  email_verified: true,
  firebase: {sign_in_provider: "google.com"},
  ...extra,
});

const arjun = () => env.authenticatedContext("arjun", google("arjun.nair@trenser.com")).firestore();
const captain = () => env.authenticatedContext("cap", google("Captain@trenser.com")).firestore();
const outsider = () => env.authenticatedContext("eve", google("eve@gmail.com")).firestore();
const lookalike = () => env.authenticatedContext("mal", google("mal@trenser.com.evil.io")).firestore();
const passwordUser = () => env.authenticatedContext("pw", {
  email: "pw@trenser.com", email_verified: true, firebase: {sign_in_provider: "password"},
}).firestore();
const approved = () => env.authenticatedContext("ravi", google("ravi.k@gmail.com")).firestore();
const anon = () => env.unauthenticatedContext().firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-trenheroes",
    firestore: {rules: readFileSync("../firestore.rules", "utf8")},
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/arjun"), {name: "Arjun Nair", email: "arjun.nair@trenser.com", stats: {runs: 10}});
    await setDoc(doc(db, "practices/p1"), {title: "Nets", venue: "Office ground", startsAt: new Date()});
    await setDoc(doc(db, "cheers/c1"), {title: "First 100"});
    await setDoc(doc(db, "admins/captain@trenser.com"), {});
    await setDoc(doc(db, "members/ravi.k@gmail.com"), {name: "Ravi K", addedBy: "captain@trenser.com"});
  });
});

test("only Trensians can read anything", async () => {
  await assertSucceeds(getDoc(doc(arjun(), "users/arjun")));
  await assertSucceeds(getDoc(doc(arjun(), "practices/p1")));
  await assertSucceeds(getDoc(doc(arjun(), "cheers/c1")));
  for (const db of [outsider(), lookalike(), passwordUser(), anon()]) {
    await assertFails(getDoc(doc(db, "users/arjun")));
    await assertFails(getDoc(doc(db, "practices/p1")));
    await assertFails(getDoc(doc(db, "cheers/c1")));
  }
});

test("unverified trenser email is refused", async () => {
  const db = env.authenticatedContext("u", {
    email: "x@trenser.com", email_verified: false, firebase: {sign_in_provider: "google.com"},
  }).firestore();
  await assertFails(getDoc(doc(db, "practices/p1")));
});

test("players create their own profile with their own email only", async () => {
  const db = env.authenticatedContext("new1", google("new.one@trenser.com")).firestore();
  await assertFails(setDoc(doc(db, "users/new1"), {name: "N", email: "someone.else@trenser.com"}));
  await assertFails(setDoc(doc(db, "users/new1"), {name: "N", email: "new.one@trenser.com", stats: {runs: 999}}));
  await assertFails(setDoc(doc(db, "users/other"), {name: "N", email: "new.one@trenser.com"}));
  await assertSucceeds(setDoc(doc(db, "users/new1"), {name: "N", email: "new.one@trenser.com", photoUrl: null}));
});

test("players edit profile fields but never stats", async () => {
  await assertSucceeds(updateDoc(doc(arjun(), "users/arjun"), {jersey: "18", playingRole: "All-rounder"}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {stats: {runs: 5000}}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {email: "x@trenser.com"}));
  await assertFails(updateDoc(doc(captain(), "users/arjun"), {jersey: "1"}));
});

test("only admins write stats, and nothing else on someone's profile", async () => {
  await assertSucceeds(updateDoc(doc(captain(), "users/arjun"), {stats: {runs: 112}}));
  await assertSucceeds(updateDoc(doc(captain(), "users/arjun"), {scorecardName: "A Nair"}));
  await assertSucceeds(updateDoc(doc(arjun(), "users/arjun"), {scorecardName: "Arjun N"}));
  await assertFails(updateDoc(doc(outsider(), "users/arjun"), {scorecardName: "x"}));
  await assertFails(updateDoc(doc(captain(), "users/arjun"), {stats: {runs: 1}, name: "X"}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {stats: {runs: 999}}));
});

test("CricHeroes link must point at cricheroes", async () => {
  await assertSucceeds(updateDoc(doc(arjun(), "users/arjun"), {cricHeroesUrl: "https://cricheroes.com/player-profile/1/arjun"}));
  await assertSucceeds(updateDoc(doc(arjun(), "users/arjun"), {cricHeroesUrl: null}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {cricHeroesUrl: "https://evil.io/cricheroes.com"}));
});

test("RSVP: own answer only, valid statuses", async () => {
  await assertSucceeds(setDoc(doc(arjun(), "practices/p1/rsvps/arjun"), {status: "going"}));
  await assertSucceeds(setDoc(doc(arjun(), "practices/p1/rsvps/arjun"), {status: "cant"}));
  await assertFails(setDoc(doc(arjun(), "practices/p1/rsvps/arjun"), {status: "maybe"}));
  await assertFails(setDoc(doc(arjun(), "practices/p1/rsvps/someoneElse"), {status: "going"}));
  await assertFails(setDoc(doc(outsider(), "practices/p1/rsvps/eve"), {status: "going"}));
});

test("only admins schedule practice, mark attendance, enter figures", async () => {
  await assertFails(addDoc(collection(arjun(), "practices"), {title: "x"}));
  await assertFails(updateDoc(doc(arjun(), "practices/p1"), {attended: ["arjun"]}));
  await assertFails(addDoc(collection(arjun(), "matchStats"), {uid: "arjun", runs: 100}));
  await assertSucceeds(addDoc(collection(captain(), "practices"), {title: "Nets"}));
  await assertSucceeds(updateDoc(doc(captain(), "practices/p1"), {attended: ["arjun"], attendanceTaken: true}));
  await assertSucceeds(addDoc(collection(captain(), "matchStats"), {uid: "arjun", runs: 100}));
});

test("only admins correct or remove match figures; players can read them", async () => {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), "matchStats/m1"), {uid: "arjun", runs: 45}));
  await assertSucceeds(getDoc(doc(arjun(), "matchStats/m1")));
  await assertFails(updateDoc(doc(arjun(), "matchStats/m1"), {runs: 100}));
  await assertFails(deleteDoc(doc(arjun(), "matchStats/m1")));
  await assertSucceeds(updateDoc(doc(captain(), "matchStats/m1"), {runs: 54}));
  await assertSucceeds(deleteDoc(doc(captain(), "matchStats/m1")));
});

test("only admins delete a practice and its RSVPs", async () => {
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), "practices/p1/rsvps/ravi"), {status: "going"}));
  await assertFails(deleteDoc(doc(arjun(), "practices/p1/rsvps/ravi")));
  await assertFails(deleteDoc(doc(arjun(), "practices/p1")));
  await assertFails(deleteDoc(doc(approved(), "practices/p1")));
  await assertSucceeds(deleteDoc(doc(captain(), "practices/p1/rsvps/ravi")));
  await assertSucceeds(deleteDoc(doc(captain(), "practices/p1")));
});

test("admin rights come only from the admins list, never from a token claim", async () => {
  const claimOnly = env.authenticatedContext("x", google("x@trenser.com", {admin: true})).firestore();
  await assertFails(addDoc(collection(claimOnly, "practices"), {title: "x"}));
  await assertFails(addDoc(collection(approved(), "practices"), {title: "x"}));
  // A captain's personal Gmail becomes admin once added to admins/ in the console.
  await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "admins/eve@gmail.com"), {}));
  await assertSucceeds(addDoc(collection(outsider(), "practices"), {title: "x"}));
});

test("personal Google accounts get in only once approved", async () => {
  for (const path of ["users/arjun", "practices/p1", "cheers/c1"]) {
    await assertSucceeds(getDoc(doc(approved(), path)));
    await assertFails(getDoc(doc(outsider(), path)));
  }
  await assertSucceeds(setDoc(doc(approved(), "users/ravi"), {name: "Ravi", email: "ravi.k@gmail.com"}));
  await assertSucceeds(setDoc(doc(approved(), "practices/p1/rsvps/ravi"), {status: "going"}));
  // Approval follows the verified email in the token, in any case.
  const upper = env.authenticatedContext("ravi2", google("Ravi.K@Gmail.com")).firestore();
  await assertSucceeds(getDoc(doc(upper, "practices/p1")));
  const unverified = env.authenticatedContext("r3", google("ravi.k@gmail.com", {email_verified: false})).firestore();
  await assertFails(getDoc(doc(unverified, "practices/p1")));
  const password = env.authenticatedContext("r4", {
    email: "ravi.k@gmail.com", email_verified: true, firebase: {sign_in_provider: "password"},
  }).firestore();
  await assertFails(getDoc(doc(password, "practices/p1")));
});

test("approved list: admins manage it, people check only themselves", async () => {
  const entry = {name: "Eve", addedBy: "captain@trenser.com"};
  await assertSucceeds(getDoc(doc(approved(), "members/ravi.k@gmail.com")));
  await assertSucceeds(getDoc(doc(outsider(), "members/eve@gmail.com")));
  await assertFails(getDoc(doc(outsider(), "members/ravi.k@gmail.com")));
  await assertFails(setDoc(doc(outsider(), "members/eve@gmail.com"), {addedBy: "eve@gmail.com"}));
  await assertFails(setDoc(doc(approved(), "members/eve@gmail.com"), {addedBy: "ravi.k@gmail.com"}));
  await assertFails(setDoc(doc(captain(), "members/eve@gmail.com"), {...entry, addedBy: "someone@trenser.com"}));
  await assertFails(setDoc(doc(captain(), "members/Eve@gmail.com"), entry));
  await assertFails(setDoc(doc(captain(), "members/not-an-email"), entry));
  await assertFails(setDoc(doc(captain(), "members/eve@gmail.com"), {...entry, admin: true}));
  await assertSucceeds(setDoc(doc(captain(), "members/eve@gmail.com"), entry));
  await assertSucceeds(getDoc(doc(outsider(), "practices/p1")));
  await assertFails(deleteDoc(doc(approved(), "members/eve@gmail.com")));
  await assertSucceeds(deleteDoc(doc(captain(), "members/eve@gmail.com")));
  await assertFails(getDoc(doc(outsider(), "practices/p1")));
  await assertSucceeds(getDocs(collection(captain(), "members")));
  await assertFails(getDocs(collection(approved(), "members")));
});

test("admins list: players check themselves, admins read it, nobody edits it from the app", async () => {
  await assertSucceeds(getDoc(doc(arjun(), "admins/arjun.nair@trenser.com")));
  await assertSucceeds(getDoc(doc(captain(), "admins/captain@trenser.com")));
  await assertFails(getDoc(doc(arjun(), "admins/captain@trenser.com")));
  await assertFails(getDocs(collection(arjun(), "admins")));
  await assertSucceeds(getDocs(collection(captain(), "admins")));
  await assertSucceeds(getDoc(doc(captain(), "admins/someone@gmail.com")));
  await assertFails(setDoc(doc(arjun(), "admins/arjun.nair@trenser.com"), {}));
  await assertFails(setDoc(doc(captain(), "admins/arjun.nair@trenser.com"), {}));
});

test("cheers: admins create once, players never", async () => {
  const cheer = {uid: "arjun", playerName: "Arjun Nair", title: "Arjun Nair hit their first 50", detail: "52 off 30"};
  await assertFails(setDoc(doc(arjun(), "cheers/arjun_fifty-1"), cheer));
  await assertFails(setDoc(doc(captain(), "cheers/someoneelse_fifty-1"), cheer));
  await assertFails(setDoc(doc(captain(), "cheers/arjun_fifty-1"), {...cheer, extra: 1}));
  await assertSucceeds(setDoc(doc(captain(), "cheers/arjun_fifty-1"), cheer));
  await assertFails(setDoc(doc(captain(), "cheers/arjun_fifty-1"), {...cheer, title: "edited"}));
});

test("push tokens are private to their owner", async () => {
  await assertSucceeds(setDoc(doc(arjun(), "users/arjun/private/messaging"), {tokens: ["t"]}));
  await assertFails(getDoc(doc(captain(), "users/arjun/private/messaging")));
});

test("grounds: everyone reads, admins add Google Maps links only", async () => {
  const ok = {name: "Office ground", mapsUrl: "https://maps.app.goo.gl/AbC123"};
  await assertSucceeds(setDoc(doc(captain(), "grounds/g1"), ok));
  await assertSucceeds(getDoc(doc(arjun(), "grounds/g1")));
  await assertFails(getDoc(doc(outsider(), "grounds/g1")));
  await assertFails(setDoc(doc(arjun(), "grounds/g2"), ok));
  await assertFails(setDoc(doc(captain(), "grounds/g3"), {...ok, mapsUrl: "https://evil.io/maps"}));
  await assertSucceeds(setDoc(doc(captain(), "grounds/g4"), {...ok, mapsUrl: "https://www.google.com/maps/place/Kochi"}));
});

test("access requests: file your own once, admins approve or reject", async () => {
  const req = (extra = {}) => ({name: "Eve", uid: "eve", photoUrl: null, status: "pending", requestedAt: serverTimestamp(), ...extra});
  await assertFails(setDoc(doc(outsider(), "accessRequests/someone@gmail.com"), req()));
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), req({uid: "other"})));
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), req({status: "approved"})));
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), req({admin: true})));
  await assertFails(setDoc(doc(anon(), "accessRequests/eve@gmail.com"), req()));
  await assertSucceeds(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), req()));
  // A request alone gives no access, and can't be edited by the requester.
  await assertFails(getDoc(doc(outsider(), "practices/p1")));
  await assertFails(updateDoc(doc(outsider(), "accessRequests/eve@gmail.com"), {status: "pending", name: "Admin"}));
  await assertFails(deleteDoc(doc(outsider(), "accessRequests/eve@gmail.com")));
  await assertSucceeds(getDoc(doc(outsider(), "accessRequests/eve@gmail.com")));
  // Other players can't see or touch requests.
  await assertFails(getDocs(collection(approved(), "accessRequests")));
  await assertFails(updateDoc(doc(approved(), "accessRequests/eve@gmail.com"), {status: "rejected"}));
  // Admins see, reject, approve.
  await assertSucceeds(getDocs(collection(captain(), "accessRequests")));
  await assertFails(updateDoc(doc(captain(), "accessRequests/eve@gmail.com"), {status: "approved"}));
  await assertSucceeds(updateDoc(doc(captain(), "accessRequests/eve@gmail.com"), {status: "rejected"}));
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), req()));
  await assertSucceeds(setDoc(doc(captain(), "members/eve@gmail.com"), {name: "Eve", addedBy: "captain@trenser.com"}));
  await assertSucceeds(deleteDoc(doc(captain(), "accessRequests/eve@gmail.com")));
  await assertSucceeds(getDoc(doc(outsider(), "practices/p1")));
});

test("blocked emails are shut out, @trenser.com and approved alike", async () => {
  await assertSucceeds(getDoc(doc(arjun(), "practices/p1")));
  await assertSucceeds(getDoc(doc(approved(), "practices/p1")));
  const block = {blockedBy: "captain@trenser.com", blockedAt: serverTimestamp()};
  // Only admins block, and never themselves or with someone else's name.
  await assertFails(setDoc(doc(arjun(), "blocked/ravi.k@gmail.com"), {blockedBy: "arjun.nair@trenser.com"}));
  await assertFails(setDoc(doc(captain(), "blocked/captain@trenser.com"), block));
  await assertFails(setDoc(doc(captain(), "blocked/arjun.nair@trenser.com"), {...block, blockedBy: "x@trenser.com"}));
  await assertFails(setDoc(doc(captain(), "blocked/Arjun.Nair@trenser.com"), block));
  await assertSucceeds(setDoc(doc(captain(), "blocked/arjun.nair@trenser.com"), block));
  await assertSucceeds(setDoc(doc(captain(), "blocked/ravi.k@gmail.com"), block));
  for (const db of [arjun(), approved()]) {
    await assertFails(getDoc(doc(db, "practices/p1")));
    await assertFails(getDoc(doc(db, "users/arjun")));
    await assertFails(setDoc(doc(db, "practices/p1/rsvps/arjun"), {status: "going"}));
  }
  // The blocked person can see that they are blocked, nothing else.
  await assertSucceeds(getDoc(doc(arjun(), "blocked/arjun.nair@trenser.com")));
  await assertFails(getDoc(doc(arjun(), "blocked/ravi.k@gmail.com")));
  await assertFails(getDocs(collection(approved(), "blocked")));
  await assertSucceeds(getDocs(collection(captain(), "blocked")));
  // A blocked admin loses admin rights too.
  await env.withSecurityRulesDisabled((ctx) =>
    setDoc(doc(ctx.firestore(), "blocked/captain@trenser.com"), {blockedBy: "x@trenser.com"}));
  await assertFails(addDoc(collection(captain(), "practices"), {title: "x"}));
  await env.withSecurityRulesDisabled((ctx) => deleteDoc(doc(ctx.firestore(), "blocked/captain@trenser.com")));
  // Unblocking lets them back in.
  await assertFails(deleteDoc(doc(approved(), "blocked/arjun.nair@trenser.com")));
  await assertSucceeds(deleteDoc(doc(captain(), "blocked/arjun.nair@trenser.com")));
  await assertSucceeds(getDoc(doc(arjun(), "practices/p1")));
});

test("profile text fields have sane types and sizes", async () => {
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {department: "x".repeat(61)}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {jersey: {n: 1}}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {playingRole: 7}));
  await assertFails(updateDoc(doc(arjun(), "users/arjun"), {updatedAt: new Date(0)}));
  await assertSucceeds(updateDoc(doc(arjun(), "users/arjun"), {department: "QA", jersey: null, updatedAt: serverTimestamp()}));
  const db = env.authenticatedContext("new2", google("new.two@trenser.com")).firestore();
  const base = {name: "New Two", email: "new.two@trenser.com"};
  await assertFails(setDoc(doc(db, "users/new2"), {...base, name: ""}));
  await assertFails(setDoc(doc(db, "users/new2"), {...base, name: "x".repeat(81)}));
  await assertFails(setDoc(doc(db, "users/new2"), {...base, photoUrl: "https://evil.io/pixel.png"}));
  await assertFails(setDoc(doc(db, "users/new2"), {...base, photoUrl: "http://lh3.googleusercontent.com/a/x"}));
  await assertSucceeds(setDoc(doc(db, "users/new2"), {...base, photoUrl: "https://lh3.googleusercontent.com/a/ACg8oc", createdAt: serverTimestamp()}));
});

test("access requests only carry Google profile photos", async () => {
  const req = {name: "Eve", uid: "eve", status: "pending", requestedAt: serverTimestamp()};
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), {...req, photoUrl: "https://evil.io/track.gif"}));
  await assertFails(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), {...req, photoUrl: "https://lh3.googleusercontent.com.evil.io/a"}));
  await assertSucceeds(setDoc(doc(outsider(), "accessRequests/eve@gmail.com"), {...req, photoUrl: "https://lh3.googleusercontent.com/a/x=s96-c"}));
});

test("RSVPs only for practices that exist", async () => {
  await assertFails(setDoc(doc(arjun(), "practices/nope/rsvps/arjun"), {status: "going"}));
  await assertSucceeds(setDoc(doc(arjun(), "practices/p1/rsvps/arjun"), {status: "going", updatedAt: serverTimestamp()}));
});

test("push token docs stay small", async () => {
  await assertFails(setDoc(doc(arjun(), "users/arjun/private/messaging"), {tokens: Array(11).fill("t")}));
  await assertFails(setDoc(doc(arjun(), "users/arjun/private/messaging"), {junk: "x"}));
});
