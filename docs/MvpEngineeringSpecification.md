# **STHAVYA — MVP Product & Engineering Specification v1.0**

Five-day presentation build · Android-first · Version 1.0 · Demo-ready, not production-certified

## **Engineering decision**

Given the five-day deadline, STHAVYA should be built as a **working Android marketplace prototype with a real backend and database**, but with carefully limited scope.

The demo must prove one complete transaction journey:

**Owner lists a parking space → administrator approves it → driver searches near a destination → driver selects a suitable space → driver books it → owner sees the booking.**

This is the product's central hypothesis. The MVP does not need to prove city-wide parking availability, automated gate access, or online payment settlement.



Recommended approach

**Flutter + Supabase + PostgreSQL/PostGIS + Google Maps**



Use one Android application with role-based screens, plus a small web-based admin panel. Do not build three separate mobile applications.

## **1. MVP scope — exact Version 1.0 boundary**

### **1.1 Product definition**

STHAVYA V1 is an Android application that allows:

- A driver to find and book an approved private parking space near a destination.
- An owner to list and manage an authorised parking space.
- An administrator to review listings and control platform activity.

The initial demonstration will use **one pilot city and a limited set of clearly labelled sample listings**. The app must not imply that sample properties are real partner properties.

### **1.2 Feature decisions**

| Feature                     | V1 decision  | Implementation                                       |
| --------------------------- | ------------ | ---------------------------------------------------- |
| Driver registration         | Build        | Email/password authentication                        |
| Owner registration          | Build        | Same account system, owner mode enabled              |
| Admin login                 | Build        | Pre-created administrator account                    |
| Destination search          | Build        | Search place/address and coordinates                 |
| Nearby parking              | Build        | Radius-based geospatial query                        |
| Map and list                | Build        | Map markers and listing cards                        |
| Vehicle compatibility       | Build        | Two-wheeler, hatchback, sedan, SUV                   |
| Price and distance filters  | Build        | Client controls + server filtering                   |
| Availability                | Build        | Booking calendar and blocked slots                   |
| Parking listing             | Build        | Photos, location, dimensions, price, rules           |
| Owner listing approval      | Build        | Admin approve/reject                                 |
| Booking                     | Build        | Instant booking for approved spaces                  |
| Booking cancellation        | Build        | Cancellation before start time                       |
| Booking history             | Build        | Driver and owner views                               |
| QR / OTP                    | Build        | Booking reference and demo check-in                  |
| Online payment              | Do not build | Clearly labelled demo booking; no money collected    |
| Overtime billing            | Defer        | Fixed time-window booking only                       |
| Booking extension           | Defer        | Avoid complicated overlapping booking changes        |
| Ratings and reviews         | Defer        | No unverified trust signals                          |
| CCTV verification           | Defer        | Do not claim security features without evidence      |
| Real-time occupancy sensors | Defer        | Availability is schedule-based, not sensor-confirmed |
| Notifications               | Build basic  | In-app booking status; optional push notification    |
| Admin dashboard             | Build        | Web dashboard for listing and booking management     |

### **1.3 The important booking simplification**

For V1:

- A listing represents **one independently bookable parking bay**.
- A booking reserves that bay for a fixed start and end time.
- A second booking for an overlapping time must be rejected.
- Owners can block time slots.
- Only approved and active listings can be booked.
- Bookings are instantly confirmed; no separate host acceptance workflow.
- No payment is collected in the demo.

If a property has three independent bays, the owner creates three listings. This is deliberately simpler and safer than implementing shared capacity allocation in five days.

### **1.4 What the MVP must demonstrate**

## **The complete STHAVYA demo**

1. Owner creates an account and submits a parking listing.
2. Admin reviews the listing and approves it.
3. Driver searches for parking near a destination.
4. Driver compares available spaces, price, distance and vehicle compatibility.
5. Driver selects a time window and confirms a demo booking.
6. Booking appears in the driver's and owner's booking screens.
7. A second overlapping booking attempt is rejected.
8. Owner verifies the booking using its demo booking code.

This is the minimum complete product story for the presentation.

## **2. User roles and permissions**

### **2.1 Driver**

**Permissions**

- Create and manage their account.
- Search approved parking listings.
- View public listing details and approximate map position.
- Select vehicle and time.
- Book an available parking bay.
- View and cancel eligible bookings.
- View booking code and booking history.

**Cannot:**

- See private owner documents.
- View another driver's personal information.
- Change listing prices or availability.
- Approve their own listing.
- Access the admin dashboard.

### **2.2 Parking-space owner**

**Permissions**

- Use driver features.
- Submit a new parking listing.
- Upload parking photographs.
- Set parking location, dimensions, vehicle compatibility, price and operating hours.
- View listing approval status.
- Edit listing information.
- Pause an approved listing.
- Block unavailable dates and time periods.
- View bookings for their own listings.
- Verify booking arrival using the booking code.

**Cannot:**

- Approve their own listing.
- Access another owner's private bookings or documents.
- Change a confirmed booking's payment or status arbitrarily.
- See the driver's private contact details before a confirmed booking unless explicitly required by the workflow.

### **2.3 Administrator**

**Permissions**

- View all users and listings.
- Review owner-submitted documents.
- Approve or reject listings with a reason.
- Suspend or deactivate a listing.
- View bookings and their statuses.
- View reports and basic platform activity.
- Resolve basic listing-related support reports.

**Admin must not** directly edit a user's password, access authentication credentials, or view sensitive documents unnecessarily.

## **3. Android application — screens and navigation**

Use a single Flutter app with role-aware navigation.

### **3.1 Navigation structure**

