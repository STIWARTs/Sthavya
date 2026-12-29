# STHAVYA

STHAVYA is an Android-first demo parking marketplace built from the approved M01 foundation.

## Prerequisites

- Flutter 3.50.4 stable with bundled Dart 3.14.4
- Android SDK tooling and an Android 7.0 (API 24) or newer device/emulator
- Accepted Android SDK licences
- Java 17 for the generated Android Gradle configuration

The provisional Android application ID is `com.example.sthavya_mobile`. It will be replaced before production distribution.

## M01 commands

Run from the repository root:

```bash
flutter --version
cd mobile
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
