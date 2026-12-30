<p align="center">
  <img src="admin/public/Sthavya_Logo_Transparent.png" alt="STHAVYA Logo" width="104" />
</p>

<h1 align="center">STHAVYA</h1>

<p align="center">
  <strong>Transactional peer-to-peer private parking marketplace — Raipur, Bhilai &amp; Durg (<code>Asia/Kolkata</code>).</strong>
</p>

<p align="center">
  <a href="https://github.com/STIWARTs/Sthavya/releases/tag/v1.4.3"><img src="https://img.shields.io/badge/release-v1.4.3-0B1A33?style=flat-square" alt="Release v1.4.3" /></a>
  <img src="https://img.shields.io/badge/mobile-Flutter%20%7C%20Dart%203.14+-02569B?style=flat-square" alt="Flutter" />
  <img src="https://img.shields.io/badge/admin-React%2019%20%7C%20TS%20%7C%20Vite%206-1D5FE0?style=flat-square" alt="Admin" />
  <img src="https://img.shields.io/badge/backend-PostgreSQL%2017%20%2B%20PostGIS%20%7C%20Deno-3ECF8E?style=flat-square" alt="Supabase" />
  <img src="https://img.shields.io/badge/maps-MapLibre%20GL%20%7C%20OSRM%20%7C%20OSM-1E293B?style=flat-square" alt="Maps" />
</p>

STHAVYA converts underutilized residential parking bays into time-windowed, conflict-free reservable inventory. Rather than treating scheduling as optimistic client state, it enforces booking and owner-block exclusivity at the storage engine layer via **PostgreSQL 17 + PostGIS GiST exclusion constraints**, row-level locking on listing records, and a `private` schema boundary behind a typed **Deno Edge Function** REST API.

- **Strict role isolation:** `DRIVER`, `OWNER`, and `ADMIN` accounts are isolated at both the UI shell and database RPC/RLS layers (runtime role-switching was intentionally removed and `public.enable_owner_mode()` dropped in `20261230220500`).
- **Deterministic financial & temporal invariants:** All currency is stored as integer **paise** (`bigint`, INR); all timestamps are `timestamptz` rendered in `Asia/Kolkata` (`IST`, `+05:30`).
- **Native 3D map & navigation engine:** Flutter `maplibre_gl` with locally styled vector layers, classic OSM raster tiles, satellite imagery, OSRM `polyline6` routing, polyline snapping, and a real **3D extruded red sedan** (`fill-extrusion` X/Y/Z geometry).
- **Cloud-ready & offline-testable:** Ships standalone Android APKs targeting **Supabase Cloud** (`mbgkymnqsfushzeacwyo`), runs identically against local Docker Supabase, and includes an offline `DEMO` adapter fallback for the Admin Console.

> [!IMPORTANT]
> **Pilot / Demo Boundary:** No real payments are collected (`payment_status = 'NOT_REQUIRED'`). Synthetic seeded listings (including 20 Raipur bays in `supabase/seeds/raipur_20_owners.sql`) are provided for development and verification. No government identity documents or continuous background location histories are persisted.

---

## Table of Contents