```

STHAVYA Android App
|
|-- Authentication
|   |-- Splash
|   |-- Welcome / Choose account mode
|   |-- Login
|   |-- Register
|   |-- Forgot password
|
|-- Driver
|   |-- Home / Destination Search
|   |-- Search Results
|   |   |-- Map View
|   |   |-- List View
|   |-- Filters
|   |-- Parking Details
|   |-- Booking Confirmation
|   |-- Booking Success / QR
|   |-- My Bookings
|   |-- Booking Details
|   |-- Profile
|
|-- Owner
|   |-- Owner Dashboard
|   |-- My Listings
|   |-- Add Parking Space
|   |-- Upload Photos
|   |-- Set Location
|   |-- Set Pricing and Hours
|   |-- Listing Preview
|   |-- Verification Status
|   |-- Manage Availability
|   |-- Owner Bookings
|   |-- Booking Check-in
|   |-- Owner Profile
|
|-- Shared
    |-- Notifications
    |-- Help / Report an Issue
    |-- Settings

```

### **3.2 Driver screens**

| Screen               | Required functionality                             |
| -------------------- | -------------------------------------------------- |
| Splash               | App logo and session check                         |
| Welcome              | Driver / List your parking                         |
| Login / Register     | Account creation and login                         |
| Home                 | Destination search, date, time and vehicle         |
| Search results       | Map/list toggle and result cards                   |
| Filters              | Price, distance, vehicle type                      |
| Listing details      | Photos, dimensions, rules, hours, price, distance  |
| Booking confirmation | Booking period, total amount and cancellation rule |
| Booking success      | Booking ID, QR/code and booking details            |
| My bookings          | Upcoming, completed, cancelled                     |
| Booking details      | Status, time, location access and code             |
| Profile              | User details and saved vehicle                     |

### **3.3 Owner screens**

| Screen              | Required functionality                      |
| ------------------- | ------------------------------------------- |
| Owner dashboard     | Listing status and upcoming bookings        |
| My listings         | Draft, pending, approved, rejected          |
| Add space           | Listing title, address, description         |
| Photos              | Upload up to five photos                    |
| Location            | Select property pin                         |
| Space details       | Length, width, vehicle type                 |
| Pricing             | Hourly rate and minimum duration            |
| Operating hours     | Days and opening/closing time               |
| Availability        | Block unavailable periods                   |
| Preview             | Review listing before submission            |
| Verification status | Pending, approved or rejected with reason   |
| Bookings            | Upcoming and previous reservations          |
| Check-in            | Enter/scan booking code and confirm arrival |

### **3.4 UI implementation rule**

Do not create separate screens for every tiny action. Use reusable components:

- `ParkingCard`
- `PriceLabel`
- `VehicleTypeSelector`
- `DateTimePicker`
- `AvailabilityBadge`
- `BookingStatusChip`
- `ListingPhotoCarousel`
- `MapListingMarker`

This reduces implementation time and keeps the demo consistent.

## **4. Parking discovery**

### **4.1 Search behaviour**

The driver enters a destination such as a hospital, market, college, office or address.

The app converts the destination into latitude and longitude and searches approved parking listings within a default **3 km radius**.

Search results should be based on the destination, not just the driver's current GPS position.

### **4.2 Search input**

Required fields:

- Destination text.
- Start date.
- Start time.
- End time.
- Vehicle type.

For the demo, use a simple date/time selection. Avoid complicated recurring booking patterns.

### **4.3 Search result card**

Each parking card displays:

- Main parking photo.
- Listing name.
- Approximate distance from destination.
- Price per hour.
- Vehicle compatibility.
- Dimensions.
- Availability for selected time.
- Approval/verified status.
- Button to view details.

Do not show a fake rating or security badge.

### **4.4 Filters**

| Filter       | V1 implementation             |
| ------------ | ----------------------------- |
| Vehicle type | Required compatibility        |
| Price        | Minimum and maximum           |
| Distance     | Within 1 km / 3 km / 5 km     |
| Availability | Available for selected period |
| Parking type | Open / covered                |
| Sort         | Nearest / lowest price        |

### **4.5 Distance calculation**

Use PostGIS `ST_DWithin` and `ST_Distance` for the search query.

For the presentation, show distance from the destination pin to the parking location. This is straight-line distance, not walking-route distance. Label it accurately.

### **4.6 Map and list**

- Map displays parking markers.
- Tapping a marker opens a small listing card.
- List view shows the same results.
- Tapping a card opens parking details.
- Show approximate location before booking.
- Reveal exact access information after a booking is confirmed.

## **5. Parking owner workflow**

### **5.1 Registration**

Owner creates an account using email/password and provides:

- Full name.
- Mobile number.
- Email.
- Account type: owner.

For the five-day prototype, the mobile number is a contact field, not proof of identity. Do not label it verified unless an OTP provider has actually verified it.

### **5.2 Listing submission**

Required fields:

| Field                | Example                            |
| -------------------- | ---------------------------------- |
| Listing title        | Private Parking near City Hospital |
| Address              | Complete address stored privately  |
| Latitude / longitude | Map pin                            |
| Parking type         | Open / covered                     |
| Length               | 5 metres                           |
| Width                | 2.5 metres                         |
| Vehicle types        | Sedan, hatchback                   |
| Hourly price         | ₹30                                |
| Minimum booking      | 1 hour                             |
| Operating days       | Monday–Saturday                    |
| Opening time         | 09:00                              |
| Closing time         | 20:00                              |
| Photos               | Up to 5                            |
| Access instructions  | Gate/entry instructions            |
| Description          | Additional information             |

### **5.3 Listing status**

```

DRAFT
  |
  v
PENDING_REVIEW
  |
  +---- Admin approves ----> APPROVED
  |                            |
  |                            v
  |                        ACTIVE
  |
  +---- Admin rejects -----> REJECTED
                               |
                               v
                          Owner edits
                               |
                               v
                         PENDING_REVIEW

```

An approved listing can be paused by the owner. A rejected listing cannot appear in driver search.

### **5.4 Availability management**

For V1:

- Owner sets weekly operating hours.
- Owner can block a specific date/time.
- Existing confirmed bookings are automatically unavailable.
- The app only displays slots that satisfy operating hours and have no booking conflict.

