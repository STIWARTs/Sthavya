# Implementation plan

## Delivery boundary

The goal is the specification's five-day presentation journey using synthetic Raipur data. The milestones are ordered for a single implementation stream and can be assigned independently after their dependencies land. Five days assumes experienced Flutter, SQL/backend and web contributors working in parallel. No commercial launch date is assumed.

Build the transaction journey first. Treat the following as proposed scheduling and scope choices pending CTO approval. The original specification remains in [MvpEngineeringSpecification.md](MvpEngineeringSpecification.md). Architecture, schema and API decisions are in [ARCHITECTURE.md](ARCHITECTURE.md), [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md) and [API_CONTRACT.md](API_CONTRACT.md). Follow [UI_UX_DESIGN_GUIDE.md](UI_UX_DESIGN_GUIDE.md) for screen design and usability acceptance.

## Build now and later

| Build now | Defer |
| --- | --- |
| Android driver and owner app, admin web review, labelled sample listings | iOS, extra apps and cities |
| Account flows, listing submission, photos, hours and declared authority | Real property verification operations and real identity documents |
| Destination search, map/list, vehicle and price/distance filters | Route distance, live occupancy and automated gates |
| Booking, blocks, cancellation, reference/QR check-in and checkout | Extensions, overtime, separate OTP and recurring bookings |
| In-app booking status, basic reports and admin counts | Push, SMS, ratings, user disabling and advanced analytics |
| Demo estimates with no payment collection | Payment gateway, refunds, settlement and commercial operations |

## Milestones

Each milestone is complete only when its tests pass and its expected output is reviewable. Paths describe future work.

### M01 — Android foundation

- **Objective** — establish a reproducible Android shell.
- **Files** — `mobile/`, `mobile/lib/main.dart`, `mobile/lib/app/`, `mobile/test/`, `.flutter-version` and root `README.md`.
- **Dependencies** — Flutter 3.50.4 stable and Android SDK tooling. No backend or external service.
- **Output** — Material app titled STHAVYA with a home screen and working About navigation.
- **Tests** — widget test for home, navigation and back, plus static analysis and debug APK build.
- **Done** — commands in the first task below pass and the app opens on an Android emulator or device.

### M02 — Local backend foundation

- **Objective** — make the local Supabase environment reproducible.
- **Files** — `supabase/config.toml`, `supabase/migrations/`, `supabase/tests/database/`, `README.md`.
- **Dependencies** — M01 for repository conventions, Supabase CLI, container runtime.
- **Output** — local PostgreSQL 17 with PostGIS and btree_gist available, versioned base schema for profiles and listings, synthetic seed records.
- **Tests** — local migration replay and pgTAP checks for extensions, relationships and constraints.
- **Done** — a fresh local stack can be recreated from migrations and seeds.

### M03 — Shared schedule

- **Objective** — establish the booking and block invariant before any booking UI.
- **Files** — `supabase/migrations/`, `supabase/tests/database/`, `supabase/tests/concurrency/`.
- **Dependencies** — M02.
- **Output** — schedule entries, bookings, shared exclusion constraint and transactional schedule operations.
- **Tests** — overlapping and adjacent intervals, block versus booking, cancellation release, and two independent concurrent database sessions.
- **Done** — exactly one of two conflicting writes succeeds, including a simultaneous block and booking. No partial record remains.

### M04 — Account navigation

- **Objective** — connect account flows and profile-driven navigation.
- **Files** — `mobile/lib/features/auth/`, `mobile/lib/features/profile/`, `mobile/lib/app/`, profile migration and tests.
- **Dependencies** — M01, M02, local account setup.
- **Output** — registration, login, logout, password recovery and driver/owner navigation. Owners can use driver screens.
- **Tests** — widget tests with fake repositories and local account-flow smoke test.
- **Done** — a demo driver and owner reach their respective home views.

### M05 — Listing drafts

- **Objective** — capture a bay's details and weekly hours.
- **Files** — `mobile/lib/features/listings/`, `supabase/functions/api/`, listing migrations and tests.
- **Dependencies** — M02, M04.
- **Output** — create, edit and retrieve a draft with dimensions, compatible vehicles, hourly rate, local hours and location.
- **Tests** — incomplete drafts, invalid dimensions and hours, and round-trip persistence.
- **Done** — an owner can save and reopen a draft.

### M06 — Submission and media

- **Objective** — complete the owner submission flow.
- **Files** — listing media integration, API routes and `listing_photos` / `owner_documents` migrations.
- **Dependencies** — M05, Supabase Storage.
- **Output** — up to five photos, optional synthetic supporting attachment, authority declaration and PENDING status.
- **Tests** — photo count, required fields, declaration and submission state.
- **Done** — a complete draft appears in the review queue.

### M07 — Admin review

- **Objective** — let an operator review a submission.
- **Files** — `admin/`, `supabase/functions/api/`, review migrations and tests.
- **Dependencies** — M06, Node 24.
- **Output** — React review queue, detail, approve/reject with reason and listing suspension.
- **Tests** — review transitions, rejection reason and admin component tests.
- **Done** — an approved listing becomes active and a rejected listing remains absent from discovery.

