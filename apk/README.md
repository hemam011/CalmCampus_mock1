# apk/

Release APKs are copied here after a build. Generated artifacts — do not edit by hand.

```powershell
cd ..\Source-Code
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\CalmCampus-1.0.0.apk -Force
```

Install on a connected phone with `adb install -r <file>.apk`, or with
`flutter install` from `Source-Code/`.

Release builds currently use the Flutter debug signing config. Configure a production
keystore before publishing to a store.

The web app is built separately from `Source-Code/` with `flutter build web`.
Its deployable files are generated in `Source-Code\build\web\`.

## Current release

- `CalmCampus-1.0.0.apk`
- Version: `1.0.0+1`
- Size: approximately 53.9 MB
- Built: 2026-12-31
