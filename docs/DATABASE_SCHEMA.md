# Database schema and booking lifecycle

This document defines the PostgreSQL contract implemented through ordered Supabase migrations. M02 implements profiles and listings; M03 adds the shared schedule, bookings, and transactional schedule operations; M05 adds transactional owner listing-draft operations. Later milestone tables and operations remain planned. IDs are UUIDs, instants are timestamptz, monetary amounts are integer paise, and dates for weekly hours are interpreted in the listing time zone.

## Tables

| Table | Columns and relationships |
| --- | --- |
| profiles | id PK, account_type DRIVER/OWNER/ADMIN, full_name, contact_phone nullable, created_at, updated_at. ID corresponds to the account identity. An OWNER may also drive. |
| parking_listings | id PK, owner_id FK profiles, title, description, address_private, locality, location geography(Point,4326), parking_type OPEN/COVERED, length_m and width_m numeric(5,2), hourly_rate_paise bigint, minimum_minutes integer, time_zone text, authority_declared_at nullable, status DRAFT/PENDING/APPROVED/REJECTED/SUSPENDED, is_active boolean, review_note nullable, is_demo boolean, created_at, updated_at. |
| listing_vehicle_types | listing_id FK, vehicle_type TWO_WHEELER/HATCHBACK/SEDAN/SUV, composite PK. At least one type is required at submission. |
| listing_hours | listing_id FK, weekday smallint (ISO Monday=1 through Sunday=7), opens_at time, closes_at time, PK (listing_id, weekday). One interval per day in V1. |
| listing_photos | id PK, listing_id FK, storage_path unique, display_order integer, created_at. At most five per listing. |
| owner_documents | id PK, listing_id FK, storage_path unique, document_type AUTHORITY/OWNERSHIP/OTHER, review_status PENDING/ACCEPTED/REJECTED, created_at. Optional synthetic attachments only for demo. Owner derives from listing. |
| schedule_entries | id PK, listing_id FK, kind BOOKING/BLOCK, start_at, end_at, released_at nullable, block_reason nullable, created_at. Unique (id, kind). Shared calendar for reservations and owner blocks. |
| bookings | id PK and FK (id, entry_kind) to schedule_entries (id, kind), entry_kind fixed BOOKING, driver_id FK profiles, vehicle_type, amount_paise bigint, hourly_rate_paise bigint snapshot, payment_status NOT_REQUIRED, status CONFIRMED/CHECKED_IN/COMPLETED/CANCELLED/NO_SHOW, request_id UUID, checked_in_at, completed_at, cancelled_at, cancellation_reason, created_at. Unique (driver_id, request_id). |
| listing_reports | id PK, listing_id FK, reporter_id FK profiles, reason text, status OPEN/RESOLVED, resolution_note nullable, resolved_at nullable, created_at. |
| admin_audit_logs | id PK, admin_id FK profiles, action, entity_type, entity_id, details jsonb, created_at. Record review and operational decisions. |

Listing access instructions are a private listing field named access_instructions. Public listing responses omit this and the full address. Draft fields may be incomplete until submission. Set is_demo for all demo records. The booking code for this demo is the booking UUID reference, also encoded in the QR. A separate short OTP is outside scope.

## Column conventions

All IDs and foreign keys are UUID. Primary IDs are generated UUIDs except profile IDs, which match account IDs. Unless marked nullable, fields are required after submission. Draft-only listing fields may be null until submission. Text fields are text, flags are boolean, all created/updated and lifecycle times are timestamptz, and created_at defaults to the database clock. Status and type fields use text with explicit allowed-value checks. Time-of-day fields use time without time zone. Prices use bigint and duration minutes use integer.

A draft starts inactive with is_demo true and time_zone Asia/Kolkata. Submission validates the complete listing, including one to five photos. Location is a geography point with longitude first when constructing the point. Store no phone or vehicle number unless a later workflow establishes a need.

## M05 listing draft operations

The Edge API creates, lists, retrieves, and updates owner listings in the DRAFT state. Saving a listing and replacing its vehicle types and weekly hours runs in one database function and transaction. The function locks the listing row before editing, verifies the owner profile, and returns only records belonging to that owner. Incomplete drafts are allowed and remain inactive DEMO records. Editing a REJECTED listing returns it to DRAFT; other listing states are not editable in M05.

The API accepts latitude and longitude together and stores them as a geography point with longitude first. Hourly rates are integer paise. Photos, authority declaration, and submission for review are deferred to M06.

## Constraints and indexes

