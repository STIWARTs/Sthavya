# REST API contract

## Transport and conventions

The shared API is hosted as one Supabase Edge Function. Base path is `/functions/v1/api/v1`. Routes below are relative to that path. Supabase Auth provides email/password registration, login, password recovery, session renewal and logout through its client SDKs. Account types are DRIVER, OWNER and ADMIN. Owners may also use driver flows. Admin accounts are provisioned by the project operator. The business roles below describe who can perform each action.

JSON uses snake_case. IDs are UUID strings. Times are ISO 8601 strings with an explicit offset. Monetary values are integer paise. Lists use `{ "data": [...], "next_offset": null }`. Single results use `{ "data": {...} }`. Pagination uses `limit` (default 20, maximum 100) and `offset` (default 0). Sorts have an ID tie-breaker. Empty lists return 200.

Errors use the same shape across routes.

```json
{
  "error": {
    "code": "SLOT_UNAVAILABLE",
    "message": "This parking space is no longer available for the selected time."
  }
}
```

| HTTP | Meaning and examples |
| --- | --- |
| 400 | Malformed input or missing fields |
| 401 | No current account session |
| 403 | Account cannot perform this action |
| 404 | Resource unavailable to this account |
| 409 | Conflict, including SLOT_UNAVAILABLE, PRICE_CHANGED, INVALID_TRANSITION or REQUEST_ID_REUSED |
| 422 | Valid input fails a business rule, such as OUTSIDE_OPERATING_HOURS, INVALID_DIMENSIONS, INVALID_LISTING_LOCATION or INVALID_LISTING_HOURS |
| 500 | Unexpected error with a generic message |

## Destination lookup

| Method and path | Actor | Request and result |
| --- | --- | --- |
| GET /places/suggest | Account | `q` and `session_id` return suggestions with `place_id` and `label` |
| GET /places/resolve | Account | `place_id` and the same `session_id` return `label`, `latitude` and `longitude` |

The lookup uses Google Places. The client creates a session ID per search and uses the selected result immediately. Do not persist provider results as listing inventory. A labelled local list of synthetic demo destinations is available when lookup is unavailable.

## Listings and discovery

| Method and path | Actor | Request and result |
| --- | --- | --- |
| GET /me | Account | Current profile |
| POST /owner/listings | Owner | Partial listing fields, creates DRAFT |
| GET /owner/listings | Owner | Own listings, paginated |
| GET /owner/listings/{id} | Owner | Own full listing and review note |
| PATCH /owner/listings/{id} | Owner | Changed listing fields, returns DRAFT when material changes are accepted |
| POST /owner/listings/{id}/submit | Owner | Authority declaration, returns PENDING |
| POST /owner/listings/{id}/activity | Owner | `{ "is_active": false }` or true for an approved listing |
| GET /listings | Driver or owner | Search with the query below |
| GET /listings/{id} | Driver or owner | Approved, active public detail |

Listing fields for create or patch include `title`, `description`, `address_private`, `locality`, `latitude`, `longitude`, `access_instructions`, `parking_type`, `length_m`, `width_m`, `vehicle_types`, `hourly_rate_paise`, `minimum_minutes`, `time_zone` and `hours`. Hours are an array of `{ "weekday": 1, "opens_at": "09:00", "closes_at": "20:00" }`. The pilot accepts Asia/Kolkata. Vehicle types are TWO_WHEELER, HATCHBACK, SEDAN and SUV. Parking types are OPEN and COVERED. Drafts can be incomplete. Submission requires all listing fields, at least one photo, a vehicle type and an operating day. Submit `{ "authority_declared": true }`. An approved listing with current or future confirmed or checked-in bookings cannot receive material edits.

M05 implements the owner create, list, detail and patch routes above. Create accepts an incomplete body and returns an inactive DEMO DRAFT. List responses use `{ "data": [...], "next_offset": null }`; detail and mutations use `{ "data": {...} }`. Owners can edit only their own DRAFT or REJECTED listings; editing a REJECTED listing returns it to DRAFT. Saving base fields, vehicle types and operating hours is atomic. Photos and submission remain deferred to M06.

