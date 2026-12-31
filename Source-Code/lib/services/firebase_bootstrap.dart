import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Central Firebase bootstrap for CalmCampus.
///
/// Android:
/// - Add `android/app/google-services.json`.
/// - Ensure the Google Services Gradle plugin is applied (configured in Gradle files).
///
/// Web:
/// - Provide Firebase web options via `--dart-define` or replace this bootstrap
///   with FlutterFire generated `firebase_options.dart`.
///
/// This method is safe to call before Firebase is fully configured; it will
/// no-op/fail gracefully so the app can still run in local development.
class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static bool initialized = false;

  static Future<void> init() async {
    if (initialized) return;
    try {
      if (Firebase.apps.isNotEmpty) {
        initialized = true;
        return;
      }

      final options = _webOptionsFromEnvironment();
      if (kIsWeb) {
        if (options == null) {
          debugPrint('Firebase web config missing. Skipping Firebase initialization.');
          return;
        }
        await Firebase.initializeApp(options: options);
      } else {
        // Android/iOS/macOS use native config files when available.
        await Firebase.initializeApp();
      }
      initialized = true;
    } catch (e) {
      debugPrint('Firebase initialization skipped: $e');
    }
  }

  static FirebaseOptions? _webOptionsFromEnvironment() {
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const messagingSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
    const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
    const measurementId = String.fromEnvironment('FIREBASE_MEASUREMENT_ID');

    if (apiKey.isEmpty || appId.isEmpty || messagingSenderId.isEmpty || projectId.isEmpty) {
      return null;
    }

    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty ? null : authDomain,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
      measurementId: measurementId.isEmpty ? null : measurementId,
    );
  }
}
