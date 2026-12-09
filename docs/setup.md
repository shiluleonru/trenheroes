# TrenHeroes setup

What has to be done by a person (it needs Trenser accounts or billing), then
how to run the app.

## 1. One-time setup that needs Shilu (or Trenser IT)

### Firebase project
1. In the [Firebase console](https://console.firebase.google.com/), sign in with a
   **@trenser.com** account and create a project named `trenheroes` (any free
   project ID; update `firebase/.firebaserc` if it differs).
2. Upgrade the project to the **Blaze (pay as you go)** plan. Cloud Functions and
   Auth blocking functions need it. At Trenser's size, usage stays inside the free
   quota; set a budget alert of, say, USD 10/month.
3. **Authentication → Sign-in method**: enable **Google** only. Leave every other
   provider off.
4. **Authentication → Settings**: upgrade to **Firebase Authentication with
   Identity Platform** (free up to 50k monthly users). This is required for the
   blocking functions that reject non-Trenser accounts.
5. **Firestore Database**: create it in production mode, location
   `asia-south1 (Mumbai)`.
6. **Project settings → Users and permissions**: add the developer(s) as Editor.
7. Decide the first admins (captains). Their emails go in `ADMIN_EMAILS` (step 3).

### Google Workspace (Trenser IT)
- Confirm third-party apps may use "Sign in with Google" for trenser.com accounts.
  If Workspace restricts OAuth apps, IT must mark the TrenHeroes OAuth client as
  trusted (Admin console → Security → API controls → App access control).
- On the OAuth consent screen (Google Cloud console, same project), set
  **User type: Internal**. That alone limits sign-in to the trenser.com Workspace.

### Store accounts (as the Trenser organization, not personal)
- **Apple Developer Program**, organization enrollment: USD 99/year. Needs Trenser's
  D-U-N-S number and someone with legal authority to sign. Approval takes days to weeks.
  For an internal-only app, ask Apple about **Apple Business Manager custom apps**
  (private distribution) as well.
- **Google Play Console**, organization account: USD 25 one time. Needs D-U-N-S too.
  Internal apps can be published as a **private app via Managed Google Play** or
  through closed testing tracks.

## 2. Connect the code to Firebase (developer, about 30 minutes)

```bash
# Tools: Flutter SDK, Node.js 22, Java 21 (emulators), Firebase CLI, FlutterFire CLI
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login

cd app
flutterfire configure --project=<your-project-id> --platforms=android,ios,web
# This overwrites lib/firebase_options.dart and adds google-services files.
```

Then:
- **Android**: add the debug and release SHA-1/SHA-256 fingerprints to the Android
  app in Firebase project settings (`cd android && ./gradlew signingReport`), and
  re-download `google-services.json`.
- **iOS**: follow the google_sign_in iOS steps: add the `REVERSED_CLIENT_ID` URL
  scheme from `GoogleService-Info.plist` to `ios/Runner/Info.plist`, and enable
  Push Notifications + Background Modes (remote notifications) in Xcode. Upload an
  APNs key to Firebase (Project settings → Cloud Messaging).

## 3. Deploy the backend

```bash
cd firebase/functions && npm ci
cd ..
firebase deploy --only firestore,functions
# The CLI asks for ADMIN_EMAILS on first deploy, e.g.
#   captain.one@trenser.com,captain.two@trenser.com
```

After deploying, in **Authentication → Settings → Blocking functions**, check that
`beforecreated` (Before account creation) and `beforesignedin` (Before sign in)
are selected.

More admins later: add an empty document `admins/<email in lowercase>` in Firestore.
The user gets admin rights at their next sign-in.

## 4. Run and test

```bash
cd app && flutter run                 # device or simulator
cd app && flutter test                # app tests
cd firebase/functions && npm test     # stats, milestones, domain gate
cd firebase/rules-tests && npm ci && npm test   # Firestore rules on the emulator
```

The admin screens also work on the web: `cd app && flutter build web` then
`cd firebase && firebase deploy --only hosting`.
