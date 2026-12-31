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
- Counselling appointments are stored at `appointments/{appointmentId}`. Students can view their own appointments live, reschedule or cancel active bookings, and approved counsellors/admins can update booking status.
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

## Anonymous access
- Enable **Authentication → Sign-in method → Anonymous** in Firebase Console.
- On anonymous entry, `AuthService.signInAnonymously()` creates an anonymous UID and `anonymous_sessions/{uid}` stores only `uid`, a generated `pseudonym` (`CC-XXXX-XXXX`), `role: 'anonymous'`, and `createdAt`.
- Anonymous mood check-ins are stored at `anonymous_sessions/{uid}/mood_entries/{entryId}` and mirrored locally under a separate SharedPreferences key.
- Counselling requests are stored at `counselling_requests/{requestId}` with the pseudonymous ID, topic, message, and `status: 'pending'`; no name or contact details are collected.
- Firestore rules restrict anonymous sessions and requests to their own UID and allow administrators or approved counsellors to review requests and mark them `reviewed`.