Do not implement an advanced calendar interface in the first demo. A simple list of blocked periods and an add-block-time form are sufficient.

### **5.5 Owner booking view**

Show:

- Booking ID.
- Listing name.
- Start/end time.
- Vehicle category.
- Booking status.
- Demo check-in code.
- Arrival confirmation action.

Avoid showing unnecessary personal data.

## **6. Booking system**

### **6.1 Booking lifecycle**

```mermaid
stateDiagram-v2
    [*] --> CONFIRMED: Available slot booked
    CONFIRMED --> CHECKED_IN: Owner verifies code
    CONFIRMED --> CANCELLED: Eligible cancellation
    CONFIRMED --> NO_SHOW: Owner marks no-show
    CHECKED_IN --> COMPLETED: Owner confirms checkout
```

For the five-day demo, `NO_SHOW` can be displayed in the admin interface but does not need a sophisticated automated workflow.

### **6.2 Booking rules**

1. Driver must be authenticated.
2. Listing must be approved and active.
3. Requested time must be within operating hours.
4. Start time must be in the future.
5. End time must be later than start time.
6. Booking duration must satisfy the listing's minimum duration.
7. The vehicle must be compatible.
8. No existing booking or blocked slot may overlap.
9. Server calculates the price.
10. Successful reservation returns a booking ID and booking code.

### **6.3 Pricing**

For V1, use hourly pricing with minimum one hour.

\\[ \text{Billable hours} = \left\lceil \frac{\text{Duration in minutes}}{60} \right\rceil \\]

\\[ \text{Booking amount} = \text{Billable hours} \times \text{Hourly rate} \\]

Example:

- Rate: ₹30/hour.
- Duration: 90 minutes.
- Billable hours: 2.
- Booking amount: ₹60.

Show the calculation before booking.

No dynamic pricing, discounts, overtime or extension in V1.

### **6.4 Cancellation**

For the prototype, adopt a simple policy:

- Driver can cancel before the booking start time.
- Cancelled bookings immediately release the reserved time.
- A booking that has started cannot be cancelled by the driver in the demo.
- Admin can cancel a booking for an operational issue.
- Cancellation reason is recorded.

This is a demo policy, not a final commercial refund policy.

### **6.5 Payment strategy**

Decision: no payment gateway in V1

Implement a **demo booking confirmation without collecting money**.

The booking confirmation screen should say:

> Demo booking — no payment has been collected.

Why this is the right five-day decision:

- The project has not established a production host-settlement model.
- Payment collection introduces gateway onboarding, webhook verification, refunds, reconciliation and marketplace settlement.
- A successful demo booking does not require actual money movement.
- Judges can still see the complete reservation workflow.

Database payment status should be `NOT_REQUIRED` for the demo. Never show a fabricated UPI transaction ID or claim a successful real payment.

For a production release, first decide whether STHAVYA is collecting a service fee, collecting the complete parking amount, or facilitating a host's direct payment. Then implement an authorised payment provider, verified server-side webhooks, idempotency and a documented settlement process.

### **6.6 QR / OTP**

For the demo:

- Generate a random booking token on the server.
- Show a QR code containing an opaque booking reference.
- Allow the owner to enter the booking code manually.
- Confirm that the booking belongs to their listing.
- Reject cancelled, completed and already checked-in bookings.

A QR code is only a booking verification mechanism. It does not open a gate or prove that a parking space is physically vacant.

## **7. Verification and administrator approval**

### **7.1 Verification workflow**

Owner submits:

- Name and contact information.
- Property address.
- Map location.
- Parking photographs.
- Declaration of ownership or authority to offer the space.
- Optional supporting ownership/authorisation document.

Admin reviews the submission.

**Approve only when:**

- Required information is complete.
- Location and photographs are sufficiently clear.
- Owner has declared authority to offer the space.
- The listing does not appear to be public road, footpath or municipal land.
- The listing is not obviously misleading.

For the presentation prototype, admin approval is a workflow demonstration. It does not establish a legally conclusive property-title verification.

### **7.2 Admin rejection reasons**

Provide selectable reasons:

- Incomplete information.
- Unclear photographs.
- Location could not be verified.
- Dimensions or vehicle compatibility unclear.
- Insufficient evidence of authority.
- Potential public-road / footpath listing.
- Other.

Admin can add a short explanation.

### **7.3 Verification badge**

Use three distinct labels:

| Label               | Meaning                                                                 |
| ------------------- | ----------------------------------------------------------------------- |
| Submitted           | Owner has submitted the listing                                         |
| Approved by STHAVYA | Admin has reviewed and approved the listing                             |
| Identity verified   | Only show if an actual identity verification process has been completed |

Do not combine these into a generic "100% safe" badge.

## **8. Final technology stack**

### **8.1 Alternatives considered**

| Layer          | Alternative A         | Alternative B           | Final decision                |
| -------------- | --------------------- | ----------------------- | ----------------------------- |
| Android        | Flutter               | React Native            | **Flutter**                   |
| Backend        | Supabase              | Node.js + Express       | **Supabase**                  |
| Database       | PostgreSQL            | MongoDB                 | **PostgreSQL**                |
| Geospatial     | PostGIS               | External search service | **PostGIS**                   |
| Authentication | Supabase Auth         | Firebase Auth           | **Supabase Auth**             |
| Maps           | Google Maps           | MapLibre / OSM          | **Google Maps**               |
| Image storage  | Supabase Storage      | Firebase Storage        | **Supabase Storage**          |
| Notifications  | FCM                   | SMS-first               | **FCM optional**              |
| Hosting        | Supabase managed      | Self-hosted AWS stack   | **Supabase managed**          |
| Admin          | Flutter admin screens | React web               | **Small React web dashboard** |

### **8.2 Why these choices**

**Flutter**

- One Android codebase.
- Fast UI development.
- Good map and form support.
- Suitable for a small team building a polished demo.

**Supabase**

