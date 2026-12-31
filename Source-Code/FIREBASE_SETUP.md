# Firebase setup

CalmCampus initializes Firebase safely and continues in local demo mode until config is added.

## Android
1. Create a Firebase project and add an Android app with application ID `com.example.rainwater_calculator`.
2. Download `google-services.json` and place it at `Source-Code/android/app/google-services.json` (not committed).
3. The Google Services Gradle plugin is applied automatically when that file exists.

## Web
Run (or configure `firebase_options.dart`) with web options:

```powershell
flutter run -d chrome --web-port=8080 `
  --dart-define=FIREBASE_API_KEY=... `
  --dart-define=FIREBASE_APP_ID=... `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... `
  --dart-define=FIREBASE_PROJECT_ID=... `
  --dart-define=FIREBASE_AUTH_DOMAIN=...
```

## Firebase Console
- Enable **Authentication → Sign-in method → Email/Password**.
- Create **Cloud Firestore** and deploy `Source-Code/firestore.rules`.
- User profiles are stored at `users/{uid}`; mood entries at `users/{uid}/mood_entries/{entryId}`.
- Firestore rules block users from setting their own role to `counsellor` (active) or `admin`, and block editing `role`/`status` fields. Role changes are restricted to administrators.

## Counsellor approval & admin access
- Counsellors register via `/register/counsellor`. Their `users/{uid}` profile is created with `role: 'counsellor'` and `status: 'pending'`, and they are signed out immediately.
- Pending counsellors see `/counsellor/pending` and cannot enter `/counsellor` until an administrator sets `status: 'active'` (or `'rejected'`).
- Counsellor login (`/login/counsellor`) verifies the profile's `role`, `status`, and portal match before granting access.
- Protected role routes re-verify the signed-in Firestore profile on navigation to prevent stale local sessions from bypassing approval.
- Administrator accounts must be provisioned out-of-band with the Firebase Admin SDK (or console):
  1. Set the `admin: true` custom auth claim on the admin user (`admin.auth().setCustomUserClaims(uid, { admin: true })`).
  2. Create `users/{uid}` with `role: 'admin'`, `status: 'active'`, `uid`, `name`, and `email`.
- Deploy Firestore indexes if prompted for the `role` + `status` query used on `/admin` (or create a composite index on `role` ASC, `status` ASC for the `users` collection).
