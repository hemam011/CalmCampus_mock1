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