- Provides PostgreSQL, authentication and file storage.
- Avoids spending the five days building authentication and backend infrastructure from scratch.
- Supports Row Level Security.
- Supports PostGIS for destination-based discovery.
- Edge Functions can handle booking operations.

**PostgreSQL + PostGIS**

- Parking listings are location-based.
- Booking conflict checks are relational and transactional.
- PostgreSQL constraints can prevent overlapping bookings.
- Better fit than MongoDB for time-slot reservation integrity.

**Google Maps**

- Familiar Indian address and place discovery experience.
- Useful for destination autocomplete, map display and navigation.
- API billing and key restrictions must be configured before production.

**React admin dashboard**

- Admin workflows are easier to build as a compact web interface.
- Admin does not need a separate Android app.

### **8.3 Final stack summary**

**Flutter / Dart**

Android

**Supabase**

Backend

Auth · PostgreSQL · PostGIS · Storage · Edge Functions · RLS

**Google Maps Platform**

Location

**React + Vite**

Admin

**Firebase Cloud Messaging**

Optional

### **8.4 Project structure**

```
sthavya/
├── mobile/
│   ├── lib/
│   │   ├── app/
│   │   ├── core/
│   │   │   ├── config/
│   │   │   ├── theme/
│   │   │   ├── routing/
│   │   │   └── utils/
│   │   ├── features/
│   │   │   ├── auth/
│   │   │   ├── discovery/
│   │   │   ├── listings/
│   │   │   ├── bookings/
│   │   │   ├── owner/
│   │   │   └── profile/
│   │   └── main.dart
│   └── pubspec.yaml
├── admin/
│   └── src/
│       ├── pages/
│       ├── components/
│       └── services/
├── supabase/
│   ├── migrations/
│   ├── functions/
│   │   ├── create-booking/
│   │   ├── cancel-booking/
│   │   ├── check-in/
│   │   └── admin-review-listing/
│   └── seed.sql
└── README.md
```

## **9. System architecture**

### **9.1 Architecture diagram**

```mermaid
flowchart LR
    driver[Driver on Android] --> mobile[Flutter Android Application]
    owner[Owner on Android] --> mobile
    admin[Administrator on Web] --> dashboard[React Admin Dashboard]

    mobile --> auth[Supabase Auth]
    mobile --> api[Supabase API / Edge Functions]
    dashboard --> auth
    dashboard --> api
    mobile --> maps[Google Maps Platform]
    api --> booking[Booking Transaction Logic]
    api --> geo[Geospatial Search]
    api --> availability[Availability & Conflict Checks]
    booking --> db[(PostgreSQL + PostGIS)]
    geo --> db
    availability --> db
    api --> storage[Supabase Storage]
    api -. optional notifications .-> fcm[Firebase Cloud Messaging]
```

### **9.2 Architecture rules**

- Flutter must never contain a Supabase service-role key.
- All users authenticate through Supabase Auth.
- Normal listing reads use authenticated database policies.
- Booking creation must run through a server-side transactional function.
- Admin operations must verify admin privileges server-side.
- Images must be uploaded to controlled storage buckets.
- Exact access details must not be exposed in public listing search.
- Database constraints, not just frontend checks, enforce booking conflicts.

### **9.3 What runs where**

| Component        | Responsibility                          |
| ---------------- | --------------------------------------- |
| Flutter          | Screens, user interactions, map UI      |
| Supabase Auth    | Account authentication                  |
| PostgreSQL       | Users, listings, bookings, availability |
| PostGIS          | Distance and nearby search              |
| Edge Functions   | Booking, cancellation, admin operations |
| Supabase Storage | Listing photographs and documents       |
| React Admin      | Admin review and operational controls   |
| Google Maps      | Destination search and map              |
| FCM              | Optional push messages                  |

## **10. Database design — PostgreSQL**

Use UUID primary keys and `timestamptz` for all booking times. Store money as integer paise, not floating-point values.

### **10.1&#x20;**`profiles`

| Column     | Type        | Purpose                       |
| ---------- | ----------- | ----------------------------- |
| id         | UUID PK     | Matches Supabase Auth user ID |
| full_name  | TEXT        | User name                     |
| email      | TEXT        | Email                         |
| phone      | TEXT        | Contact number                |
| role       | TEXT        | DRIVER / OWNER / ADMIN        |
| created_at | TIMESTAMPTZ | Created time                  |

For V1, one account has one primary role. Admin accounts are provisioned manually. If dual driver/owner usage becomes important, replace the single role with a separate `user_roles` table in the next version.

### **10.2&#x20;**`parking_listings`

| Column              | Type                  | Purpose                               |
| ------------------- | --------------------- | ------------------------------------- |
| id                  | UUID PK               | Listing ID                            |
| owner_id            | UUID FK               | Owner profile                         |
| title               | TEXT                  | Listing title                         |
| description         | TEXT                  | Details                               |
| address_private     | TEXT                  | Full private address                  |
| locality            | TEXT                  | Public locality label                 |
| location            | GEOGRAPHY(POINT,4326) | Coordinates                           |
| parking_type        | TEXT                  | OPEN / COVERED                        |
| length_m            | NUMERIC(5,2)          | Length                                |
| width_m             | NUMERIC(5,2)          | Width                                 |
| vehicle_types       | TEXT[]                | Accepted types                        |
| hourly_rate_paise   | INTEGER               | Price per hour                        |
| minimum_minutes     | INTEGER               | Minimum booking                       |
| opening_time        | TIME                  | Daily opening                         |
| closing_time        | TIME                  | Daily closing                         |
| operating_days      | SMALLINT[]            | 1–7                                   |
| access_instructions | TEXT                  | Private entry info                    |
| status              | TEXT                  | DRAFT / PENDING / APPROVED / REJECTED |
| is_active           | BOOLEAN               | Owner pause control                   |
| admin_note          | TEXT                  | Review reason                         |
| created_at          | TIMESTAMPTZ           | Created time                          |
| updated_at          | TIMESTAMPTZ           | Updated time                          |

