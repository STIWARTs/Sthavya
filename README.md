<p align="center">
  <img src="admin/public/Sthavya_Logo_Transparent.png" alt="STHAVYA Logo" width="110" />
</p>

<h1 align="center">STHAVYA</h1>

<p align="center">
  <strong>Peer-to-peer private residential parking marketplace — Raipur, Bhilai &amp; Durg (<code>Asia/Kolkata</code>).</strong>
</p>

STHAVYA turns unused residential parking bays into bookable, time-windowed slots for drivers heading to hospitals, offices, markets, and transit hubs.

- **Role-based apps** — Drivers search, route, reserve, and check in with QR references; Owners publish bays through a guided 5-step wizard; Admins verify evidence before any bay goes live.
- **Transactional scheduling** — PostgreSQL 17 + PostGIS exclusion constraints and row locks prevent double bookings and owner block conflicts.
- **Offline-ready UI** — Flutter Android and React Admin with bundled fonts and full Light/Dark mode support.

> **Demo notice:** All listings, reviews, bookings, and attachments are synthetic `DEMO` records. **No real payments are collected** (`payment_status = NOT_REQUIRED`), no identity documents are stored, and no continuous background location tracking is performed.

---

## Key Features

| Surface | Capabilities |
| --- | --- |
| **Driver (Flutter)** | Full-bleed MapLibre map with **Standard**, **3D**, **Dark**, and **Satellite** views, floating 2-row trip pill, OSRM shortest road-path routing, constant-size price plate markers, single-scroll listing sheet, QR booking confirmation, **Upcoming / Past** ticket history, booking cancellation, and **Light / Dark mode** toggle in Profile. |
| **Owner (Flutter)** | Guided **5-step listing wizard** (location, dimensions, vehicle compatibility, pricing/hours, photos & authority declaration), dashboard counts (**Drafts / Pending / Approved**), **In review** status badges, reservation check-in via booking reference, checkout completion, and role switching to Driver mode. |
| **Admin (React + Vite)** | Live Supabase Auth + Edge API integration (with offline `DEMO` adapter fallback), **Overview** metrics strip, **Needs your attention** queue, **Review queue** with to-scale bay plan SVG, 7-day IST weekly hours, OSM map pin, photo lightbox, gated document viewer, 5-item verification checklist, **Bookings** drawer, **Reports** resolution workflow, and **Light / Dark mode** toggle. |
| **Backend (Supabase)** | PostgreSQL 17 + PostGIS migrations, radius search and quote calculation (integer paise), shared schedule exclusion constraints, private access details scoped to active bookings, audit logs, and versioned REST Edge Function (`/functions/v1/api/v1`). |

---

## System Architecture

### Overview Diagram

![Smart Parking Marketplace System Architecture](docs/ss/parking-system-architecture.svg)

### Implemented Stack Architecture

```mermaid
flowchart TB
  subgraph Clients["Client Applications"]
    Driver["Flutter Android App<br/>(Driver Mode)"]
    Owner["Flutter Android App<br/>(Owner Mode)"]
    Admin["React + TypeScript + Vite<br/>(Admin Console)"]
  end

  subgraph MapServices["External Map & Geo Services (Demo Endpoints)"]
    OFM["OpenFreeMap Vector Styles<br/>(Light / 3D / Dark)"]
    Esri["Esri World Imagery<br/>(Satellite Raster)"]
    OSRM["OSRM Routing &<br/>Nominatim Geocoding"]
  end

  subgraph Supabase["Supabase Local Stack"]
    Auth["Supabase Auth<br/>(JWT + Role Claims)"]
    Edge["Edge Function API<br/>(/functions/v1/api/v1)"]
    DB[("PostgreSQL 17 + PostGIS<br/>Schedule Exclusion Constraints")]
    Storage["Supabase Storage<br/>(Listing Photos & Docs)"]
  end

  Driver --> Edge
  Owner --> Edge
  Admin --> Edge
  Driver --> Auth
  Owner --> Auth
  Admin --> Auth

  Driver --> OFM
  Driver --> Esri
  Driver --> OSRM

  Edge --> DB
  Edge --> Storage
```

---

## End-to-End Flow

```mermaid
flowchart LR
  subgraph OwnerFlow["Owner"]
    O1["Create Listing<br/>(5-step wizard)"] --> O2["Upload Photos &<br/>Authority Declaration"]
    O2 --> O3["Submit Listing<br/>(Status: In review)"]
  end

  subgraph AdminFlow["Admin"]
    A1["Review Queue<br/>(Photos, Doc, Map, Bay Plan)"] --> A2{"5/5 Checklist<br/>& Doc Viewed"}
    A2 -->|Approve| A3["Listing Live<br/>(APPROVED)"]
    A2 -->|Reject + Reason| A4["Listing Rejected<br/>(REJECTED)"]
  end

  subgraph DriverFlow["Driver"]
    D1["Plan Trip & Search<br/>(Trip Pill / Editor)"] --> D2["View Map Plates &<br/>OSRM Road Route"]
    D2 --> D3["Review Quote &<br/>Request Booking"]
    D3 --> D4["QR Confirmation &<br/>Gate Check-in"]
  end

  O3 --> A1
  A3 --> D1
  D4 --> O4["Owner Check-in &<br/>Checkout Complete"]
```

