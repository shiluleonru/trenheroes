# TrenHeroes

Internal cricket app for Trenser employees (Trensians): player profiles, practice calendar and attendance, batting/bowling/fielding leaderboards, milestone cheers, and CricHeroes profile linking. Targets the Apple App Store and Google Play.

## Status

- Planning done: see [docs/plan.md](docs/plan.md) and the live plan doc: https://claude.ai/artifact/VYKwqkGafSA2dS6JWGiJ92
- Clickable demo (sample data) for the manager demo: https://claude.ai/artifact/F3CZhgrwQjMbczfStGXMoY
  - Source of the demo screen is in `demo/design-canvas/` (Claude Design canvas format, not production code).
- Next: scaffold the Flutter app in `app/` and the Firebase backend in `firebase/`.

## Decisions

- App: Flutter (one codebase for iOS and Android).
- Backend: Firebase (Auth, Firestore, Cloud Functions, Cloud Messaging, Storage).
- Sign-in: Google Workspace accounts on the `trenser.com` domain only, enforced server-side (Auth blocking function + Firestore rules).
- Brand: shades of blue.
