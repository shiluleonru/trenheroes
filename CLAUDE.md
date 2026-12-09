# TrenHeroes

Internal cricket app for Trenser employees ("Trensians"), for iOS and Android. Read README.md and docs/plan.md first.

## Decisions (agreed with the owner)
- Flutter app (Dart) + Firebase backend (Auth, Firestore, Cloud Functions in TypeScript, FCM, Storage).
- Sign-in: Google accounts on the trenser.com Google Workspace domain only. Enforce it server-side (Auth blocking functions + Firestore rules), not just in the UI.
- Brand colours: shades of blue (primary #1D5FD1, navy #0B2A5B); gold #F5B83D only for milestone cheers.
- CricHeroes has no public API: link profile URLs and let captains import scorecards. Never scrape CricHeroes.

## MVP features
Profiles, practice calendar with RSVP, admin "Who's coming" view with reminders, attendance sheet with per-player %, batting/bowling/fielding leaderboards, milestone cheers with push notifications, CricHeroes profile link.

## Layout (planned)
- app/       Flutter app
- firebase/  Firestore rules, Cloud Functions
- demo/      clickable design prototype (reference only, not production code)
