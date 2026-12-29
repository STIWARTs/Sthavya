# STHAVYA Demo Runbook (M14)

Repeatable end-to-end demo guide for the synthetic Raipur parking marketplace.

## Prerequisites

- Docker running + Supabase CLI
- Deno CLI (`~/.deno/bin/deno`)
- Flutter 3.50.4 stable + Android SDK (`sthavya_api36` emulator)
- Node.js + npm (for `admin/`)

## 1. Start Backend & Edge API

```bash
supabase start
supabase db reset
supabase functions serve api --no-verify-jwt
```

All 9 ordered migrations apply cleanly and load synthetic `DEMO` seed records.

## 2. Run Full Verification Suite

```bash
# Database pgTAP tests (9 files, 130 tests)
supabase test db

# Concurrency race test (booking vs block)
bash supabase/tests/concurrency/block_booking_race.sh

# Edge API Deno tests (5 files, 21 tests)
cd supabase/functions/api && ~/.deno/bin/deno test

# Flutter mobile app (format, lint, 16 widget tests)
cd mobile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

# React Admin Console (typecheck, 3 Vitest tests, production build)
cd admin
npm run typecheck
npm test
npm run build
```

## 3. Repeatable Demo Journey

1. **Owner registration & submission (Flutter Android):**
   - Sign up as a `DEMO` **Owner** (`SUPABASE_URL=http://10.0.2.2:54321`).
   - Open **Add listing** (5-step wizard): fill Location (use `Use sample Raipur coords`), Bay details, Price & hours, upload a photo (`Add DEMO bay photo`), attach optional synthetic note, check **Authority declaration**, and tap **Submit for review** → status becomes `PENDING`.
2. **Admin review (React web console):**
   - Run `cd admin && npm run dev` and open `http://localhost:5173`.
   - Inspect the submission, photos, and synthetic attachment in **Review queue**.
   - Enter a reason and click **Approve** → status becomes `APPROVED` (`is_active = true`).
   - Inspect **Overview**, **Bookings**, and **Reports** from the synced top pill bar or left icon rail.
3. **Driver discovery & booking (Flutter Android):**
   - Switch to **Driver mode** (or sign up as a Driver).
   - On **Search**, choose a Raipur sample destination, tap **Search parking**, toggle **List | Map**, inspect filters, and open **Parking details**.
   - Tap **Review booking** → **Confirm booking** (`Demo booking — no payment collected.`).
   - Note the generated **QR code** and UUID booking reference.
4. **Owner check-in & checkout (Flutter Android):**
   - Switch to **Owner mode** → **Bookings**.
   - Tap **Check in**, enter the booking reference → status becomes `CHECKED_IN`.
   - Tap **Complete checkout** → status becomes `COMPLETED`.

## Known Demo Limitations

- **Payments:** No real payment gateway; all totals are estimates (`NOT_REQUIRED`).
- **Maps & Places:** Live Google Maps tiles and Places autocomplete require a configured API key; the app uses a labelled local Raipur destination list and approximate-pin view per ADR 04.
- **Verification:** Admin review checks submission completeness only and does not establish property title or identity verification.
- **Admin live wiring:** The React admin console includes both the real Edge API client (`createEdgeAdminApi`) and an in-memory DEMO adapter (`createDemoAdminApi`) so UI previews work offline without an authenticated admin session.
- **Pilot readiness:** Independent security, privacy (DPDP), legal, and operational reviews are required before any real-data pilot.