| Method and path | Actor | Request and result |
| --- | --- | --- |
| POST /owner/listings/{id}/photos | Owner | Photo object path and display_order after upload, returns photo metadata |
| DELETE /owner/listings/{id}/photos/{photo_id} | Owner | Removes photo from draft |
| POST /owner/listings/{id}/documents | Owner | Optional synthetic attachment path and document_type, returns metadata |
| DELETE /owner/listings/{id}/documents/{document_id} | Owner | Removes draft attachment |

File transfer uses the Supabase Storage integration. Photo and attachment changes follow the same material-edit rules as listing changes. Photo count is limited to five. A separate review is required before handling real ownership documents.

Example draft creation body

```json
{
  "title": "DEMO Covered Bay",
  "description": "Synthetic covered bay",
  "address_private": "Demo address, Raipur",
  "locality": "Raipur",
  "latitude": 21.25,
  "longitude": 81.63,
  "access_instructions": "Demo entrance",
  "parking_type": "COVERED",
  "length_m": 5.0,
  "width_m": 2.5,
  "vehicle_types": ["SEDAN"],
  "hourly_rate_paise": 3000,
  "minimum_minutes": 60,
  "time_zone": "Asia/Kolkata",
  "hours": [{"weekday": 1, "opens_at": "09:00", "closes_at": "20:00"}]
}
```

Creation returns `201` and `{ "data": { "id": "uuid", "status": "DRAFT" } }`. Draft responses include the stored fields. Submission returns the same shape with PENDING. A listing is material when its description, location, price, hours, vehicle types, photos, documents or other reviewed fields change. See the schema for the edit rules.

Search requires `lat`, `lng`, `start_at`, `end_at` and `vehicle_type`. Optional fields are `radius_m` (1000, 3000 or 5000, default 3000), `min_hourly_rate_paise`, `max_hourly_rate_paise`, `parking_type`, `sort` (NEAREST or LOWEST_PRICE), `limit` and `offset`. Encode timestamp offsets and other query values as URL parameters.

A result contains `id`, `title`, `locality`, `approximate_location` with `latitude` and `longitude`, `distance_m`, `parking_type`, `length_m`, `width_m`, `vehicle_types`, `hourly_rate_paise`, `quote_amount_paise`, `photos` and `is_demo`. Photos contain display references and order. Distance is straight-line and rounded to the nearest 100 metres for display. Public coordinates are rounded to two decimal places for approximate markers. Sort by unrounded distance or hourly rate, then ID. The API returns available listings only. Public detail adds the description to the search fields and omits the private address and access instructions. Search results are advisory until booking succeeds.

Example search result

```json
{
  "data": [{
    "id": "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
    "title": "DEMO Covered Bay",
    "locality": "Raipur",
    "approximate_location": {"latitude": 21.25, "longitude": 81.63},
    "distance_m": 500,
    "parking_type": "COVERED",
    "length_m": 5.0,
    "width_m": 2.5,
    "vehicle_types": ["SEDAN"],
    "hourly_rate_paise": 3000,
    "quote_amount_paise": 6000,
    "photos": [],
    "is_demo": true
  }],
  "next_offset": null
}
```

This example has no photo display references. A submitted listing has at least one photo.

## Scheduling and bookings