### M08 — Search and quote

- **Objective** — return available bays near a destination.
- **Files** — PostGIS search migration, API search route and database tests.
- **Dependencies** — M03, M07.
- **Output** — radius search, vehicle and price filters, same-day operating-hours validation and calculated quote.
- **Tests** — radius boundaries, time zone, blocked intervals, incompatible vehicles and price rounding.
- **Done** — results match the documented API and contain approximate locations only.

### M09 — Driver discovery

- **Objective** — make search usable on Android.
- **Files** — `mobile/lib/features/discovery/` and map integration.
- **Dependencies** — M08, Google Maps account and Places access for live lookup.
- **Output** — destination entry, map/list toggle, filters and listing detail with quote.
- **Tests** — widget tests for results, empty/error states and filter changes, plus Android map smoke test.
- **Done** — the same results appear in both views. A labelled local destination list supports a repeatable demo if lookup is unavailable.

### M10 — Booking API

- **Objective** — expose the transactional reservation lifecycle.
- **Files** — `supabase/functions/api/`, booking migrations and concurrency tests.
- **Dependencies** — M03, M08.
- **Output** — create, replay, cancel, retrieve, check in, complete and mark no-show.
- **Tests** — parallel requests, request ID replay, price changes, cancellation cutoff and invalid transitions.
- **Done** — one conflicting reservation wins, the other returns 409, and a retry does not create a second booking.

### M11 — Driver booking screens

- **Objective** — complete the driver side of the transaction.
- **Files** — `mobile/lib/features/bookings/` and widget tests.
- **Dependencies** — M09, M10.
- **Output** — quote confirmation, demo success, reference/QR, history and cancellation.
- **Tests** — success, conflict, changed price, retry and cancellation.
- **Done** — a driver can book and cancel an eligible reservation with no payment collected.

### M12 — Owner schedule and check-in

- **Objective** — complete owner operations.
- **Files** — `mobile/lib/features/owner/`, schedule API routes and tests.
- **Dependencies** — M06, M10.
- **Output** — pause/resume, block/remove time, owner bookings and reference-based check-in/checkout.
- **Tests** — block conflicts, reference mismatch, timing and valid transitions.
- **Done** — the owner sees the driver's booking and can check it in during the reserved window.

### M13 — Admin operations and reports

- **Objective** — add the minimal operating overview.
- **Files** — `admin/src/`, report migration and API routes.
- **Dependencies** — M07, M10.
- **Output** — live counts, booking and user summaries, listing reports and resolution.
- **Tests** — counts from seeded data, report state changes and UI tests.
- **Done** — an operator can review a report and record its resolution.

### M14 — Demo integration

- **Objective** — prove the central journey on a clean environment.
- **Files** — seed data, integration tests, `README.md` and demo runbook.
- **Dependencies** — M01 through M13.
- **Output** — repeatable demo scenario, Android debug build and admin build.
- **Tests** — submission to approval to search to booking to owner check-in, conflict and cancellation, plus clean migration replay.
- **Done** — a second contributor reproduces the journey with synthetic data and records remaining limitations.

## Test approach

Use Flutter unit and widget tests and an Android integration smoke test. Use pgTAP for database rules and separate concurrent connections for race tests. Test Edge Function business logic with Deno tests and the admin with Vitest and React Testing Library. Run local integration tests against Supabase. The product's security and real-data readiness require a separate qualified review before a pilot.

## First implementation task

Begin with M01 only after approval. Create the Android project with Flutter's generator, using provisional application ID `com.example.sthavya_mobile`. Production identity remains undecided. Use only Flutter SDK, `flutter_test` and the generated `flutter_lints` dependency. Record Flutter 3.50.4 in `.flutter-version` and document prerequisites in the root README.

Keep `lib/main.dart` as the entry point and place the app widget in `lib/app/`. Add a home screen with the STHAVYA title and an About button that opens an About screen. Test the navigation and back action. Do not add accounts, booking, maps, admin, backend or additional packages in M01.

Run from the repository root after verifying the prerequisites.

```bash
flutter --version
flutter create --platforms=android --org com.example --project-name sthavya_mobile mobile
cd mobile
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

Replace the generated counter test with the shell widget test. Expected results are Flutter 3.50.4, clean formatting and analysis, passing widget tests and a debug APK at `mobile/build/app/outputs/flutter-apk/app-debug.apk`. Android build requires the Android SDK and accepted SDK licences. If tooling is absent, report the blocked checks accurately.

## Prompt for the coding model

```text
Read AGENTS.md and docs/IMPLEMENTATION_PLAN.md, then implement M01 only. Use Flutter 3.50.4 and create the Android-only mobile project with provisional ID com.example.sthavya_mobile. Add .flutter-version and a root README with prerequisites and commands. Replace the counter with a Material STHAVYA home screen and an About screen reachable by a button, with back navigation. Keep main.dart as the entry point and put the app widget under lib/app/. Add a widget test for the navigation and back action. Use only the Flutter SDK and generated test/lint dependencies. Run formatting, flutter analyze, flutter test and flutter build apk --debug when tooling is available. Report results and any blocked checks. Preserve the original specification and stop after M01.
```