### **10.3&#x20;**`listing_photos`

| Column        | Type        | Purpose             |
| ------------- | ----------- | ------------------- |
| id            | UUID PK     | Photo ID            |
| listing_id    | UUID FK     | Listing             |
| storage_path  | TEXT        | Storage object path |
| display_order | INTEGER     | Photo ordering      |
| created_at    | TIMESTAMPTZ | Upload time         |

### **10.4&#x20;**`owner_documents`

| Column        | Type        | Purpose                       |
| ------------- | ----------- | ----------------------------- |
| id            | UUID PK     | Document ID                   |
| listing_id    | UUID FK     | Listing                       |
| owner_id      | UUID FK     | Owner                         |
| storage_path  | TEXT        | Private file path             |
| document_type | TEXT        | AUTHORITY / OWNERSHIP / OTHER |
| review_status | TEXT        | PENDING / ACCEPTED / REJECTED |
| created_at    | TIMESTAMPTZ | Upload time                   |

Store documents in a private bucket. Do not expose their URLs publicly.

### **10.5&#x20;**`bookings`

| Column              | Type             | Purpose                    |
| ------------------- | ---------------- | -------------------------- |
| id                  | UUID PK          | Booking ID                 |
| listing_id          | UUID FK          | Reserved listing           |
| driver_id           | UUID FK          | Driver                     |
| vehicle_type        | TEXT             | Selected vehicle           |
| vehicle_number      | TEXT NULL        | Optional demo registration |
| start_at            | TIMESTAMPTZ      | Start time                 |
| end_at              | TIMESTAMPTZ      | End time                   |
| amount_paise        | INTEGER          | Calculated amount          |
| payment_status      | TEXT             | NOT_REQUIRED in demo       |
| status              | TEXT             | Booking lifecycle          |
| booking_code_hash   | TEXT             | Hashed verification code   |
| checked_in_at       | TIMESTAMPTZ NULL | Check-in                   |
| completed_at        | TIMESTAMPTZ NULL | Checkout                   |
| cancelled_at        | TIMESTAMPTZ NULL | Cancellation               |
| cancellation_reason | TEXT NULL        | Reason                     |
| created_at          | TIMESTAMPTZ      | Creation time              |

### **10.6&#x20;**`blocked_slots`

| Column     | Type        | Purpose         |
| ---------- | ----------- | --------------- |
| id         | UUID PK     | Block ID        |
| listing_id | UUID FK     | Listing         |
| owner_id   | UUID FK     | Owner           |
| start_at   | TIMESTAMPTZ | Block start     |
| end_at     | TIMESTAMPTZ | Block end       |
| reason     | TEXT        | Optional reason |
| created_at | TIMESTAMPTZ | Creation time   |

### **10.7&#x20;**`listing_reviews`

Not required for V1. Add only after real bookings and a controlled review process exist.

### **10.8&#x20;**`admin_audit_logs`

| Column      | Type        | Purpose                  |
| ----------- | ----------- | ------------------------ |
| id          | UUID PK     | Log ID                   |
| admin_id    | UUID FK     | Administrator            |
| action      | TEXT        | Action                   |
| entity_type | TEXT        | Listing / booking / user |
| entity_id   | UUID        | Target ID                |
| details     | JSONB       | Action details           |
| created_at  | TIMESTAMPTZ | Timestamp                |

### **10.9 Database constraints**

Essential constraints:

- Listing rate must be greater than zero.
- Length and width must be positive.
- Start time must be before end time.
- Minimum duration must be positive.
- Booking amount cannot be negative.
- Booking driver must not be the listing owner.
- Only approved active listings can be booked.
- A booking cannot overlap another active booking on the same listing.
- A blocked slot cannot overlap a new booking.

**Most important: prevent double booking in PostgreSQL.**

Use an exclusion constraint based on a time range and listing ID:

```
CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE bookings
ADD CONSTRAINT no_overlapping_active_bookings
EXCLUDE USING gist (
  listing_id WITH =,
  tstzrange(start_at, end_at, '[)') WITH &&
)
WHERE (status IN ('CONFIRMED', 'CHECKED_IN'));
```

This assumes each listing represents one independent parking bay.

Use a corresponding overlap check against `blocked_slots` inside the booking transaction. Do not rely on a frontend availability check because two users can submit bookings simultaneously.

### **10.10 Geospatial index**

```
CREATE INDEX parking_location_idx
ON parking_listings
USING GIST (location);
```

This enables efficient nearby-location filtering.

## **11. REST API specification**

Use Supabase Edge Functions for operations that need business logic or elevated permissions. Use Supabase's authenticated data APIs for ordinary reads and owner-controlled updates under RLS.

Base URL:

```
https://<project-ref>.supabase.co/functions/v1
```

All protected requests use:

```
Authorization: Bearer <SUPABASE_ACCESS_TOKEN>
Content-Type: application/json
```

### **11.1 Authentication**

Supabase Auth handles registration and login directly.

| Operation       | Endpoint                           |
| --------------- | ---------------------------------- |
| Register        | Supabase Auth `signUp`             |
| Login           | Supabase Auth `signInWithPassword` |
| Refresh session | Supabase Auth `refreshSession`     |
| Logout          | Supabase Auth `signOut`            |
| Current user    | Supabase Auth `getUser`            |

After registration, create the corresponding `profiles` row through a secure database trigger or controlled server operation.

### **11.2 Listings**

**Create listing**

`POST /create-listing`

Request:

```
{
  "title": "Private Parking Near City Hospital",
  "description": "Private covered parking",
  "address": "Demo address, Raipur",
  "locality": "Raipur",
  "latitude": 21.2514,
  "longitude": 81.6296,
  "parking_type": "COVERED",
  "length_m": 5.0,
  "width_m": 2.5,
  "vehicle_types": ["HATCHBACK", "SEDAN"],
  "hourly_rate_paise": 3000,
  "minimum_minutes": 60,
  "opening_time": "09:00",
  "closing_time": "20:00",
  "operating_days": [1, 2, 3, 4, 5, 6]
}
```

