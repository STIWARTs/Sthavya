# STHAVYA

STHAVYA is an Android-first demo parking marketplace built from the approved M01 foundation.

## Design system & docs

Before changing any mobile or admin UI, read:

- [UI/UX Design Guide](docs/UI_UX_DESIGN_GUIDE.md) — visual tokens, typography, spacing, motion, SVG assets, component blueprints and screen flows.
- [Architecture Decisions](docs/DECISIONS.md) — ADR 08 locks the shared UI stack: Flutter (`material_ui` + `SthavyaTheme` + `lucide_icons_flutter` + `flutter_animate` + `flutter_svg` + `skeletonizer` + `google_fonts`) and React admin (Tailwind CSS v4 + `shadcn/ui` + `lucide-react` + `motion` + TanStack Table + React Hook Form + Zod + Recharts).
- [Architecture](docs/ARCHITECTURE.md) and [Implementation Plan](docs/IMPLEMENTATION_PLAN.md).

## Prerequisites

- Flutter 3.50.4 stable with bundled Dart 3.14.4
- Android SDK tooling and an Android 7.0 (API 24) or newer device/emulator
- Accepted Android SDK licences
- Java 17 for the generated Android Gradle configuration

The provisional Android application ID is `com.example.sthavya_mobile`. It will be replaced before production distribution.

## Mobile commands

Run from the repository root:

```bash
flutter --version
cd mobile
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `mobile/build/app/outputs/flutter-apk/app-debug.apk`.

### M04 local account flow

Start the local Supabase stack and apply its migrations before launching the app. On an Android emulator, the host machine is reachable at `10.0.2.2`; use the anon key displayed by `supabase status`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

The app stores auth sessions and PKCE verifiers in platform secure storage. Email/password registration supports DRIVER and OWNER accounts; ADMIN accounts are provisioned separately. No phone number is collected.

Run the M04 Android account-flow smoke test against the local stack with:

```bash
flutter test integration_test/account_flow_test.dart -d <android-device-id> \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

The smoke test creates a uniquely named synthetic `DEMO` account in the local database and exercises registration, role switching, sign-out, sign-in and password-reset request.

### M05 owner listing drafts

The owner dashboard can create, list, reopen and update incomplete listing drafts. Drafts are stored as inactive DEMO records. Enter coordinates as latitude and longitude; prices entered in rupees are stored as integer paise. Photo uploads and submission for review are deferred to M06.

Start the local Edge API in a separate terminal:

```bash
supabase functions serve api --no-verify-jwt
```

Run the M05 Android smoke test from `mobile/` with local Supabase and an Android emulator:

```bash
flutter test integration_test/listing_draft_flow_test.dart -d <android-device-id> \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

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
