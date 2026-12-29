# STHAVYA architecture

## Scope and decision

This is the five-day Android-first demonstration described in [the original specification](MvpEngineeringSpecification.md). The architecture also provides a starting point for a controlled pilot. It is not a commercial launch approval. The central journey is owner submission, admin review, destination search, reservation, and owner check-in. A listing represents one independently bookable bay. All sample listings and bookings are visibly labelled DEMO. No money is collected.

Use one Flutter Android app for drivers and owners, one small React web application for administrators, and one managed Supabase backend. PostgreSQL is the system of record. PostGIS supports nearby search. There are no independent application servers or microservices.

## Components

| Component | Responsibility |
| --- | --- |
| Flutter / Dart | Role-aware navigation, forms, destination search, map/list, booking and history |
| React / TypeScript / Vite | Admin review, booking overview, basic reports and counts |
| Supabase Auth | Shared account and session experience for the two clients |
| Supabase Edge Functions / TypeScript | One versioned REST entry point, HTTP validation and response mapping |
| PostgreSQL | Business records, scheduling transactions, state transitions and durable constraints |
| PostGIS | Radius search and straight-line distance |
| Supabase Storage | Listing photos and optional synthetic review attachments |
| Google Maps Platform | Android map display and Places destination lookup |
| In-app status views | Booking and listing updates from current records, with no push service in V1 |

## System diagram

```mermaid
flowchart LR
    D[Driver] --> M[Flutter Android]
    O[Owner] --> M
    A[Administrator] --> W[React admin]
    M --> AU[Supabase Auth]
    W --> AU
    M --> API[Supabase Edge API]
    W --> API
    API --> DB[(PostgreSQL + PostGIS)]
    M --> S[Supabase Storage]
    W --> S
    API --> S
    M --> G[Google Maps SDK]
    API --> P[Google Places API]
```

The API uses storage metadata for review operations. The clients handle file transfer through the storage integration. The exact storage and account controls require a separate qualified security review before any real-data pilot.

## Design reference

Read [the UI/UX design guide](UI_UX_DESIGN_GUIDE.md) and **ADR 08** in [DECISIONS.md](DECISIONS.md) before modifying any screen. Shared Flutter design tokens live in `mobile/lib/app/theme/sthavya_theme.dart`, reusable components in `mobile/lib/app/widgets/`, and vector assets in `mobile/assets/svg/`. The React admin (M07+) mirrors those tokens with Tailwind CSS v4, `shadcn/ui`, `lucide-react` and `motion`.

## Application structure

Flutter uses feature folders with views and view models, repositories for data access, and small services for external integrations. Use Flutter SDK ChangeNotifier for local view state and constructor injection. Keep pricing and availability authoritative on the backend. Avoid a dependency injection framework and code generation until justified. Admin uses page components and a small API client. The backend uses native HTTP handling in one Edge Function, with PostgreSQL functions for operations that must be atomic. There is no separate Node backend.

## Data flows

1. Account users sign in through Supabase Auth. The app loads their profile and presents driver or owner navigation. Owners can also drive. Admins use the web interface.
2. An owner creates a draft, adds photos and declares authority, then submits it. An administrator reviews the submission. Approval makes it discoverable when active.
3. The API mediates Google Places suggestions and resolves a selected destination to coordinates. The API queries approved, active listings using PostGIS and checks the requested window, operating hours, vehicle compatibility and schedule. Results contain an approximate map position and rounded straight-line distance.
4. A driver reviews the quote and submits a booking request. A database transaction locks the listing, revalidates current conditions and writes the reservation and booking. The schedule constraint rejects overlaps. The API returns the booking and its reference.
5. The owner sees reservations for their listing and enters the booking reference shown alongside the QR for check-in. Cancellation and checkout follow the lifecycle in [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md).

## Boundaries and operations

The API contract is in [API_CONTRACT.md](API_CONTRACT.md). Migrations and local seed data define the database. The local Supabase CLI and container runtime support reproducible development. Use a separate hosted Supabase project for the shared demo and static hosting for the built admin app on Cloudflare Pages. Deployment is a later milestone.

Start with one pilot city, Raipur, and synthetic listings. Use the listing time zone Asia/Kolkata for the pilot. The schema retains a time zone field for future cities. Additional cities require operational and legal decisions as well as data, pricing and time-zone review. Keep the single backend until measured load or team ownership warrants a split.

No live occupancy, automatic gate access, payment settlement, push notifications or identity verification is implied. A production pilot needs property authority checks, support ownership, legal review, operating agreements, privacy review, backup/restore planning and a separate security assessment. These are launch gates, not claims of readiness.
