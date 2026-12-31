# CalmCampus

CalmCampus is a campus wellness companion built with Flutter for Android and web.
It provides student and counsellor experiences, mood tracking, wellness resources,
CalmBot, appointment booking and management, anonymous access, notifications, and
role-based dashboard flows.

## Project layout

- `Source-Code/` - Flutter application
- `apk/` - release Android artifacts
- `assets/` - project and screenshot assets
- `setup/` - repository setup, workflow, and keylogger tools

## Run locally

```powershell
cd greatest\Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run
```

## Validation

```powershell
cd greatest\Source-Code
flutter analyze
flutter test
```

The current validation baseline is clean:

- `flutter analyze`: no issues found
- `flutter test`: 41 tests passed

## Release artifacts

- APK: `greatest/apk/CalmCampus-1.0.0.apk`
- APK size: 53.9 MB
- Web build: `greatest/Source-Code/build/web/`

Build from the Flutter project root:

```powershell
cd greatest\Source-Code
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\CalmCampus-1.0.0.apk -Force
flutter build web
```

The release APK currently uses the Flutter debug signing configuration. Configure
and use a production keystore before store distribution.