---

## Screenshots

> **Note:** These screenshots are from an earlier version of STHAVYA. The app is actively updated with new UI, 3D navigation, avatars, and features—please install the latest release APK or run the app directly to see the current interface.

### Driver App

| Sign In | Map (Light) | Map (Dark) | Search & Trip Editor |
| :---: | :---: | :---: | :---: |
| ![Driver Sign In](docs/ss/Driver/Sign%20in.png) | ![Driver Map Light](docs/ss/Driver/MapLight.png) | ![Driver Map Dark](docs/ss/Driver/MapDark.png) | ![Driver Search](docs/ss/Driver/Search.png) |

| Parking Preview | Parking Details | Review Booking | Payment (Demo) |
| :---: | :---: | :---: | :---: |
| ![Parking Preview](docs/ss/Driver/Parking.png) | ![Parking Details](docs/ss/Driver/ParkingDetails.png) | ![Review Booking](docs/ss/Driver/ReviewBooking.png) | ![Demo Payment](docs/ss/Driver/Payment.png) |

| Upcoming Bookings | Past Bookings | Profile & Dark Mode |
| :---: | :---: | :---: |
| ![Upcoming Bookings](docs/ss/Driver/BookingUpcoming.png) | ![Past Bookings](docs/ss/Driver/PastBooking.png) | ![Driver Profile](docs/ss/Driver/Profile.png) |

### Owner App

| Account Creation | Owner Listings | Step 1 | Step 2 |
| :---: | :---: | :---: | :---: |
| ![Owner Account Creation](docs/ss/Owner/AccountCreation.png) | ![Owner Listings](docs/ss/Owner/Listings.png) | ![Add Listing Step 1](docs/ss/Owner/AddListing1.png) | ![Add Listing Step 2](docs/ss/Owner/AddListing2.png) |

| Step 3 | Step 4 | Step 5 |
| :---: | :---: | :---: |
| ![Add Listing Step 3](docs/ss/Owner/AddListing3.png) | ![Add Listing Step 4](docs/ss/Owner/AddListing4.png) | ![Add Listing Step 5](docs/ss/Owner/AddListing5.png) |

### Admin Console

| Overview | Review Queue |
| :---: | :---: |
| ![Admin Overview](docs/ss/Admin/overview.png) | ![Admin Review Queue](docs/ss/Admin/Review.png) |

| Bookings | Reports |
| :---: | :---: |
| ![Admin Bookings](docs/ss/Admin/booking.png) | ![Admin Reports](docs/ss/Admin/report.png) |

---

## Tech Stack

- **Mobile:** Flutter (`material_ui`), `maplibre_gl`, `geolocator`, `lucide_icons_flutter`, `skeletonizer`, `flutter_svg`, `flutter_animate`, `qr_flutter`, `image_picker`, `supabase_flutter`
- **Admin:** React 19, TypeScript, Vite 6, Tailwind CSS v4, `lucide-react`, `motion`, `@supabase/supabase-js`, Vitest
- **Backend:** Supabase (PostgreSQL 17 + PostGIS, Auth, Storage, Deno Edge Functions)
- **Maps & Geo:** OpenFreeMap vector styles (customized locally), Esri World Imagery raster tiles, OSRM routing, Nominatim geocoding

---

## Prerequisites

- **Docker Engine / Desktop** running
- **Supabase CLI** (local PostgreSQL 17 + PostGIS)
- **Deno CLI** (for Edge Function tests)
- **Flutter** (Dart 3.14+) + Android SDK (API 24+, tested on API 36 emulator)
- **Node.js** + npm (for `admin/`)

---

## Quick Start

### 1. Start Docker, local Supabase & Edge Functions

Docker is required because `supabase start` automatically pulls and runs PostgreSQL 17 + PostGIS, Auth (`gotrue`), Storage, Studio, Mailpit, Kong, Realtime, Logflare, and the Edge Runtime (~6.4 GB on first run; cached afterwards — no manual image pulls needed). Make sure **Docker Engine / Docker Desktop** is running first:

```bash
# Verify Docker is running
docker info

# Start local Supabase containers, reset DB with migrations + seed, and serve Edge API
supabase start
supabase db reset
supabase functions serve api
```

- API: `http://127.0.0.1:54321`
- Studio: `http://127.0.0.1:54323`
- Mailpit: `http://127.0.0.1:54324`

To stop the local containers when finished:

```bash
supabase stop
```

### 2. Run the Android mobile app (`mobile/`)

On an Android emulator, the host machine is reachable at `10.0.2.2`. Pass the local **anon** key from `supabase status` (never a service-role key):