1. [System Architecture & Trust Boundaries](#system-architecture--trust-boundaries)
2. [Domain Model & Transactional Integrity](#domain-model--transactional-integrity)
3. [Geospatial, Mapping & 3D Navigation Engine](#geospatial-mapping--3d-navigation-engine)
4. [Client Architectures](#client-architectures)
5. [Database Migrations & Storage RLS Matrix](#database-migrations--storage-rls-matrix)
6. [REST API Contract](#rest-api-contract)
7. [Repository Topology](#repository-topology)
8. [Local Development & Cloud Operations](#local-development--cloud-operations)
9. [Environment Variables](#environment-variables)
10. [Verification & Testing](#verification--testing)
11. [Screenshots](#screenshots)
12. [Known Limitations & Pre-Pilot Checklist](#known-limitations--pre-pilot-checklist)
13. [Contributing](#contributing)

---

## System Architecture & Trust Boundaries

![Smart Parking Marketplace System Architecture](docs/ss/parking-system-architecture.svg)

```mermaid
flowchart TB
  subgraph Clients["Untrusted Clients"]
    Driver["Flutter Android App<br/>(Driver View: Search / Bookings / Profile)"]
    Owner["Flutter Android App<br/>(Owner View: Listings / Requests / Profile)"]
    Admin["React 19 + TS + Vite 6<br/>(Admin Console on Vercel)"]
  end

  subgraph Edge["Supabase Edge Runtime (Deno)"]
    API["Versioned REST Gateway<br/>/functions/v1/api/v1/*<br/>JWT Auth · Role Guards · Schema Validation"]
  end

  subgraph Data["Supabase Data Plane (PG 17 + PostGIS)"]
    Auth["Supabase Auth (GoTrue)<br/>on_auth_user_created Trigger"]
    RPC["SECURITY DEFINER RPCs<br/>(public.* delegating to private.*)"]
    Tables[("public.* Tables<br/>RLS Enabled · GiST Exclusions")]
    Storage[("Private Storage Bucket<br/>listing-media (5 MB max)")]
  end

  subgraph Geo["External Geospatial Endpoints (Demo)"]
    Tiles["MapLibre Vector Styles (local JSON)<br/>tile.openstreetmap.de · Esri World Imagery"]
    Nom["OpenStreetMap Nominatim<br/>(Forward & Reverse Geocoding)"]
    OSRM["OSRM public router<br/>(polyline6 driving/walking/cycling)"]
  end

  Driver --> Auth
  Owner --> Auth
  Admin --> Auth

  Driver --> API
  Owner --> API
  Admin --> API

  Driver --> Storage
  Owner --> Storage
  Admin --> Storage

  API --> RPC
  RPC --> Tables
  Auth --> Tables

  Driver --> Tiles
  Driver --> Nom
  Driver --> OSRM
  Owner --> Nom
```

### Key Architectural Decisions

- **No direct client writes to business tables:** `authenticated` cannot mutate `parking_listings`, `schedule_entries`, `bookings`, or `profiles.account_type` directly via PostgREST. All state transitions pass through the Edge Function (which verifies the caller's JWT and role) and invoke `service_role`-granted `SECURITY DEFINER` RPCs with `set search_path = ''`.
- **Single-source scheduling:** Both confirmed driver reservations (`BOOKING`) and owner blackouts (`BLOCK`) live in `public.schedule_entries`, preventing double-booking across competing transaction types without application-level distributed locks.
- **Scoped PII exposure:**
  - Exact gate addresses (`address_private`) and `access_instructions` are returned by `private.booking_json(id, true)` **only** to participating actors while booking status is `CONFIRMED` or `CHECKED_IN`.
  - Participating driver contact fields (`driver_name`, `driver_phone`, `driver_email`, `driver_avatar_key`) are enriched exclusively via `private.owner_booking_json()` on owner/admin booking RPCs; driver-facing responses never expose other users' metadata.
- **Private storage by default:** The `listing-media` bucket enforces MIME allowlists (`image/jpeg`, `image/png`, `image/webp`, `application/pdf`), a `5 MB` cap, and role-scoped `storage.objects` RLS policies (signed URLs issued per session).

---

## Domain Model & Transactional Integrity

### Shared Schedule Exclusion & Integrity

From [`supabase/migrations/20261229110000_shared_schedule.sql`](supabase/migrations/20261229110000_shared_schedule.sql):

```sql
constraint schedule_entries_valid_interval check (start_at < end_at),
constraint schedule_entries_id_kind_key unique (id, kind),
constraint schedule_entries_no_overlap exclude using gist (
  listing_id extensions.gist_uuid_ops with =,
  tstzrange(start_at, end_at, '[)') with &&
) where (released_at is null)
```

1. **Half-open ranges `[start_at, end_at)`** allow back-to-back bookings (e.g., `10:00–12:00` followed immediately by `12:00–14:00`) with zero artificial buffer gap.
2. **Partial GiST index (`where (released_at is null)`)** frees cancelled or no-show slots without deleting audit history.
3. **Composite foreign key `(id, entry_kind) → schedule_entries(id, kind)`** mathematically guarantees a `bookings` row can never reference a `BLOCK` schedule entry.
4. **Idempotent booking creation** is enforced via `unique (driver_id, request_id)` using client-generated UUIDv4 `request_id` tokens, surviving mobile network retries cleanly.
5. **Lock ordering protocol:** Every booking or block mutation executes `SELECT 1 FROM public.parking_listings WHERE id = $listing_id FOR UPDATE` before reading or updating schedule/booking rows, preventing write skew and deadlocks.

### State Machines

```mermaid
stateDiagram-v2
  direction LR
  [*] --> DRAFT: Owner creates draft
  DRAFT --> PENDING_REVIEW: POST /submit (complete & docs attached)
  PENDING_REVIEW --> APPROVED: Admin 5/5 checklist + doc viewed
  PENDING_REVIEW --> REJECTED: Admin rejects with reason
  REJECTED --> DRAFT: Owner revises draft
  APPROVED --> SUSPENDED: Admin suspends with reason (policy violation)
  note right of APPROVED: Read-only in Admin Review Queue\n(no post-approval reject/decline)
```

```mermaid
stateDiagram-v2
  direction LR
  [*] --> CONFIRMED: POST /bookings (idempotent, schedule locked)
  CONFIRMED --> CHECKED_IN: Owner verifies booking_code
  CONFIRMED --> CANCELLED: Driver cancels (releases schedule entry)
  CONFIRMED --> NO_SHOW: Owner marks after end_at (releases slot)
  CHECKED_IN --> COMPLETED: Owner completes checkout
  CHECKED_IN --> [*]
  COMPLETED --> [*]
  CANCELLED --> [*]
  NO_SHOW --> [*]
```

### Search Availability vs. Authoritative Booking

Search (`public.search_available_listings`) is explicitly **advisory**:
- Returns both available **and** currently occupied bays (`is_available`, `occupied_until`), sorting available inventory first so drivers immediately see when an occupied bay frees up (IST clock) rather than assuming the location has no parking.
- Coordinates returned in public search/detail are rounded to **4 decimal places** (`round(..., 4)`, ~`11 m` precision; tightened from `round(..., 2)` in `20261230195500_precise_listing_pins.sql` so neighboring bays no longer collapse onto one pixel while exact unit/gate numbers stay gated behind `address_private`).
- Authoritative availability and pricing (`amount_paise = hourly_rate_paise * hours`) are re-validated inside the booking transaction against `expected_amount_paise`.

---

## Geospatial, Mapping & 3D Navigation Engine

All map rendering, geocoding, and routing configuration lives in [`mobile/lib/features/map/`](mobile/lib/features/map/).

| Capability | Provider / Mechanism | Key Implementation Detail |
| --- | --- | --- |
| **Vector Base Styles** | Bundled MapLibre JSON (`assets/map/`) | `sthavya_light.json`, `sthavya_dark.json`, `sthavya_3d.json` (with optional raster DEM hillshade & terrain) |
| **Street (OSM) Layer** | `https://tile.openstreetmap.de/{z}/{x}/{y}.png` | Classic OSM Mapnik/Carto palette matching Admin's `MapPinCard.tsx` without an API key or `403` block |
| **Satellite Layer** | Esri `World_Imagery` REST tiles | `{z}/{y}/{x}` raster template; zero key required for demo |
| **Geocoding / Reverse** | OSM Nominatim (`geocoding_client.dart`) | 350 ms debounced live search; generation counter prevents out-of-order response clobbering |
| **Routing Engine** | OSRM (`routing_client.dart`) | `overview=full`, `geometries=polyline6`, `steps=true`, `alternatives=true`, `continue_straight=false` |
| **Pin Precision** | `GeoPoint.toString()` + MapLibre `SymbolManager` | Exact `lat`/`lng` in `_annotationSig`, `setSymbolIconAllowOverlap(true)`, `setSymbolIconIgnorePlacement(true)` |
| **3D Vehicle Marker** | MapLibre `fill-extrusion` GeoJSON layer | Multi-box X/Y/Z red sedan (`sthavya-3d-car-src` / `sthavya-3d-car-layer`): wheels, skirt, body, mirrors, cabin, roof, headlights, taillights rotated dynamically by heading |
| **Off-Road Handling** | `snapToPolyline()` + live GPS halo | Snaps car & camera tangent within `25 m` of route; keeps a glowing blue-white GPS dot underneath the 3D car at all zooms; renders a thin slate-grey lane-to-road connector strictly for `25–600 m` unmapped-lane gaps |
| **Navigation Camera** | 3D chase & recenter (`map_session.dart`) | `zoom: 18.4`, `tilt: 60°`, look-ahead bearing (~`45–60 m`), camera offset ahead of vehicle; restores `_preNav3d` state on exit |

### MapLibre Annotation Serialization & Attribution

- Rapid state changes (e.g., selecting a place → kicking off bay search → GPS fix arrival) serialize through `_requestSync()` / `_drainSync()` in [`interactive_map.dart`](mobile/lib/features/map/presentation/interactive_map.dart) so `clearSymbols()` → `addImage()` → `addSymbol()` never cancel mid-flight.
- MapLibre's native attribution `(i)` button is anchored at `AttributionButtonPosition.bottomLeft` (`Point(12, 230)`) to avoid colliding with the right-hand map controls (Layers, `+`, `-`, Recenter, Navigate).
- Straight diagonal city-wide connectors are intentionally disabled; only the exact OSRM road-following polyline (plus optional `25–600 m` local lane guide from `routeOrigin` to `geometry.first`) is drawn.

### OpenStreetMap Coverage Trade-Off

Free OSM routing engines (**OSRM**, **FOSSGIS `routing.openstreetmap.de`**, and **Valhalla**) share the same underlying OpenStreetMap road graph. In smaller Indian towns where volunteers have not yet mapped inner colony lanes (for example, east of `way_id: 263130893` in Champa, CG, where all three routers snap `~417 m` to the main highway), the app surfaces an explicit **`"Head <dist> to nearest mapped road"`** banner and thin local guide rather than silently hiding the snap gap. Commercial street-graph SLA providers (Google Routes, Mapbox, or HERE) are recommended for production pilot coverage of unmapped residential lanes.

---

## Client Architectures

### Mobile App (`mobile/`, Flutter Android `1.4.3+7`)

Feature-first MVVM with strict separation of concerns (`domain/` → `data/` → `presentation/`):
- **State management:** `ChangeNotifier` view models with constructor-injected repository interfaces (`AuthRepository`, `DiscoveryRepository`, `BookingRepository`, `ListingDraftRepository`, `OwnerOperationsRepository`), keeping all I/O out of widgets.
- **Navigation shell:** Lazy-mounted `IndexedStack` in [`home_screen.dart`](mobile/lib/app/home_screen.dart) preserves tab scroll/map/search state across switches without redundant DB fetches.
- **Design system:** Explicit `SthavyaTheme` & `SthavyaTokens` (`Barlow Semi Condensed` + `Hind` with bundled Devanagari glyphs, `tabular-nums` for prices/times/distances, `lucide_icons_flutter`, `skeletonizer`, `flutter_animate`), defaulting to `ThemeMode.light` with `SharedPreferences` persistence.
- **Intro & Identity:** Fullscreen `sthavya_intro.mp4` (`video_player`, `1080×2400`) over a plain-white Android 12+ splash, plus 10 bundled cartoon avatars (`assets/avatars/avatar_01..10.png/.svg`) rendered via [`sthavya_avatar.dart`](mobile/lib/app/widgets/sthavya_avatar.dart) and randomly assigned at account creation.
- **Driver Flow:** Opens with an empty search bar (no pre-filled city default), **location-only** live Nominatim dropdown, popular Raipur shortcuts (verified exact OSM coordinates, e.g., Magneto Mall `21.2407, 81.6842`), long-press pin drop, dynamic **Nearest** / **Cheapest** chips, floating blue **Navigate** button for any pinned/searched spot or bay, swipeable signed photo carousel, `1–12 hr` duration stepper with live IST quote, occupied-bay `Occupied · Free at HH:MM` badges, QR confirmation, and Upcoming/Past ticket management.
- **Owner Flow:** 5-step listing wizard with interactive MapLibre location picker (Nominatim search + live GPS halo), two-/four-wheeler compatibility toggle, post-selection bay dimensions with fit hints, safety/amenity chips (`CCTV`, `Security guard`, `Gated entry`, `Well lit`, `EV charging`, `24×7 access`), auto-compressed photo & PDF uploads (`5 MB` max, `file_picker` / `image_picker`), status summary strip, and **Owner bookings** with status filter chips, driver cartoon avatar, copyable phone/email/reference sheet, check-in verification, checkout completion, and no-show handling.

### Admin Console (`admin/`, React 19 + TypeScript + Vite 6 + Tailwind CSS v4)

- **Dual-mode API adapter:** Connects to live Supabase Auth + Edge Function when `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are configured; falls back cleanly to the deterministic offline `DEMO` adapter (`createDemoAdminApi`) otherwise.
- **Master-detail Review Queue:** 3-column `lg:`/`xl:` layout with sticky scrollable submissions list, real 1-hour signed `listing-media` thumbnails (`SubmissionThumb`), photo lightbox, gated PDF/image modal viewer, to-scale [`BayPlan.tsx`](admin/src/components/BayPlan.tsx) vehicle-fit SVG, 7-day IST weekly hours, fixed OSM `&marker=lat,lng` [`MapPinCard.tsx`](admin/src/components/MapPinCard.tsx), and 5-item verification checklist. Approved submissions open **read-only** (no post-approval reject/suspend actions).
- **Refined chrome:** 6 px theme-aware subtle scrollbars, `lucide-react` uniform stroke icons, `motion` transitions, and Light/Dark mode support.

---

## Database Migrations & Storage RLS Matrix

### Ordered Migrations (`supabase/migrations/`)

| Migration | Responsibility |
| --- | --- |
| `20261229100000_initial_profiles_and_listings.sql` | Core `profiles` and `parking_listings` schema (`geography(Point, 4326)`) |
| `20261229110000_shared_schedule.sql` | `schedule_entries` (GiST exclusion), `bookings`, `private` schema & integrity triggers |
| `20261229120000_profiles_auth_trigger.sql` | `handle_new_auth_user()` trigger preventing client-assigned `ADMIN`, `profiles` RLS |
| `20261229130000_listing_drafts.sql` | `assert_listing_owner()`, draft CRUD RPCs, `listing_draft_json()` |
| `20261229140000_listing_submission_and_media.sql` | Photo/document metadata tables, submission validation, `listing-media` bucket |
| `20261229150000_admin_review.sql` | Admin queue, document review gating, approve/reject/suspend & audit logs |
| `20261229160000_search_and_quote.sql` | PostGIS radius search and integer-paise quote calculation |
| `20261229170000_booking_lifecycle.sql` | Atomic create/cancel/check-in/complete/no-show lifecycle RPCs |
| `20261229180000_admin_reports_and_overview.sql` | Admin overview metrics and reporting endpoints |
| `20261230190000_admin_storage_read_policy.sql` | `private.is_admin_user()` + Storage `SELECT` on all `listing-media` for `ADMIN` |
| `20261230195500_precise_listing_pins.sql` | Public search/detail coordinate precision `round(..., 2)` → `round(..., 4)` (~`11 m`) |
| `20261230200500_driver_photo_read_policy.sql` | `private.is_public_listing_photo()` — drivers sign `photos/` only for `APPROVED` active bays |
| `20261230201000_show_occupied_listings_status.sql` | Return occupied bays with `is_available` & `occupied_until`, ordering available first |
| `20261230203000_owner_booking_driver_details.sql` | `private.owner_booking_json()` exposing driver name/phone/email only to owners/admins |
| `20261230204500_profile_avatars.sql` | Random `avatar_key` (`avatar_01`–`avatar_10`) column, backfill, trigger & owner booking field |
| `20261230205500_enable_owner_mode_rpc.sql` | Historical role-upgrade RPC (superseded and removed below) |
| `20261230220500_drop_enable_owner_mode_rpc.sql` | Dropped `public.enable_owner_mode()` after enforcing strict role separation |

### Storage RLS Matrix (`listing-media` Private Bucket)

| Role | `{listing_id}/photos/*` | `{listing_id}/documents/*` |
| --- | --- | --- |
| **Owner** (own editable listing) | Read / Write / Delete | Read / Write / Delete |
| **Driver** (`authenticated`) | `SELECT` only if listing is `APPROVED` & `is_active = true` | Denied |
| **Admin** (`account_type = 'ADMIN'`) | `SELECT` all | `SELECT` all |
| **Anon** | Denied | Denied |

---

## REST API Contract

Base path: `/functions/v1/api/v1` (implemented in [`supabase/functions/api/index.ts`](supabase/functions/api/index.ts)). Every request requires a valid Supabase JWT unless explicitly public; validation modules (`*_validation.ts`) reject malformed payloads with structured `{ error: { code, message } }` JSON and `snake_case` field names.

| Area | Method & Route | Auth / Role | Purpose |
| --- | --- | --- | --- |
| **Discovery** | `GET /v1/listings` | Any authenticated | PostGIS radius search, filters, advisory quote, `is_available`, `occupied_until` |
| | `GET /v1/listings/:id` | Any authenticated | Public listing specs, rounded coords, operating hours, photo paths |
| **Driver Bookings** | `POST /v1/bookings` | Any authenticated | Idempotent booking creation (`request_id`, `expected_amount_paise`) |
| | `GET /v1/bookings` | Any authenticated | Paginated driver bookings (`?status=&limit=&offset=`) |
| | `GET /v1/bookings/:id` | Participating actor / Admin | Full detail (includes private gate address while active) |
| | `POST /v1/bookings/:id/cancel` | Owning driver | Cancels booking and releases `schedule_entries` row |
| **Owner Listings** | `GET /v1/owner/listings` | `OWNER` | List owner's drafts and published listings |
| | `POST /v1/owner/listings` | `OWNER` | Create listing draft |
| | `GET / PATCH /v1/owner/listings/:id` | `OWNER` | Read or update editable draft |
| | `POST /v1/owner/listings/:id/submit` | `OWNER` | Validate completeness & transition to `PENDING_REVIEW` |
| | `POST /v1/owner/listings/:id/photos` | `OWNER` | Register uploaded bay photo |
| | `DELETE /v1/owner/listings/:id/photos/:photoId` | `OWNER` | Remove bay photo metadata |
| | `POST /v1/owner/listings/:id/documents` | `OWNER` | Register uploaded supporting document |
| | `DELETE /v1/owner/listings/:id/documents/:docId` | `OWNER` | Remove document metadata |
| **Owner Operations** | `GET /v1/owner/bookings` | `OWNER` | Reservations with enriched driver name/phone/email/avatar |
| | `POST /v1/owner/bookings/:id/check-in` | Listing `OWNER` / `ADMIN` | Verify `booking_code` and transition to `CHECKED_IN` |
| | `POST /v1/owner/bookings/:id/complete` | Listing `OWNER` / `ADMIN` | Complete checkout (`COMPLETED`) |
| | `POST /v1/owner/bookings/:id/no-show` | Listing `OWNER` / `ADMIN` | Mark `NO_SHOW` after `end_at` and release slot |
| **Admin Review** | `GET /v1/admin/listings` | `ADMIN` | Filterable review queue |
| | `GET /v1/admin/listings/:id` | `ADMIN` | Full submission details, checklist, photos & documents |
| | `POST /v1/admin/listings/:id/documents/:docId/review` | `ADMIN` | Accept/reject document evidence |
| | `POST /v1/admin/listings/:id/review` | `ADMIN` | Approve (checklist + docs gated) or reject with reason |
| | `POST /v1/admin/listings/:id/suspend` | `ADMIN` | Suspend listing with reason |

See [`docs/API_CONTRACT.md`](docs/API_CONTRACT.md) for complete request/response schemas and error codes.

---

## Repository Topology

```text
.
├── admin/                        # React 19 + TypeScript + Vite 6 + Tailwind v4 Admin Console
│   ├── src/components/           # OverviewPage, ReviewQueuePage, BookingsPage, ReportsPage, BayPlan, MapPinCard
│   ├── src/data/demoRecords.ts   # Deterministic offline DEMO adapter dataset
│   ├── src/api.ts                # Live Edge API client + offline fallback factory
│   └── src/ReviewQueuePage.test.tsx
├── mobile/                       # Flutter Android app (v1.4.3+7)
│   ├── assets/avatars/           # 10 cartoon avatars (avatar_01..10 in PNG & SVG)
│   ├── assets/fonts/             # Bundled Barlow Semi Condensed & Hind (Devanagari-ready)
│   ├── assets/intro/             # sthavya_intro.mp4 splash video (+ sthavya_intro.gif)
│   ├── assets/map/               # Local MapLibre styles (light, dark, 3d)
│   ├── lib/app/                  # SthavyaTheme, SthavyaTokens, SthavyaAvatar, HomeScreen
│   ├── lib/features/auth/        # Supabase Auth, secure storage, password recovery
│   ├── lib/features/discovery/   # Empty-default search, location dropdown, detail & duration stepper
│   ├── lib/features/bookings/    # Booking review, QR tickets, Upcoming/Past history
│   ├── lib/features/listings/    # 5-step owner wizard & interactive location picker
│   ├── lib/features/map/         # MapSession, InteractiveMap, 3D extruded car, OSRM & Nominatim
│   ├── lib/features/owner/       # Owner bookings, driver details sheet, check-in/checkout
│   └── lib/features/profile/     # Avatar header, persisted Light/Dark toggle, sign out
├── supabase/
│   ├── migrations/               # 17 ordered PostgreSQL 17 + PostGIS migrations
│   ├── functions/api/            # Deno REST Edge Function + validation modules & unit tests
│   ├── seeds/raipur_20_owners.sql# 20 synthetic Raipur owners & APPROVED bays near POIs
│   └── tests/                    # pgTAP database tests & concurrency race script
└── docs/                         # Spec, architecture, schema, API contract, ADRs & screenshots
```

---

## Local Development & Cloud Operations

### Prerequisites

- **Docker Engine / Desktop** (required only for local Supabase stack)
- **Supabase CLI** (`supabase`)
- **Deno CLI** (Edge Function tests)
- **Flutter SDK** (`Dart ^3.14.4`) + Android SDK (API 24+)
- **Node.js** + `npm` (`admin/`)

### 1. Local Supabase Stack (Docker)

```bash
docker info
supabase start
supabase db reset               # Replays all 17 migrations + seed
supabase functions serve api    # Serves /functions/v1/api/v1 on 127.0.0.1:54321
```

Endpoints: API `http://127.0.0.1:54321` · Studio `http://127.0.0.1:54323` · Mailpit `http://127.0.0.1:54324`.

### 2. Mobile App (`mobile/`)

**Against local Supabase (Android emulator uses `10.0.2.2`):**

```bash
cd mobile
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=http://10.0.2.2:54321 \
  --dart-define=SUPABASE_ANON_KEY=<local-anon-key>
```

**Against Supabase Cloud / release APK build (no USB port forwarding needed):**

```bash
cd mobile
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://mbgkymnqsfushzeacwyo.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<cloud-anon-key>
```

> [!TIP]
> Pre-built standalone cloud APKs are published under [**GitHub Releases**](https://github.com/STIWARTs/Sthavya/releases/latest) (latest: **`STHAVYA v1.4.3`**). On Linux workstations with Android Emulator `36.1.9.0` + NVIDIA driver `620.73` (where `-gpu host` can segfault with exit code `139`), pass `-gpu swiftshader_indirect -memory 2048 -cores 2 -no-snapshot-load` for stability, or deploy directly to a physical Android device.

### 3. Admin Console (`admin/`)

Create `admin/.env.local` (gitignored):

```env
VITE_SUPABASE_URL=https://mbgkymnqsfushzeacwyo.supabase.co
VITE_SUPABASE_ANON_KEY=<cloud-anon-key>
```

```bash
cd admin
npm install
npm run dev                     # http://localhost:5173
```

### 4. Deploying Admin to Vercel

1. Import **`STIWARTs/Sthavya`** in Vercel.
2. Configure **Root Directory:** `admin` · **Framework:** `Vite` · **Build Command:** `npm run build` · **Output Directory:** `dist` (do **not** leave `npm run dev`).
3. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` under **Environment Variables**.
4. Assign your production domain under **Domains** (branch/preview URLs enable Vercel Authentication by default; use the production domain or disable Deployment Protection for public access).
5. Add the deployed origin to **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs**.

### 5. Pushing Database Migrations to Cloud

```bash
supabase link --project-ref mbgkymnqsfushzeacwyo
supabase db push --linked --yes
```

---

## Environment Variables

| App | Variable | Required | Default / Notes |
| --- | --- | --- | --- |
| `mobile/` | `SUPABASE_URL` | Yes | Passed via `--dart-define` (local `http://10.0.2.2:54321` or Cloud URL) |
| `mobile/` | `SUPABASE_ANON_KEY` | Yes | Publishable/anon key only — never bundle a `service_role` key |
| `mobile/` | `MAP_STYLE_LIGHT_URL` / `DARK` / `3D` | No | Overrides bundled `assets/map/sthavya_*.json` |
| `mobile/` | `MAP_OSM_TILE_URL` | No | Default: `https://tile.openstreetmap.de/{z}/{x}/{y}.png` |
| `mobile/` | `MAP_SATELLITE_TILE_URL` | No | Default: Esri `World_Imagery` `{z}/{y}/{x}` |
| `mobile/` | `MAP_TERRAIN_TILEJSON_URL` | No | Default: `https://tiles.mapterhorn.com/tilejson.json` |
| `mobile/` | `GEOCODING_BASE_URL` | No | Default: `https://nominatim.openstreetmap.org` |
| `mobile/` | `ROUTING_BASE_URL` | No | Default: `https://router.project-osrm.org` |
| `mobile/` | `GEOCODING_USER_AGENT` | No | Default: `sthavya-mobile/1.0 (Raipur demo)` |
| `admin/` | `VITE_SUPABASE_URL` | No | Enables live Supabase mode when paired with anon key |
| `admin/` | `VITE_SUPABASE_ANON_KEY` | No | Publishable/anon key for admin sign-in |

---

## Verification & Testing

```bash
# 1. PostgreSQL pgTAP suites (9 files: schema, auth, schedule, drafts,
#    submission, admin review, search/quote, booking lifecycle, reports)
supabase test db

# 2. Concurrent independent-session booking-vs-block conflict test
bash supabase/tests/concurrency/block_booking_race.sh

# 3. Deno Edge Function validation tests
cd supabase/functions/api && deno test

# 4. Flutter static analysis, formatting, and unit/widget tests
cd mobile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-fatal-infos
flutter test test/map_services_test.dart    # Includes polyline6 & snapToPolyline checks
flutter test                                # Full suite (note: legacy tests pending refresh)

# 5. Admin TypeScript check, Vitest suite, and production bundle
cd admin
npx tsc --noEmit
npx vitest run                              # 5/5 passing
npm run build
```

---

## Screenshots

> **Note:** These screenshots are from an earlier version of STHAVYA. The app is actively updated with new UI, 3D extruded car navigation, cartoon avatars, refined owner driver details, and read-only approved admin reviews—please install the [**latest release APK (`v1.4.3`)**](https://github.com/STIWARTs/Sthavya/releases/latest) or run the app directly to see the current interface.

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

## Known Limitations & Pre-Pilot Checklist

- **Public geospatial endpoints:** OpenFreeMap, `tile.openstreetmap.de`, Esri World Imagery, Nominatim, and OSRM carry no production SLA; inner colony lanes in smaller towns (e.g., parts of Champa, CG) are incomplete in OpenStreetMap. Commercial routing/geocoding/tile providers are required before real-user launch.
- **Payments & escrow:** Payment integration (UPI / Razorpay), settlement, cancellations, and refunds are intentionally out of scope (`payment_status = 'NOT_REQUIRED'`).
- **Admin Bookings & Reports:** Secondary admin table columns not yet exposed by the Edge API currently fall back to local demo records.
- **Legacy widget tests:** Several older Flutter widget tests still assert pre-v1.1 `DEMO` pill badges and old search-bar triggers and need updating to match the v1.4 UI.
- **Compliance & legal:** Admin review verifies form completeness only — it does not establish property title or legal identity. Qualified security, privacy (**DPDP Act**), legal, and operational reviews are required before collecting real personal data, ownership deeds, or payments.

---

## Contributing

1. Branch from `main` using a scoped prefix (`feat/`, `fix/`, `chore/`, `docs/`), keeping `mobile/`, `admin/`, and `supabase/` concerns cleanly isolated where practical.
2. Run the owning project's checks before opening a PR (`flutter analyze` + relevant `flutter test`; `npx tsc --noEmit` + `npx vitest run` + `npm run build`; `supabase test db` / `deno test`).
3. Open a pull request targeting `main` with purpose, change summary, validation results (or documented limitations), and Mermaid diagrams for non-trivial flows.
4. Merge via PR after checks pass; avoid rewriting shared history or pushing unreviewed feature code directly to `main`.
