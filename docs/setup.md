# TrenHeroes setup (free Spark plan)

TrenHeroes runs on Firebase's free **Spark** plan: no card, no billing.
Blaze-only extras (push notifications, server-side sign-in blocking) are
listed at the end under "Moving to Blaze".

## 1. Firebase console (Shilu, about 15 minutes)

Use your **@trenser.com** Google account at https://console.firebase.google.com/.

1. **Create project**, e.g. `trenheroes`. Google Analytics: off. Note the project ID.
2. **Build → Authentication → Get started → Sign-in method**: enable **Google**
   only (pick your email as the support email). Leave every other provider off.
3. **Build → Firestore Database → Create database**: Standard edition,
   location `asia-south1 (Mumbai)`, **production mode**.
4. **Firestore → Data → Start collection** `admins`. Add one document per
   captain, with the **document ID = their email in lowercase** (for example
   `shilu.leon@trenser.com`). Fields are not needed; add `role: "captain"` if the
   console insists on one. More admins later: add more docs here.
5. **Project settings → Users and permissions**: add the developer(s) as Editor.

## 2. Google Workspace (Trenser IT)

In the Google Cloud console for the same project
(https://console.cloud.google.com/apis/credentials/consent), set the OAuth consent
screen **User type: Internal**. Google then refuses sign-in from any account
outside the trenser.com Workspace, before Firebase is reached. This is the
server-side sign-in gate on the Spark plan.

## How Trensians-only access works on Spark

1. Google consent screen is Internal (step 2): non-Trenser accounts can't sign in.
2. The app asks Google for trenser.com accounts and signs out anything else.
3. **Firestore rules** (`firebase/firestore.rules`) refuse every read and write unless
   the token is a verified `@trenser.com` Google account. Admin actions need the
   email in `admins/`. Tested in `firebase/rules-tests`.

So even if someone outside Trenser got a Firebase login, they could see no data.

## 3. Shareable web link: https://trenheroes.web.app (5 minutes, once)

GitHub publishes the app to Firebase Hosting (free on Spark) automatically:
every pull request gets a preview link, and every merge to `main` updates
https://trenheroes.web.app. It needs one key, added once:

1. Firebase console → **Project settings → Service accounts** →
   **Generate new private key** → **Generate key**. A `.json` file downloads.
2. GitHub → repo **Settings → Secrets and variables → Actions** →
   **New repository secret**. Name: `FIREBASE_SERVICE_ACCOUNT_TRENHEROES`.
   Value: open the `.json` file in Notepad and paste all of it. **Add secret**.
3. Delete the downloaded `.json` file. Never commit it or share it in chat.

Share https://trenheroes.web.app with Trensians. On Android (Chrome) the app
offers an **Install** button; on iPhone (Safari) it shows Share → **Add to Home
Screen**. Installed, it opens full screen from its own icon like a normal app.

## 4. Connect the native apps (developer, about 30 minutes)

```bash
# Tools: Flutter SDK, Node.js 22, Java 21 (emulator), Firebase CLI, FlutterFire CLI
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login

cd app
flutterfire configure --project=<project-id> --platforms=android,ios,web
# Overwrites lib/firebase_options.dart and adds the google-services files.

cd ../firebase
firebase use <project-id>
firebase deploy --only firestore      # rules + indexes, free on Spark
```

- **Android**: add the debug and release SHA-1 and SHA-256 fingerprints to the
  Android app in Project settings (`cd app/android && ./gradlew signingReport`),
  then download `google-services.json` again.
- **iOS**: add the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` as a URL
  scheme in `ios/Runner/Info.plist` (google_sign_in iOS setup).

## 5. Run and test

```bash
cd app && flutter run                 # phone or simulator
cd app && flutter test
cd firebase/rules-tests && npm ci && npm test   # rules on the emulator
```

## Spark plan limits (plenty for Trenser)

50k Firestore reads and 20k writes per day, 1 GiB stored. A squad of 50 using
the app daily uses a few thousand reads.

## What works differently on Spark

| Feature | On Spark (now) | On Blaze |
|---|---|---|
| Practice reminders | Admin taps "Copy reminder for no-replies" and pastes it in the team chat | Push notification to each non-responder, plus a daily 6 PM IST auto reminder |
| Milestone cheers | Created by the admin's app when figures are saved; shown in the app's Cheers feed | Same, plus a push notification to everyone |
| Blocking non-Trenser sign-in | Internal consent screen + Firestore rules | Also Auth blocking functions, so no Firebase account is ever created |

## Moving to Blaze later

Blaze is pay-as-you-go with a free tier; Trenser's usage would stay near USD 0.
The code for the extras is already in `firebase/functions/` (not deployed now):

1. Upgrade the project to Blaze and set a budget alert.
2. Authentication → Settings: upgrade to **Identity Platform**.
3. Re-add `firebase_messaging` to the app and save each device's token to
   `users/{uid}/private/messaging` (`tokens` array), subscribing to the `cheers` topic.
   Add a "Remind players" button that calls the `sendPracticeReminder` callable
   (region `asia-south1`).
4. Add the `functions` entry back to `firebase/firebase.json`:
   `"functions": [{"source": "functions", "predeploy": ["npm --prefix \"$RESOURCE_DIR\" run build"]}]`
   then `firebase deploy --only functions`.
5. In Authentication → Settings → Blocking functions, select `beforecreated` and
   `beforesignedin`.