Response:

```
{
  "success": true,
  "listing": {
    "id": "uuid",
    "status": "PENDING"
  }
}
```

The server must take the owner ID from the authenticated user, not from the request body.

**Search listings**

`GET /search-listings`

Query:

```
?lat=21.2514
&lng=81.6296
&radius_m=3000
&start_at=2026-12-30T10:00:00+05:30
&end_at=2026-12-30T12:00:00+05:30
&vehicle_type=SEDAN
&max_price_paise=10000
```

Response:

```
{
  "success": true,
  "results": [
    {
      "id": "listing-uuid",
      "title": "Private Parking Near City Hospital",
      "locality": "Raipur",
      "distance_m": 450,
      "hourly_rate_paise": 3000,
      "vehicle_types": ["HATCHBACK", "SEDAN"],
      "parking_type": "COVERED",
      "length_m": 5.0,
      "width_m": 2.5,
      "available": true,
      "photos": []
    }
  ]
}
```

The search endpoint returns only approved, active listings. It must not return exact private address or access instructions.

### **11.3 Owner availability**

**Block a time slot**

`POST /block-slot`

Request:

```
{
  "listing_id": "listing-uuid",
  "start_at": "2026-12-30T12:00:00+05:30",
  "end_at": "2026-12-30T15:00:00+05:30",
  "reason": "Personal use"
}
```

Response:

```
{
  "success": true,
  "message": "Availability blocked"
}
```

Reject a block if it overlaps an existing confirmed or checked-in booking.

### **11.4 Booking**

**Create booking**

`POST /create-booking`

Request:

```
{
  "listing_id": "listing-uuid",
  "start_at": "2026-12-30T10:00:00+05:30",
  "end_at": "2026-12-30T12:00:00+05:30",
  "vehicle_type": "SEDAN",
  "vehicle_number": "CG04AB1234"
}
```

Response:

```
{
  "success": true,
  "booking": {
    "id": "booking-uuid",
    "status": "CONFIRMED",
    "amount_paise": 6000,
    "payment_status": "NOT_REQUIRED",
    "booking_code": "582194"
  }
}
```

Server must calculate the amount from the stored listing price and requested duration. The client must never be trusted to submit the final amount.

**Cancel booking**

`POST /cancel-booking`

Request:

```
{
  "booking_id": "booking-uuid",
  "reason": "Change of plans"
}
```

Response:

```
{
  "success": true,
  "booking_status": "CANCELLED"
}
```

**Check in**

`POST /check-in`

Request:

```
{
  "booking_id": "booking-uuid",
  "booking_code": "582194"
}
```

Response:

```
{
  "success": true,
  "booking_status": "CHECKED_IN",
  "checked_in_at": "2026-12-30T10:05:00+05:30"
}
```

Only the owner of the relevant listing or an authorised administrator can perform this operation.

**Complete booking**

`POST /complete-booking`

Request:

```
{
  "booking_id": "booking-uuid"
}
```

Response:

```
{
  "success": true,
  "booking_status": "COMPLETED"
}
```

### **11.5 Admin endpoints**

| Endpoint                         | Purpose                   |
| -------------------------------- | ------------------------- |
| `GET /admin/pending-listings`    | List pending submissions  |
| `POST /admin/review-listing`     | Approve or reject listing |
| `GET /admin/bookings`            | View booking records      |
| `GET /admin/users`               | Basic user management     |
| `POST /admin/deactivate-listing` | Suspend a listing         |

Example review request:

```
{
  "listing_id": "listing-uuid",
  "decision": "APPROVE",
  "reason": "Required information reviewed"
}
```

Example response:

```
{
  "success": true,
  "listing_status": "APPROVED"
}
```

### **11.6 API error conventions**

Return consistent errors:

```
{
  "success": false,
  "error": {
    "code": "SLOT_UNAVAILABLE",
    "message": "This parking space is no longer available for the selected time."
  }
}
```

Use appropriate HTTP status codes:

| Status | Meaning                         |
| ------ | ------------------------------- |
| 400    | Invalid input                   |
| 401    | Not authenticated               |
| 403    | Not authorised                  |
| 404    | Listing or booking not found    |
| 409    | Booking conflict                |
| 422    | Business-rule validation failed |
| 500    | Unexpected server error         |

**Important implementation note:** Edge Functions must call transactional PostgreSQL functions for booking creation and other operations where consistency matters. A sequence of independent client-side inserts is not an acceptable reservation implementation.

## **12. Security and data protection**

### **12.1 Authentication**

- Use Supabase Auth.
- Require authentication for booking, listing submission and owner operations.
- Store sessions using secure platform storage.
- Never store passwords in application tables.
- Do not treat an entered mobile number as verified.

### **12.2 Authorisation**

Enable Row Level Security on all user-owned tables.

Policies must enforce:

- Driver sees their own bookings.
- Owner sees their own listings and bookings.
- Owner can edit only their own listings.
- Owner cannot approve listings.
- Admin-only actions require an admin role check.
- No user can modify their own role to `ADMIN`.

For elevated operations, use a server-side function that verifies the authenticated user against a protected admin role source.

### **12.3 Location privacy**

- Store full property address privately.
- Display locality and approximate map position before booking.
- Reveal exact entrance/access details only after booking confirmation.
- Do not expose owner documents through public URLs.
- Do not collect continuous driver GPS tracking.

### **12.4 Photo and document security**

- Limit photo file type to JPEG/PNG/WebP.
- Limit image size.
- Restrict upload paths by user and listing.
- Keep ownership documents in a private storage bucket.
- Use short-lived signed URLs for authorised access.
- Avoid displaying identity documents in the normal listing interface.

### **12.5 Booking security**

- Generate booking tokens on the server.
- Store only a hash of the verification code.
- Make booking code verification listing-owner-specific.
- Reject repeated check-in attempts.
- Use database constraints for overlap prevention.
- Validate every status transition on the server.

