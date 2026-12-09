# TrenHeroes

Internal cricket app for Trenser employees (Trensians): player profiles, practice calendar and attendance, batting/bowling/fielding leaderboards, milestone cheers, and CricHeroes profile linking. Targets the Apple App Store and Google Play.

## Status

- Plan: [docs/plan.md](docs/plan.md) and https://claude.ai/artifact/VYKwqkGafSA2dS6JWGiJ92
- Clickable demo (sample data): https://claude.ai/artifact/F3CZhgrwQjMbczfStGXMoY (`demo/` is reference only)
- MVP code: Flutter app in `app/`, Firebase backend in `firebase/`.
- Runs on Firebase's free Spark plan. Setup steps: [docs/setup.md](docs/setup.md).

## Layout

| Path | What |
|------|------|
| `app/` | Flutter app (Android, iOS, web for admin screens) |
| `app/lib/auth/` | Google sign-in limited to @trenser.com |
| `app/lib/features/` | Today, practice + RSVP, Who's coming, leaderboards, cheers, profile, admin |
| `firebase/firestore.rules` | Trensians-only security rules (tested in `firebase/rules-tests`) |
| `firebase/functions/` | Blaze-plan extras, not deployed yet: sign-in blocking functions, push reminders and cheer pushes |

## How access is restricted

1. The Google OAuth consent screen is **Internal** to the trenser.com Workspace, so Google itself refuses other accounts.
2. The app asks Google for a trenser.com account (`hd` hint) and signs out anything else.
3. **Firestore rules** require a verified `@trenser.com` Google token on every read and write. Admin actions need the user's email in the `admins` collection.

On the Blaze plan, Auth blocking functions add a fourth layer (see docs/setup.md).

## Data model (Firestore)

- `users/{uid}`: profile (name, email, photo, department, jersey, role, styles, `cricHeroesUrl`) and `stats` (written only by admins, recalculated when they save match figures).
- `practices/{id}`: title, venue, `startsAt`, `attended[]`, `attendanceTaken`; `rsvps/{uid}` with `status: going|cant`.
- `matchStats/{id}`: one player's figures in one match, entered by an admin from the scorecard.
- `cheers/{uid_milestone}`: milestone cheers (one per milestone), created when an admin saves figures.
- `admins/{email}`: admins (captains), managed in the Firebase console.

## CricHeroes and scorecards

CricHeroes has no public API. We store a link to each player's CricHeroes profile. Captains upload a scorecard (PDF, or text copied from it) in **Admin → Upload scorecard**: the app reads batting, bowling and fielding figures, matches names to TrenHeroes profiles (full name, initials, or the player's "Name on scorecards"), and the captain reviews before saving. Opponents stay unmatched and are skipped. Never scrape CricHeroes. Screenshots/photos are not read (that needs OCR); use the PDF or copied text.
