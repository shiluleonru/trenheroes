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
| `app/lib/auth/` | Google sign-in (personal accounts) and the waiting-for-approval screen |
| `app/lib/features/` | Today, practice + RSVP, Who's coming, leaderboards, cheers, profile, admin |
| `firebase/firestore.rules` | Trensians-only security rules (tested in `firebase/rules-tests`) |
| `firebase/functions/` | Blaze-plan extras, not deployed yet: sign-in blocking functions, push reminders and cheer pushes |

## How access is restricted

Players sign in with a **personal Google account**, so no Trenser credentials are used. Access is by admin approval:

1. A new account lands on **Waiting for approval**; the app files a request in `accessRequests/{email}`.
2. Admins see a badge on the Admin tab and approve or reject in **Admin → Player access**. Approving adds the email to `members/{email}` and the app opens for that person by itself. Admins can also add an email directly.
3. **Firestore rules** refuse every read and write unless the token is a verified Google account whose email is in `members/` or `admins/`. A requester can only file their own pending request. `@trenser.com` Google accounts are still let in while everyone switches.

Phone number + SMS code was considered: Firebase only sends sign-in SMS on the paid Blaze plan, so it's parked until Blaze. The Blaze-only blocking functions in `firebase/functions` still assume @trenser.com and must be updated to the approval model before they're deployed.

## Data model (Firestore)

- `users/{uid}`: profile (name, email, photo, department, jersey, role, styles, `cricHeroesUrl`) and `stats` (written only by admins, recalculated when they save match figures).
- `practices/{id}`: title, venue, `startsAt`, `attended[]`, `attendanceTaken`; `rsvps/{uid}` with `status: going|cant`.
- `matchStats/{id}`: one player's figures in one match, entered by an admin from the scorecard.
- `cheers/{uid_milestone}`: milestone cheers (one per milestone), created when an admin saves figures.
- `admins/{email}`: admins (captains), managed in the Firebase console.
- `members/{email}`: approved players (name, `addedBy`), managed in Admin → Player access.
- `accessRequests/{email}`: sign-up requests from new accounts (`status: pending|rejected`).

## CricHeroes and scorecards

CricHeroes has no public API. We store a link to each player's CricHeroes profile. Captains upload a scorecard (PDF, or text copied from it) in **Admin → Upload scorecard**: the app reads batting, bowling and fielding figures, matches names to TrenHeroes profiles (full name, initials, or the player's "Name on scorecards"), and the captain reviews before saving. Opponents stay unmatched and are skipped. Never scrape CricHeroes. Screenshots/photos are not read (that needs OCR); use the PDF or copied text.
