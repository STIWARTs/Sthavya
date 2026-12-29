# Architecture decisions and specification review

## Assessment

The specification is a sound basis for demonstrating one end-to-end marketplace transaction. Flutter, a managed PostgreSQL backend and one admin web interface fit the team described. The document explicitly calls the result a five-day presentation build. A real parking marketplace also needs an operating model, authorized supply and a commercial decision about money. Keep those distinctions visible.

| Finding | Decision or consequence |
| --- | --- |
| The five-day plan assumes parallel specialists and a demo scope. | Treat five days as a conditional demo target. The milestones below are the acceptance gates. A commercial release has a separate decision gate. |
| The specification calls both APPROVED and ACTIVE listing states, while the schema has an active flag. | Use review status plus an independent active flag. Approval activates a listing. Pausing preserves existing reservations. |
| Booking exclusion alone does not cover owner blocks or listing changes. | Use a shared schedule with one exclusion constraint for bookings and blocks. Serialize listing changes and schedule mutations on the listing row. |
| A listing may be edited after approval, but the effect on existing bookings is unspecified. | Require re-review of material changes and reject them while current or future reservations exist. Pausing stops new bookings without cancelling old ones. |
| Time zones, overnight hours, retries and stale quotes are unspecified. | Pilot in Asia/Kolkata, allow one daily interval and same-day bookings, and use request IDs and server-calculated quote checks. |
| The document alternates between QR, OTP and a booking code. | Use the booking reference as the demo code and optional QR content. No separate OTP service. |
| Administrative approval cannot establish property title or local permission. | Review completeness and declared authority for the demo. Use synthetic listings and clearly label them. A real pilot requires an operator-led verification process. |
| The price is shown although the demo collects no money. | Show the calculated estimate and the no-payment message. Defer payment collection, payouts, refund policy and reconciliation. |
| Maps and hosting costs depend on usage and eligibility. | Budget by SKU and environment. Include a saved demo destination list when map lookup is unavailable. |
| The proposed personal data includes phone, vehicle number, precise address and documents. | Omit phone and vehicle number from the default demo flow. Use synthetic attachments only and show private access details only in the participating booking view. No continuous location tracking. |
| The original scope includes dashboard counts, user controls, reports and optional push. | Keep counts, review, booking views and simple listing reports. Defer user disabling and push until operating policies exist. |
| The original account description alternates between one role and owners using driver features. | One primary account type is sufficient. OWNER includes driver capability. ADMIN is a separate operator account. |

A separate qualified security assessment is required before handling real users or documents. This review does not establish security sufficiency.

## ADR 01 — One backend

Choose managed Supabase Auth, Storage, Edge Functions and PostgreSQL 17 with PostGIS. One TypeScript Edge Function exposes the REST API and calls database functions for atomic business operations. Use migrations as the schema record.

Alternatives were a custom Node server and a self-hosted deployment. Both add operating work before the team has a measured need. Firebase would require a different data model for the reservation invariants. Keep the database as the source of truth and split services only for measured capacity or ownership needs.

## ADR 02 — Clients

Choose Flutter/Dart for one Android application and React/TypeScript/Vite for the web admin. Flutter uses views, view models, repositories and small external services. Use ChangeNotifier and constructor injection. React uses page components and a small API client.

React Native is a reasonable alternative if team experience changes substantially. A second mobile admin app adds distribution and screen maintenance. Avoid extra state frameworks and code generation at this stage.

## ADR 03 — Inventory and time

One listing is one bay. Use a shared schedule table and a PostgreSQL exclusion constraint on listing and half-open time range. Lock the listing row for all mutations and revalidate within the transaction. This covers block-versus-booking races and approval changes. Search results are advisory.

One property with multiple bays can initially have multiple listings. A shared-capacity model can be introduced later if operators need it. Overnight hours and extensions are deferred.

## ADR 04 — Maps and notifications

