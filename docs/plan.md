# TrenHeroes development plan (summary)

Full plan: https://claude.ai/artifact/VYKwqkGafSA2dS6JWGiJ92

## Stack
Flutter app + Firebase (Auth, Firestore, Cloud Functions in TypeScript, FCM, Storage). Admin screens via Flutter Web. Builds via Codemagic or GitHub Actions + Fastlane.

## Trensians-only access
1. Google sign-in with the `hd=trenser.com` hint; no other sign-in methods.
2. Firebase Auth blocking functions (`beforeUserCreated`, `beforeUserSignedIn`) reject emails outside `@trenser.com`.
3. Firestore/Storage rules require a verified `@trenser.com` email; admin actions need a `captain`/`admin` custom claim.

## Features (MVP)
- Profiles from the Google account, playing role, career stats.
- Practice calendar with RSVP; admin "Who's coming" view with reminders; attendance sheet with per-player percentage.
- Batting, bowling and fielding leaderboards (precomputed by Cloud Functions).
- Milestone cheers feed with push notifications.
- CricHeroes: link profile URL (MVP), captain scorecard import (phase 2), official API only if CricHeroes grants partner access. No scraping.

## Roadmap (one full-time developer)
- Weeks 1-2: store accounts (Apple USD 99/yr, Google Play USD 25 once, as Trenser organization), IT approval, Firebase project, repo.
- Weeks 3-10: MVP build.
- Weeks 11-14: beta with ~20 players, store release.
- Week 15+: CricHeroes sync (if granted), Teams/Slack cheers, QR check-in.

## Local setup
Flutter SDK, VS Code or Android Studio, Android SDK, Xcode + CocoaPods (Mac), Node.js LTS, Firebase CLI, FlutterFire CLI, Git. Run `flutter doctor`.
