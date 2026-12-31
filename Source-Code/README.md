# Source-Code/

The Flutter application lives here. All `flutter` commands run from this folder.

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\CalmCampus-1.0.0.apk -Force
flutter build web
```

The release Android package is copied to `..\apk\CalmCampus-1.0.0.apk`.
The web build is written to `build\web\` and can be deployed as a static site.

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