Choose Google Maps SDK for Android and Places for destination lookup, with PostGIS for parking search. Use straight-line distance. The map/list shows approximate positions. For a repeatable demo provide a labelled, local list of sample destinations. Avoid treating Google-derived place data as owned inventory and review provider terms before caching it.

MapLibre with an appropriate tile and geocoding provider is an alternative if cost or coverage changes. Its operating costs depend on the chosen providers. In-app status views are sufficient for V1. FCM and SMS are deferred.

## ADR 05 — Payments and verification

No payment gateway in V1. Display DEMO and NOT_REQUIRED. A paid pilot needs a decision about merchant of record, who collects funds, host settlement, cancellations and support. Select a payment provider only after those decisions.

Review owner declarations and listing details manually. Optional demo attachments are synthetic. Real property rights, local parking permissions, liability and insurance require an operator and legal review. Do not describe approval as identity or title verification.

## ADR 06 — Hosting and cost

Use local Supabase for development, a hosted Supabase project for the shared demo and Cloudflare Pages for the static admin build. Free tiers are useful for evaluation. Supabase Free can pause after inactivity and lacks automatic backups according to its pricing page. Choose a paid plan and a recovery process before a live pilot.

Provider prices change. Supabase lists Free at $0 and Pro at $25/month before extras. Cloudflare Pages has a free plan with build limits. Google Maps charges by SKU and usage, and India pricing depends on eligibility. For illustration, at the global autocomplete per-request rate of $2.83 per 1,000 after 10,000 free events, 20,000 billable-category requests would cost about $28.30 for that SKU alone. Session pricing and other SKUs can change the result. Estimate map loads, autocomplete and details separately using the actual billing account and currency. No fixed rupee operating budget is established.

Sources checked on 2026-12-29