- Require positive dimensions and rate, minimum_minutes >= 60, and start_at < end_at. Reject invalid coordinates, weekday values, empty vehicle selections at submission, and closing times at or before opening times.
- Require block_reason only for BLOCK entries when supplied. A BOOKING entry must have exactly one matching booking at commit. Create both in the same transaction. Booking driver and listing owner must differ.
- Use foreign keys with restricted deletion for records referenced by bookings. Pausing or suspending a listing preserves history.
- Index location with GiST, listing owner and status, bookings by driver and creation time, schedule entries by listing and start time, and reports by status and creation time.
- Store the current hourly rate and the calculated amount on the booking. Price is the hourly rate multiplied by ceil(elapsed seconds / 3600). A 90-minute booking at 3,000 paise/hour costs 6,000 paise. Monetary arithmetic uses integers.

The schedule uses a half-open interval [start, end). Adjacent reservations are permitted. The following constraint is the core overlap rule and requires btree_gist.

```sql
EXCLUDE USING gist (
  listing_id WITH =,
  tstzrange(start_at, end_at, '[)') WITH &&
) WHERE (released_at IS NULL)
```

The shared constraint covers booking-versus-block and block-versus-block as well as booking-versus-booking. Expired entries can remain in the table. A cancelled booking or removed block sets released_at in the same transaction as its status change. Completed and no-show reservations retain their original interval, including when ended early, so an early checkout cannot sell the same scheduled interval again.

## Transaction protocol

All listing changes and schedule mutations use a single database transaction and lock the affected listing row first. After acquiring the lock, reread the current listing and relevant schedule state. Use the default READ COMMITTED isolation with separate statements after the lock. The exclusion constraint is the final overlap arbiter. Do not split a write across independent API calls.

For booking creation, check an existing (driver_id, request_id) first. Replay the original booking if the normalized request matches. Return a conflict for a different request using that ID. Then lock the listing and repeat the request-ID lookup before validating the current status, active flag, future start, vehicle, hours and minimum duration. Calculate the amount from the current rate. Compare the submitted expected amount and return PRICE_CHANGED if it differs. Insert the schedule entry and booking atomically. Map an exclusion violation to HTTP 409 SLOT_UNAVAILABLE. If concurrent requests hit the unique request ID constraint, retry the lookup in a new transaction and apply the same replay comparison.

For a block, lock the listing and insert a BLOCK entry. Conflicting live entries return 409. For block removal, lock the listing and release the matching block. Listing edits, approval, pause and suspension take the same lock, so booking validation cannot race a listing change.

## M03 database operations

The M03 migration provides `create_booking`, `create_listing_block`, `release_listing_block`, and driver-owned `cancel_booking` functions. Each schedule mutation locks the listing row before validating or writing schedule state. The partial GiST exclusion constraint arbitrates all live booking/block overlaps; the functions surface those conflicts as `SLOT_UNAVAILABLE`. Booking creation checks request replay before and after the listing lock, validates the local-day hours, supported vehicle, minimum duration, future start, listing state, and expected price, then inserts the schedule entry and booking in one transaction. Cancellation releases the schedule entry in the same transaction as the booking status change.

Deferred constraint triggers require every BOOKING schedule entry to have exactly one booking at commit, prevent a driver from booking their own listing, and require cancellation status and schedule release state to agree. The database functions are executable only by `service_role`; the API must authenticate the caller and pass the verified actor ID rather than trusting a client-supplied identity. The M03 `cancel_booking` function supports a driver's cancellation before the reservation starts; administrator cancellation and check-in/checkout remain later API work.

## Time and availability

For V1, a booking must fit within one local calendar day and the weekday's opening interval. Overnight hours are deferred. The pilot uses Asia/Kolkata. API timestamps include an offset. Database instants are compared in UTC. Start must be strictly in the future at creation. Search availability is advisory and uses the same rules as booking creation. Availability may change before confirmation.

## State transitions

```mermaid
stateDiagram-v2
    [*] --> CONFIRMED
    CONFIRMED --> CANCELLED: Driver before start or admin operational cancellation
    CONFIRMED --> CHECKED_IN: Owner during booked window
    CONFIRMED --> NO_SHOW: Owner after end
    CHECKED_IN --> COMPLETED: Owner checkout
```

Only the listing owner or an administrator may check in, complete or mark no-show. The driver may cancel their own CONFIRMED booking before start. An administrator may cancel a CONFIRMED booking for an operational reason. Record the reason. A repeated cancellation returns the existing cancelled result. Other invalid transitions return 409. No automatic check-in or checkout is assumed. Past confirmed bookings are shown as ended pending owner resolution.

Listing submission moves DRAFT or REJECTED to PENDING. Editing a PENDING or REJECTED listing returns it to DRAFT. Suspended listings remain suspended until an operational decision is made. Admin review moves PENDING to APPROVED and active, or REJECTED and inactive. Owner pause/resume changes only is_active on APPROVED listings. Admin suspension sets SUSPENDED and inactive. Material edits to an approved listing require no current or future CONFIRMED or CHECKED_IN bookings, then return the listing to DRAFT and inactive for resubmission. The same restriction applies to photos, price, location, hours and vehicle changes. Pausing or suspending does not silently cancel existing bookings; operations must review affected reservations.