```bash
cd mobile
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

### 3. Run the Admin Console (`admin/`)

To connect to your live local Supabase backend, create `admin/.env.local` (gitignored):

```env
VITE_SUPABASE_URL=http://127.0.0.1:54321
VITE_SUPABASE_ANON_KEY=<local-anon-key>
```

Then install and start:

```bash
cd admin
npm install
npm run dev
```

Open `http://localhost:5173`. Without `.env.local`, the admin console automatically falls back to the offline `DEMO` adapter (`createDemoAdminApi`).

---

## Environment Variables

| App | Variable | Required | Description |
| --- | --- | --- | --- |
| `mobile/` | `SUPABASE_URL` | Yes | Passed via `--dart-define`; use `http://10.0.2.2:54321` on Android emulator |
| `mobile/` | `SUPABASE_ANON_KEY` | Yes | Local Supabase publishable/anon key (never service-role) |
| `mobile/` | `MAP_STYLE_LIGHT_URL` / `DARK` / `3D` | No | Overrides bundled MapLibre style assets |
| `mobile/` | `MAP_SATELLITE_TILE_URL` | No | Overrides Esri World Imagery raster tile template |
| `mobile/` | `GEOCODING_BASE_URL` / `ROUTING_BASE_URL` | No | Overrides Nominatim / OSRM demo endpoints |
| `admin/` | `VITE_SUPABASE_URL` | No | Enables live Edge API mode when set with anon key |
| `admin/` | `VITE_SUPABASE_ANON_KEY` | No | Publishable/anon key for admin sign-in |

---

## API Overview

Base path: `/functions/v1/api/v1` (authenticated with Supabase JWT).

| Area | Endpoints |
| --- | --- |
| **Discovery** | `GET /search` (PostGIS radius + quote), `GET /listings/:id` |
| **Bookings (Driver)** | `POST /bookings`, `GET /bookings`, `GET /bookings/:id`, `POST /bookings/:id/cancel` |
| **Owner Operations** | `GET /owner/listings`, `POST /owner/listings`, `PATCH /owner/listings/:id`, `POST /owner/listings/:id/submit`, `GET /owner/bookings`, `POST /owner/bookings/:id/check-in`, `POST /owner/bookings/:id/complete` |
| **Admin Review** | `GET /admin/listings`, `GET /admin/listings/:id`, `POST /admin/listings/:id/review`, `POST /admin/listings/:id/documents/:docId/review`, `POST /admin/listings/:id/suspend` |

---

## Verification & Testing

```bash
# Database pgTAP tests
supabase test db

# Concurrent booking-vs-block race test
bash supabase/tests/concurrency/block_booking_race.sh

# Edge API Deno tests
cd supabase/functions/api && deno test

# Flutter format, analyze, and widget/unit tests (20 tests)
cd mobile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

# Admin typecheck, Vitest tests (5 tests), and production build
cd admin
npm run typecheck
npm test -- --run
npm run build
```

---

## Security & Privacy Guardrails

- **Role enforcement:** Admin endpoints require `profiles.account_type = 'ADMIN'`. Public sign-up cannot self-assign `ADMIN`.
- **Private access gating:** Exact gate addresses and access instructions are exposed only to participating active bookings (`CONFIRMED` / `CHECKED_IN`).
- **Money & time integrity:** All monetary amounts are stored as integer **paise** (`INR`); all timestamps are stored as `timestamptz` and displayed in `Asia/Kolkata`.
- **No sensitive demo data:** No real payments, government IDs, or continuous driver location histories are collected in the demo.

---

## Roadmap

- Wire admin **Bookings** and **Reports** tables directly to live Edge API endpoints (customer, plate number, commission, timeline, report priority & attachments).
- Integrate a regulated Indian payment gateway (UPI / Razorpay) behind explicit escrow and refund workflows.
- Add Hindi localization (bundled **Hind** fonts already include Devanagari glyphs).
- Replace public demo map/routing endpoints with self-hosted or commercial SLA providers before pilot launch.

---

## Contributing

1. Create a focused branch from `main` (keep `mobile/` and `admin/` changes in separate PRs).
2. Run the relevant checks (`flutter analyze` + `flutter test` for mobile; `npm run typecheck`, `npm test`, `npm run build` for admin; `supabase test db` / `deno test` for backend).
3. Open a pull request targeting `main` with a clear summary, validation results, and a Mermaid flow diagram where helpful.
4. Merge via PR after checks pass — do not commit directly to `main`.

---

## Limitations Before a Real-Data Pilot

- Public demo endpoints (OpenFreeMap, Esri World Imagery, OSRM, Nominatim) do not provide production SLAs; self-hosted or commercial providers are required before launch.
- Admin review verifies submission completeness only and does not establish property title or identity verification.
- Admin Bookings and Reports tables currently read from local demo state for fields not yet returned by the Edge API.
- Qualified security, privacy (DPDP), legal, and operational reviews are required before handling real users, payments, or ownership documents.
