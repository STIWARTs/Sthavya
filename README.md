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

## Local Supabase backend (M02)

Prerequisites:

- Docker Engine or Docker Desktop with the daemon running
- Supabase CLI 2.122.1

From the repository root, initialize the local stack and apply migrations plus synthetic seed data:

```bash
supabase --version
docker info
supabase start
supabase db reset
supabase test db
```

The local database uses PostgreSQL 17. The reset command recreates the local database and reloads the `DEMO` seed records; do not use it against production. Stop the local stack when finished with `supabase stop`.

### Schedule concurrency check (M03)

With the local database running, execute the independent-session booking-versus-block race:

```bash
bash supabase/tests/concurrency/block_booking_race.sh
```

The test creates and removes its own synthetic fixture records. It expects exactly one write to succeed and the competing write to return `SLOT_UNAVAILABLE`.
