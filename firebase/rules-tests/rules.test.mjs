// Firestore rules tests. Run with `npm test` (starts the Firestore emulator).
import {after, before, beforeEach, test} from "node:test";
import {readFileSync} from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {doc, getDoc, setDoc, updateDoc, collection, addDoc} from "firebase/firestore";

let env;

const google = (email, extra = {}) => ({
  email,
  email_verified: true,
  firebase: {sign_in_provider: "google.com"},
  ...extra,
});

const arjun = () => env.authenticatedContext("arjun", google("arjun.nair@trenser.com")).firestore();
const captain = () => env.authenticatedContext("cap", google("captain@trenser.com", {admin: true})).firestore();
const outsider = () => env.authenticatedContext("eve", google("eve@gmail.com")).firestore();
const lookalike = () => env.authenticatedContext("mal", google("mal@trenser.com.evil.io")).firestore();
const passwordUser = () => env.authenticatedContext("pw", {
  email: "pw@trenser.com", email_verified: true, firebase: {sign_in_provider: "password"},
}).firestore();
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

test("an admin claim on a non-Trenser account grants nothing", async () => {
  const fake = env.authenticatedContext("x", google("x@gmail.com", {admin: true})).firestore();
  await assertFails(addDoc(collection(fake, "practices"), {title: "x"}));
});

test("nobody writes cheers or admins from the client", async () => {
  await assertFails(setDoc(doc(captain(), "cheers/c2"), {title: "fake"}));
  await assertFails(setDoc(doc(captain(), "admins/arjun.nair@trenser.com"), {}));
  await assertFails(getDoc(doc(arjun(), "admins/arjun.nair@trenser.com")));
});

test("push tokens are private to their owner", async () => {
  await assertSucceeds(setDoc(doc(arjun(), "users/arjun/private/messaging"), {tokens: ["t"]}));
  await assertFails(getDoc(doc(captain(), "users/arjun/private/messaging")));
});
