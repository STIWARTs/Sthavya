# STHAVYA

STHAVYA is a demo parking marketplace for Raipur (`Asia/Kolkata`) built with **Flutter (Android)**, **React + TypeScript + Vite (Admin Console)**, and **Supabase (PostgreSQL 17 + PostGIS, Auth, Storage, Edge Functions)**.

All listings, bookings, and attachments are synthetic `DEMO` records. **No real payments are collected** (`payment_status = NOT_REQUIRED`), and no identity documents or continuous driver location are stored.

## Design system & documentation

Before changing any mobile or admin UI, read:

- [UI/UX Design Guide](docs/UI_UX_DESIGN_GUIDE.md) — visual tokens, typography, spacing, motion, SVG assets, and component blueprints.
- [Architecture Decisions](docs/DECISIONS.md) — **ADR 08** locks the shared UI stack: Flutter (`material_ui` + `SthavyaTheme` + `lucide_icons_flutter` + `flutter_animate` + `flutter_svg` + `skeletonizer` + `google_fonts` + `qr_flutter`) and React admin (Tailwind CSS v4 + `lucide-react` + `motion`).
- [Demo Runbook](docs/DEMO_RUNBOOK.md) — repeatable end-to-end demo walkthrough and verification commands.
- [Architecture](docs/ARCHITECTURE.md), [API Contract](docs/API_CONTRACT.md), [Database Schema](docs/DATABASE_SCHEMA.md), and [Implementation Plan](docs/IMPLEMENTATION_PLAN.md).

## Project structure

- `mobile/` — Flutter Android app (Auth, Owner 5-step listing wizard with photo upload, Driver discovery & map/list toggle, QR booking confirmation & history, Owner check-in & checkout).
- `admin/` — React + TypeScript + Vite spatial frosted-glass admin console (**Review queue**, **Bookings**, **Reports**, **Overview**).
- `supabase/migrations/` — 9 ordered PostgreSQL migrations (schema, PostGIS search, shared schedule exclusion constraint, Storage RLS, admin review & reports).
- `supabase/functions/api/` — Versioned REST Edge Function (`/functions/v1/api/v1`) and Deno validation tests.
- `supabase/tests/` — pgTAP database tests and concurrent booking-vs-block race test.

## Prerequisites

- **Docker Engine / Desktop** running
- **Supabase CLI** (local PostgreSQL 17 + PostGIS)
- **Deno CLI** (for Edge Function tests)
- **Flutter 3.50.4 stable** (Dart 3.14.4) + Android SDK (API 24+)
- **Node.js** + npm (for `admin/`)

## Quick start

### 1. Local Supabase backend & Edge API

```bash
supabase start
supabase db reset
supabase functions serve api --no-verify-jwt
```

### 2. Android mobile app (`mobile/`)

On an Android emulator, the host machine is reachable at `10.0.2.2`. Pass the local **anon** key from `supabase status` (never a service-role key):

```bash
cd mobile
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

### 3. React Admin Console (`admin/`)

```bash
cd admin
npm install
npm run dev
```

Open `http://localhost:5173`. The admin console ships with an offline `DEMO` adapter by default and includes `createEdgeAdminApi` in `admin/src/api.ts` for connecting to the live Edge API with an `ADMIN` session.

## Verification commands

```bash
# Database pgTAP tests (9 files, 130 tests)
supabase test db

# Concurrent booking-vs-block race test
bash supabase/tests/concurrency/block_booking_race.sh

# Edge API Deno tests (5 files, 21 tests)
cd supabase/functions/api && deno test

# Flutter format, analysis, and widget tests (16 tests)
cd mobile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

# Admin typecheck, Vitest tests (3 tests), and production build
cd admin
npm run typecheck
npm test
npm run build
```

## Milestone status (M01–M14 complete)

| Milestone | Scope |
| --- | --- |
| M01–M03 | Flutter shell, local Supabase/PostGIS stack, shared schedule exclusion constraint |
| M04–M06 | Auth & role navigation, owner listing drafts, media upload & 5-step submit wizard |
| M07 | Admin review API, audit log, and React spatial frosted-glass review console |
| M08–M09 | PostGIS radius search & quote calculation, driver discovery list/map & detail screen |
| M10–M12 | Transactional booking API, driver QR booking/history/cancel, owner check-in/checkout |
| M13–M14 | Listing reports, overview counts, admin ops views, and [DEMO_RUNBOOK.md](docs/DEMO_RUNBOOK.md) |

## Limitations before a real-data pilot

- Live Google Maps tiles and Places autocomplete require a configured API key; the demo uses a labelled local Raipur destination list and approximate-pin view.
- Admin review checks submission completeness only and does not establish property title or identity verification.
- Qualified security, privacy (DPDP), legal, and operational reviews are required before handling real users, payments, or ownership documents.