### **12.6 Payment security**

No payment gateway is used in this demo. Therefore:

- Do not store card information.
- Do not request UPI PINs.
- Do not imitate a bank payment-success screen.
- Do not claim that payment has been collected.
- Do not store fabricated transaction references.

### **12.7 Indian privacy requirements**

Before production, assess applicable Digital Personal Data Protection Act and Rules obligations, provide a privacy notice, define retention periods, collect only necessary personal data and implement appropriate security safeguards.

For the presentation, include a simple privacy notice and do not use real identity documents or sensitive personal data in sample accounts.

## **13. Admin dashboard**

Build a minimal web dashboard

A dashboard is necessary because listing approval is central to STHAVYA's trust model. It is faster to build a small React dashboard than a complete separate admin Android application.

### **13.1 Required screens**

**1. Admin login**

- Supabase authentication.
- Admin role verification.
- No public admin registration.

**2. Dashboard overview**

Show:

- Total users.
- Total submitted listings.
- Pending listings.
- Approved listings.
- Total bookings.
- Cancelled bookings.

These are actual database counts, not hardcoded figures.

**3. Listing review**

Show:

- Listing name.
- Owner.
- Location.
- Photos.
- Dimensions.
- Price.
- Vehicle compatibility.
- Submitted documents, if provided.
- Approve / reject buttons.
- Rejection reason field.

**4. Booking management**

Show:

- Booking ID.
- Driver.
- Listing.
- Owner.
- Time window.
- Booking status.
- Payment status.

**5. Basic user management**

- Search users.
- View account type.
- View their listings or bookings.
- Disable a user or listing only through an authorised admin action.

### **13.2 What not to build in admin**

- Complex analytics.
- City-wide heatmaps.
- Automated fraud detection.
- Refund processing.
- Payment settlement.
- Advanced dispute management.
- Multi-admin permission hierarchies.

## **14. Five-day implementation roadmap**

This is the actual engineering schedule. It assumes the team works in parallel and has at least one person comfortable with Flutter, one with SQL/backend logic, and one with React or web UI.

**Day 1 — Foundation**

Critical

- Create Flutter project and navigation.
- Create Supabase project.
- Enable Auth, PostGIS and Storage.
- Create database tables and RLS policies.
- Create demo accounts.
- Build login/register and role-aware home screens.
- Add seed listings with clearly labelled demo data.

**End-of-day result:** Users can log in and see the correct app mode.

**Day 2 — Listing and owner workflow**

- Build owner dashboard.
- Build add-listing form.
- Add photo uploads.
- Add location selection.
- Add dimensions, pricing, vehicle type and operating hours.
- Submit listings as pending.
- Build basic admin review page.

**End-of-day result:** Owner submits a listing; admin can approve or reject it.

**Day 3 — Driver discovery**

- Build destination search.
- Integrate map.
- Build nearby-listing query.
- Build result cards.
- Add filters.
- Build listing details.
- Show availability and estimated booking cost.

**End-of-day result:** Driver can discover an approved parking listing near a selected destination.

**Day 4 — Booking**

- Implement database booking transaction.
- Implement conflict prevention.
- Build booking confirmation.
- Build booking history.
- Add cancellation.
- Generate and verify booking code.
- Build owner booking view and check-in.

**End-of-day result:** One complete booking flow works, including rejection of overlapping bookings.

**Day 5 — Integration and presentation**

- Fix navigation and API errors.
- Test driver and owner permissions.
- Test admin approval.
- Test booking conflict.
- Check all demo data and images.
- Prepare APK.
- Record a backup demo video.
- Prepare architecture and feature slides.

**End-of-day result:** A stable, repeatable demo and presentation-ready application.

### **14.1 Team allocation**

| Person / role                  | Five-day engineering responsibility                                                 |
| ------------------------------ | ----------------------------------------------------------------------------------- |
| Priyanshu — CTO                | Architecture, Supabase setup, integration, release decisions                        |
| Piyush — COO                   | Testing coordination, demo scenarios, task tracking                                 |
| Alok — Backend                 | Database schema, RLS, booking functions, APIs                                       |
| Stiwart — Business Development | Owner workflow requirements, listing data, demo narrative and operational scenarios |
| Parmeet — UI/UX & Frontend     | Flutter interface, navigation, forms and map UI                                     |
| Ashika — Marketing & Research  | Demo content, user-facing copy, presentation screenshots                            |
| Khubi — Creative               | Visual assets, icons, presentation graphics and demo video                          |

The team should not all build the same application. The backend and Flutter work must be developed in parallel against the API contract above.

### **14.2 Testing checklist**

Before presentation, verify:

- Driver can register and log in.
- Owner can submit a listing.
- Listing appears as pending.
- Admin can approve it.
- Approved listing appears in driver search.
- Rejected listing does not appear.
- Driver can search by destination.
- Vehicle-incompatible listings are excluded.
- Booking price is calculated on the server.
- First booking succeeds.
- Overlapping second booking fails with HTTP 409.
- Owner can see the booking.
- Unrelated owner cannot see the booking.
- Driver can cancel an eligible booking.
- Cancelled booking releases the time slot.
- Demo booking code works.
- Exact address is not exposed before booking.
- No real payment is falsely represented.

## **15. Cost estimate**

The following is a practical early-stage estimate for the demo. Actual costs depend on account limits, API usage, exchange rates and hosting choices.

### **15.1 Five-day MVP development cost**

| Item                                    | Estimated cost    |
| --------------------------------------- | ----------------- |
| Flutter development using existing team | ₹0 external       |
| Supabase setup and database             | ₹0–₹2,000         |
| Maps API usage                          | ₹0–₹2,000         |
| UI assets and icons                     | ₹0–₹500           |
| Domain / admin dashboard hosting        | ₹0–₹1,000         |
| Testing and contingency                 | ₹1,000–₹2,000     |
| **Estimated demo cash cost**            | **₹1,000–₹7,500** |