| Method and path | Actor | Request and result |
| --- | --- | --- |
| GET /owner/listings/{id}/blocks | Owner | Unreleased blocks, paginated |
| POST /owner/listings/{id}/blocks | Owner | `start_at`, `end_at`, optional `reason`, returns block |
| DELETE /owner/listings/{id}/blocks/{block_id} | Owner | Releases block, returns its ID |
| POST /bookings | Driver | Create request below, returns 201 booking or 200 replay |
| GET /bookings | Driver | Own bookings, optional status filter |
| GET /bookings/{id} | Driver, listing owner or admin | Booking detail for participating account |
| POST /bookings/{id}/cancel | Driver or admin | `reason`, returns CANCELLED |
| GET /owner/bookings | Owner | Bookings for own listings, optional status filter |
| POST /owner/bookings/{id}/check-in | Listing owner or admin | `booking_code`, returns CHECKED_IN |
| POST /owner/bookings/{id}/complete | Listing owner or admin | Empty body, returns COMPLETED |
| POST /owner/bookings/{id}/no-show | Listing owner or admin | Empty body, returns NO_SHOW after end |

```json
{
  "request_id": "4efb8bb8-e29a-49d4-9f02-c0a334624b35",
  "listing_id": "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
  "start_at": "2026-12-30T10:00:00+05:30",
  "end_at": "2026-12-30T11:30:00+05:30",
  "vehicle_type": "SEDAN",
  "expected_amount_paise": 6000
}
```

```json
{
  "data": {
    "id": "bbff20e3-410c-4d93-9b42-43e16fa10b41",
    "listing_id": "7a6c7340-e7b6-45f0-b6c1-d4a4f47a9e02",
    "start_at": "2026-12-30T10:00:00+05:30",
    "end_at": "2026-12-30T11:30:00+05:30",
    "vehicle_type": "SEDAN",
    "status": "CONFIRMED",
    "amount_paise": 6000,
    "payment_status": "NOT_REQUIRED",
    "booking_code": "bbff20e3-410c-4d93-9b42-43e16fa10b41",
    "is_demo": true
  }
}
```

The client keeps the same request ID when retrying the same booking. A changed request with the same ID returns 409. The server calculates the amount from the current listing and compares it with the displayed amount. A changed price requires a new quote and confirmation. The booking code is the booking reference, which can also be shown as a QR. It is not a separate OTP.

Booking detail includes private access instructions and full address for the participating driver after confirmation, while CONFIRMED or CHECKED_IN. The listing owner can see the booking for their own listing. No vehicle registration number is required. Demo responses and screens state that no payment was collected.

## Review and reports

| Method and path | Actor | Request and result |
| --- | --- | --- |
| GET /admin/overview | Admin | Counts of accounts, submitted and pending listings, approved listings, bookings and cancellations |
| GET /admin/listings | Admin | Filter by status, includes review details |
| GET /admin/listings/{id} | Admin | Full submission and attachments |
| POST /admin/listings/{id}/review | Admin | `decision` APPROVE or REJECT and `reason`, returns listing status |
| POST /admin/listings/{id}/documents/{document_id}/review | Admin | `decision` ACCEPT or REJECT, returns document review status |
| POST /admin/listings/{id}/suspend | Admin | `reason`, returns SUSPENDED |
| GET /admin/bookings | Admin | Paginated bookings with listing and participant references |
| GET /admin/users | Admin | Paginated account summaries, optional search |
| POST /listings/{id}/reports | Account | `reason`, returns OPEN report |
| GET /admin/reports | Admin | Paginated reports by status |
| POST /admin/reports/{id}/resolve | Admin | `resolution_note`, returns RESOLVED |

For listing review, check completeness, clear photos, the owner declaration and whether the site appears to be public road or footpath. Record the reason for rejection. Approval is a review of the submission and does not establish title.

Review body is `{ "decision": "APPROVE", "reason": "Submission reviewed" }`. A rejection also requires a reason. Suspension uses `{ "reason": "Operational review" }`. Report creation uses `{ "reason": "Listing details need review" }` and resolution uses `{ "resolution_note": "Reviewed" }`. Cancellation uses `{ "reason": "Change of plans" }`. Check-in uses `{ "booking_code": "<booking UUID>" }`. Mutations return the updated resource in the single-result envelope.

Listing review and operational changes are recorded. Suspension does not cancel existing bookings automatically. See [the database lifecycle](DATABASE_SCHEMA.md) for transition rules and [architecture](ARCHITECTURE.md) for scope.
