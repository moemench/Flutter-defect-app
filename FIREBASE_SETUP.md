# Firebase Setup For `new_app`

This app now uses Firebase Auth and Firestore.

Photos remain stored locally on the Android device, so Firebase Storage is not required.

## Android app identity

- Package name: `com.agc.newapp`
- App folder: `new_app/`
- `google-services.json` location: `new_app/android/app/google-services.json`

## Step 1: Create the Firebase project

1. Open [Firebase Console](https://console.firebase.google.com/).
2. Create a new project.
3. You can disable Google Analytics for now if you want.

## Step 2: Register the Android app

1. In Firebase, click `Add app`.
2. Choose `Android`.
3. Use this package name exactly: `com.agc.newapp`
4. App nickname is optional.
5. SHA-1 can be skipped for now.

## Step 3: Download the Android config file

1. Download `google-services.json`
2. Place it here:

```text
new_app/android/app/google-services.json
```

## Step 4: Enable Authentication

1. Open `Authentication`
2. Click `Get started`
3. Open `Sign-in method`
4. Enable `Email/Password`

This will be used for:

- login page
- subscription page

## Step 5: Create Firestore

1. Open `Firestore Database`
2. Click `Create database`
3. Choose `Start in test mode` for development
4. Select a region close to you

We store:

- users
- components
- finalized photo metadata

## Storage note

You do not need to enable Firebase Storage for this project version.

- Auth uses Firebase Authentication
- data uses Firestore
- image files stay local on the phone

## Step 6: Tell me when the file is ready

Once `google-services.json` is placed in `new_app/android/app/`, I can:

1. add Firebase packages to Flutter
2. configure Android Gradle for Firebase
3. replace local auth with Firebase Auth
4. replace local component and photo metadata storage with Firestore
5. keep the same UI and app flow

## Optional CLI setup on your machine

These are optional for now, but useful later:

```powershell
dart pub global activate flutterfire_cli
npm install -g firebase-tools
firebase login
```

When Firebase is connected, I can then wire:

```powershell
flutterfire configure
```