- [Supabase pricing](https://supabase.com/pricing)
- [Supabase project pausing](https://supabase.com/docs/guides/platform/free-project-pausing)
- [Cloudflare Pages limits](https://developers.cloudflare.com/pages/platform/limits/)
- [Google Maps pricing](https://developers.google.com/maps/billing-and-pricing/pricing)
- [Google Maps India pricing](https://developers.google.com/maps/billing-and-pricing/india)
- [Places usage and billing](https://developers.google.com/maps/documentation/places/web-service/usage-and-billing/)

## ADR 07 — Compatibility baseline

Use Flutter 3.50.4 stable with its bundled Dart 3.14.4, Android API 24 minimum, and the SDK-generated Android build tooling. Candidate integration versions are `supabase_flutter 2.18.6`, `flutter_secure_storage 11.2.0`, `google_maps_flutter 2.20.1`, `image_picker 1.2.4` and `qr_flutter 4.1.0`. Their published minimum SDKs fit the selected Flutter/Dart pair. Add each package when its feature is implemented. Auth sessions and PKCE verifiers use platform secure storage rather than shared preferences.

Use Node 24.24.0 LTS for the admin. The checked candidate set is React and React DOM 19.3.1, Vite 8.4.6, `@vitejs/plugin-react 6.4.0`, TypeScript 5.9.3, Vitest 5.1.2, jsdom 31.3.0, and `@supabase/supabase-js 2.121.0`. Vite and Vitest accept Node 24.24.0. A temporary npm lockfile resolution with Node 24.24.0 and strict engine checks succeeded. M04 resolved and locked the Dart dependency graph with Flutter 3.50.4/Dart 3.14.4; Flutter analysis, widget tests and the Android debug APK build passed. The local account-flow smoke test still requires a running local Auth/API stack and device.

Use PostgreSQL 17, the Supabase CLI and local container runtime. Record the exact CLI version used when bootstrapping. Commit application lockfiles once generated. Recheck compatibility when upgrading.

## ADR 08 — UI component system, icons, typography and motion

To deliver a polished, modern UI instead of unstyled default scaffolds, standardize on one cohesive design-token and component stack across both clients:

- **Android (Flutter):** Explicit `SthavyaTheme` tokens over `material_ui` (never `ColorScheme.fromSeed` alone, which desaturates `#175CD3`). Recommended UI packages to adopt (after verifying compatibility with Flutter 3.50.4 / Dart 3.14.4 when added): `lucide_icons_flutter` (uniform stroke icons), `flutter_animate` (declarative micro-interactions honoring `MediaQuery.disableAnimations`), `flutter_svg` (crisp brand marks and empty-state vectors), `skeletonizer` (layout-matched shimmer loading), and `google_fonts` (or bundled `Plus Jakarta Sans` / `Inter` `.ttf` assets for offline demos). Optionally adopt **one** modern widget kit (`forui` or `shadcn_ui`) for cohesive inputs, search bars, sheets, steppers and cards—do not mix multiple competing kits. Use `lottie` or `rive` sparingly only for lightweight success/empty-state graphics. Keep `ChangeNotifier` and constructor injection (ADR 02); do not add heavy state frameworks or code generation.
- **Admin web (React + TypeScript + Vite):** Use Tailwind CSS v4 (`@theme` tokens matching mobile), `shadcn/ui` (Radix UI accessible components owned in `src/components/ui/`), `lucide-react` (matching mobile icons), `motion` (formerly Framer Motion, honoring `prefers-reduced-motion`), TanStack Table for queues/tables, React Hook Form + Zod for forms, and Recharts for overview visualizations.

This ADR replaces plain-default styling assumptions while preserving accessibility, text scaling, reduced-motion support and honest `DEMO` labelling.

Sources checked on 2026-12-29

- [Flutter release archive](https://docs.flutter.dev/install/archive)
- [Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms)
- [Flutter release metadata](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json)
- [Supabase Flutter 2.18.6](https://pub.dev/packages/supabase_flutter/versions/2.18.6)
- [Flutter Secure Storage 11.2.0](https://pub.dev/packages/flutter_secure_storage/versions/11.2.0)
- [Google Maps Flutter versions](https://pub.dev/packages/google_maps_flutter/versions)
- [Image Picker 1.2.4](https://pub.dev/packages/image_picker/versions/1.2.4)
- [QR Flutter 4.1.0](https://pub.dev/packages/qr_flutter/versions/4.1.0)
- [Vite requirements](https://vite.dev/guide/)
- [Node release status](https://nodejs.org/en/about/previous-releases)
- [Supabase PostgreSQL 17 default](https://supabase.com/changelog/46080-self-hosted-supabase-upgrading-from-pg-15-to-17-breaking-change)
- [PostgreSQL range constraints](https://www.postgresql.org/docs/current/rangetypes.html)
- [Supabase local development](https://supabase.com/docs/guides/local-development)

## Unresolved decisions

| Decision | Owner and timing |
| --- | --- |
| Confirm the demo date, available specialists and whether the five-day target still applies. | CTO, before scheduling |
| Confirm real pilot city, site partners, authority evidence, dispute handling and who responds to incidents. Raipur is the demo assumption. | Business and operations, before a real pilot |
| Determine local parking permissions, agreements, insurance and applicable Indian privacy obligations. | Qualified local counsel and operations, before real data |
| Decide commercial collection, settlement, fees, refunds and tax treatment. | Business and finance, before paid booking |
| Confirm Google Maps billing eligibility, expected request volumes, budget and account ownership. | Product owner, before hosted maps |
| Choose production Android application ID, distribution path, retention periods and recovery objectives. | CTO and operations, before release |
| Commission independent security review and resolve its findings. | CTO and qualified reviewer, before a real pilot |

India's DPDP framework has staged commencement. The [2025 commencement notification](https://www.meity.gov.in/static/uploads/2025/11/c56ceae6c383460ca69577428d36828b.pdf) and [2025 Rules](https://www.meity.gov.in/static/uploads/2025/11/53450e6e5dc0bfa85ebd78686cadad39.pdf) are starting points for counsel. Confirm applicable dates and obligations at launch. This document is not legal advice.
