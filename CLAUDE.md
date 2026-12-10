# TrenHeroes

Internal cricket app for Trenser employees ("Trensians"), for iOS and Android. Read README.md and docs/plan.md first.

## Decisions (agreed with the owner)
- Flutter app (Dart) + Firebase backend (Auth, Firestore). Stay on the free Spark plan for now (owner, 2026-12-09): no Cloud Functions/FCM until Blaze; Blaze-only code lives in firebase/functions, not deployed.
- Sign-in (owner, 2026-12-10): personal Google accounts + admin approval, so Trenser credentials aren't needed. New accounts file a request; admins approve in the app (members/{email}); Firestore rules enforce it. @trenser.com accounts still allowed during the switch. Phone SMS sign-in needs Blaze, parked until then.
- Brand colours: shades of blue (primary #1D5FD1, navy #0B2A5B); gold #F5B83D only for milestone cheers.
- CricHeroes has no public API: link profile URLs and let captains import scorecards. Never scrape CricHeroes.

## MVP features
Profiles, practice calendar with RSVP, admin "Who's coming" view with reminders, attendance sheet with per-player %, batting/bowling/fielding leaderboards, milestone cheers with push notifications, CricHeroes profile link.

## Layout (planned)
- app/       Flutter app
- firebase/  Firestore rules, Cloud Functions
- demo/      clickable design prototype (reference only, not production code)
