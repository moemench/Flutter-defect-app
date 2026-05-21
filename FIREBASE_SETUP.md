# FixTrack — new Firebase project (clean setup)

Use a **new** Firebase project so verification emails come from  
`noreply@YOUR-PROJECT-ID.firebaseapp.com` (e.g. `noreply@fixtrack-app.firebaseapp.com`).

The old project `agc-new-app` is no longer used by this app.

---

## 1. Create the Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/).
2. **Add project** (or **Create a project**).
3. **Project name:** `FixTrack` (display name).
4. **Project ID:** choose something unique, e.g. `fixtrack-app` or `fixtrack-demo`  
   → This ID appears in the email sender address.
5. Disable Google Analytics if you want (optional).
6. Create the project.

---

## 2. Register the Android app

1. In the project overview, click **Android** (robot icon).
2. **Android package name** (must match exactly):

   ```text
   com.fixtrack.app
   ```

3. **App nickname:** `FixTrack` (optional).
4. **Debug signing certificate SHA-1** (recommended for Auth on a real device):

   ```powershell
   cd new_app\android
   .\gradlew signingReport
   ```

   Copy **SHA-1** (and SHA-256) from the `debug` variant → paste in Firebase → **Register app**.

5. Download `google-services.json` when offered (step 4 below will also create it).

---

## 3. Enable Authentication

1. **Build** → **Authentication** → **Get started**.
2. **Sign-in method** → **Email/Password** → **Enable** → Save.
3. Optional: **Templates** → **Email address verification** → edit subject/body to say **FixTrack**.

---

## 4. Create Firestore

1. **Build** → **Firestore Database** → **Create database**.
2. **Start in test mode** (fine for school demo).
3. Pick a region close to you (e.g. `europe-west`).

Collections used by the app (created automatically on first use):

- `users`
- `components`
- `photos` (metadata only; image files stay on the phone)

---

## 5. Wire the app (FlutterFire CLI)

From a terminal:

```powershell
dart pub global activate flutterfire_cli
firebase login
cd path\to\AGC-V2\new_app
flutterfire configure
```

When prompted:

- Select your **new** FixTrack project (not `agc-new-app`).
- Enable **Android** only.
- Confirm package `com.fixtrack.app`.

This updates:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `firebase.json`

Then run:

```powershell
flutter pub get
flutter run
```

---

## 6. Uninstall the old app on your phone

Package changed from `com.agc.newapp` → `com.fixtrack.app`.

- Uninstall the previous APK from the device.
- Install the new build so Firebase and local data match the new project.

Old Firestore data stays in the old Firebase project; the new project starts **empty** (clean).

---

## 7. Do **not** enable Firebase Storage

Photos are stored **locally** on the device. Auth + Firestore only (free Spark plan).

---

## Checklist

| Step | Done |
|------|------|
| New Firebase project created | ☐ |
| Android app `com.fixtrack.app` registered | ☐ |
| SHA-1 added (debug) | ☐ |
| Email/Password enabled | ☐ |
| Firestore created (test mode) | ☐ |
| `flutterfire configure` run | ☐ |
| Old app uninstalled, new APK installed | ☐ |
| New test account + email verification | ☐ |

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `CONFIGURE_ME` / Firebase not configured | Run `flutterfire configure` |
| Auth network error on device | Add SHA-1/SHA-256 in Firebase → Project settings → Your apps |
| Email not received | Check spam; sender is `noreply@<project-id>.firebaseapp.com` |
| Empty components/photos | Normal on a new project — create data again |
