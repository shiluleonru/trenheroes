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
const captain = () => env.authenticatedContext("cap", google("Captain@trenser.com")).firestore();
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
    await setDoc(doc(db, "admins/captain@trenser.com"), {});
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

test("admin rights come only from the admins list, never from a token claim", async () => {
  const claimOnly = env.authenticatedContext("x", google("x@trenser.com", {admin: true})).firestore();
  await assertFails(addDoc(collection(claimOnly, "practices"), {title: "x"}));
  await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), "admins/eve@gmail.com"), {}));
  await assertFails(addDoc(collection(outsider(), "practices"), {title: "x"}));
});

test("admins list: check yourself only, nobody edits it from the app", async () => {
  await assertSucceeds(getDoc(doc(arjun(), "admins/arjun.nair@trenser.com")));
  await assertSucceeds(getDoc(doc(captain(), "admins/captain@trenser.com")));
  await assertFails(getDoc(doc(arjun(), "admins/captain@trenser.com")));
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