This excludes the economic cost of team labour, existing laptops and internet connections.

### **15.2 Estimated monthly operating cost**

| Service                  | Early pilot estimate / month |
| ------------------------ | ---------------------------- |
| Supabase                 | ₹0–₹2,500                    |
| Maps APIs                | ₹0–₹3,000                    |
| Admin web hosting        | ₹0–₹500                      |
| File storage / bandwidth | ₹0–₹1,000                    |
| FCM                      | ₹0 initially                 |
| Domain                   | ₹80–₹150 equivalent monthly  |
| SMS OTP                  | Not included                 |
| **Indicative total**     | **₹80–₹7,150**               |

These are planning allowances, not verified live quotations. Check current provider pricing before launch. Free tiers can have usage caps, paused projects or other restrictions, so do not treat them as a guaranteed production deployment.

### **15.3 Production costs not included**

A real launch may require:

- SMS OTP provider.
- Payment gateway fees.
- Production cloud resources.
- Monitoring and backups.
- Legal review and agreements.
- Property verification.
- Customer support.
- Insurance or liability arrangements where appropriate.

Do not present the demo budget as the cost of operating a commercial parking marketplace.

## **16. Final implementation decisions and constraints**

Before development begins, the team should lock these decisions:

| Decision          | Final rule                                                  |
| ----------------- | ----------------------------------------------------------- |
| Platform          | Android first                                               |
| Mobile framework  | Flutter                                                     |
| Backend           | Supabase                                                    |
| Database          | PostgreSQL + PostGIS                                        |
| Admin             | React web dashboard                                         |
| Booking model     | Instant confirmation                                        |
| Parking inventory | One listing = one independent bay                           |
| Payment           | No actual payment in V1                                     |
| Pricing           | Fixed hourly price                                          |
| Booking extension | Not supported                                               |
| Availability      | Operating hours + booking records + owner blocks            |
| Verification      | Admin listing approval                                      |
| Location          | Approximate before booking; exact access after confirmation |
| QR                | Booking verification only                                   |
| Launch geography  | Demo data for Raipur; no assumed partnerships               |

### **Three engineering rules that must not be compromised**

**1. Booking conflicts must be prevented by the database.**

Do not implement booking creation as:

```
Check availability
     ↓
If available, insert booking
```

Two drivers could pass the availability check simultaneously.

Instead, create the booking through one transactional PostgreSQL function. The exclusion constraint rejects overlapping reservations even under concurrent requests.

**2. Admin privileges must be protected server-side.**

Hiding admin buttons in Flutter is not security. Every admin endpoint must verify the user's actual admin privileges.

**3. Demo and production data must be distinguishable.**

Use a visible `DEMO` label for sample listings, simulated bookings and uncollected payments. Never imply a property owner has partnered with STHAVYA simply because their sample listing appears in the app.

## **17. Definitive development priority**

BUILD NOW

**Version 1.0 — Five-day presentation**

1. Flutter Android application.
2. Driver and owner registration/login.
3. Role-based navigation.
4. Owner parking listing form.
5. Photo upload and map location selection.
6. Dimensions, vehicle compatibility and hourly pricing.
7. Operating hours and availability blocks.
8. Admin listing approval/rejection dashboard.
9. Destination-based parking search.
10. Map and list results.
11. Distance and price filters.
12. Parking details screen.
13. Instant booking.
14. PostgreSQL overlap prevention.
15. Booking history and cancellation.
16. Booking QR / OTP demonstration.
17. Owner booking dashboard.
18. Basic RLS and private document storage.
19. Clearly labelled demo data.
20. A repeatable end-to-end presentation scenario.

BUILD NEXT

**Version 1.1 — After the presentation**

1. Actual mobile OTP verification.
2. Production property/owner verification workflow.
3. Payment gateway and host settlement.
4. Payment reconciliation and refunds.
5. Push notifications.
6. Booking extension and overtime calculation.
7. More detailed operating schedules and recurring availability.
8. Ratings and reviews.
9. Support tickets and dispute resolution.
10. Improved host earnings and analytics.
11. Production privacy, security and operational review.
12. Controlled pilot with genuinely authorised parking providers.

DO NOT BUILD YET

**Outside MVP scope**

- AI-based parking recommendations.
- AI capacity estimation from photos.
- IoT occupancy sensors.
- Automatic gates and barriers.
- Automatic number-plate recognition.
- EV charging integration.
- Android Auto.
- Predictive demand and dynamic pricing.
- City-wide parking analytics.
- Monthly subscription plans.
- Multi-city operations.
- Complex marketplace wallet.
- Automated insurance and damage claims.

## **18. Final CTO recommendation**

**Do not attempt to build every screen and feature in this document to production quality within five days.** Build the complete central journey first, then add supporting screens.

The critical path is:

```mermaid
flowchart LR
    database[Supabase and Database] --> authentication[Authentication]
    authentication --> listing[Owner Listing]
    listing --> approval[Admin Approval]
    approval --> discovery[Driver Discovery]
    discovery --> booking[Booking Transaction]
    booking --> owner[Owner Booking View]
    owner --> demo[Demo and Testing]
```

If time runs short, preserve this flow and simplify secondary functionality. A working listing-to-booking demonstration is more valuable than twenty disconnected screens.

**The final presentation should show three things:**

1. A real working Android interface.
2. A booking system that prevents two people from reserving the same space at the same time.
3. A controlled approval process that prevents unapproved listings from appearing to drivers.

That is enough to demonstrate the central STHAVYA product hypothesis without pretending the full commercial marketplace is already operational.

*Specification basis: STHAVYA's supplied master project brief, with its original marketplace, stakeholder, verification, booking, technology and phased-development requirements narrowed for the five-day MVP.&#x20;*

*Pasted text(8).txt*



**Next engineering step:** lock the repository, create the Supabase project and database migrations, then start the owner-listing and admin-approval flow before polishing the driver map.