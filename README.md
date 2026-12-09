# TrenHeroes

Internal cricket app for Trenser employees (Trensians): player profiles, practice calendar and attendance, batting/bowling/fielding leaderboards, milestone cheers, and CricHeroes profile linking. Targets the Apple App Store and Google Play.

## Status

- Plan: [docs/plan.md](docs/plan.md) and https://claude.ai/artifact/VYKwqkGafSA2dS6JWGiJ92
- Clickable demo (sample data): https://claude.ai/artifact/F3CZhgrwQjMbczfStGXMoY (`demo/` is reference only)
- MVP code: Flutter app in `app/`, Firebase backend in `firebase/`.
- To run it against a real Firebase project, follow [docs/setup.md](docs/setup.md).

## Layout

| Path | What |
|------|------|
| `app/` | Flutter app (Android, iOS, web for admin screens) |
| `app/lib/auth/` | Google sign-in limited to @trenser.com |
| `app/lib/features/` | Today, practice + RSVP, Who's coming, leaderboards, cheers, profile, admin |
| `firebase/firestore.rules` | Trensians-only security rules (tested in `firebase/rules-tests`) |
| `firebase/functions/` | Auth blocking functions, stats + milestone cheers, practice reminders |

## How access is restricted

1. The app asks Google for a trenser.com account (`hd` hint) and refuses others.
2. **Server side**: Auth blocking functions `beforecreated` / `beforesignedin` reject any account that is not a verified `@trenser.com` Google account, so no Firebase session is ever issued to outsiders. They also set the `admin` claim for captains.
3. **Server side**: Firestore rules require a verified `@trenser.com` Google token on every read and write; admin actions need the `admin` claim.

## Data model (Firestore)

- `users/{uid}`: profile (name, email, photo, department, jersey, role, styles, `cricHeroesUrl`) and `stats` (written only by functions).
- `users/{uid}/private/messaging`: push tokens.
- `practices/{id}`: title, venue, `startsAt`, `attended[]`, `attendanceTaken`; `rsvps/{uid}` with `status: going|cant`.
- `matchStats/{id}`: one player's figures in one match, entered by an admin from the scorecard.
- `cheers/{uid_milestone}`: milestone cheers, created by functions (one per milestone).
- `admins/{email}`: extra admins (read only by functions).

## CricHeroes

CricHeroes has no public API. We store a link to each player's CricHeroes profile and captains enter match figures from scorecards. Never scrape CricHeroes.
