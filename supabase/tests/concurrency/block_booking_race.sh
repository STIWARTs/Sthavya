#!/usr/bin/env bash
set -Eeuo pipefail

db_container="${SUPABASE_DB_CONTAINER:-supabase_db_sthavya}"
owner_id="10000000-0000-4000-8000-000000000001"
driver_id="10000000-0000-4000-8000-000000000003"
listing_id="20000000-0000-4000-8000-000000000003"
request_id="30000000-0000-4000-8000-000000000003"
work_dir="$(mktemp -d)"

psql_db() {
  docker exec -i "$db_container" \
    psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 "$@"
}

cleanup() {
  psql_db <<SQL >/dev/null 2>&1 || true
begin;
delete from public.bookings
where id in (
  select id from public.schedule_entries where listing_id = '$listing_id'
);
delete from public.schedule_entries where listing_id = '$listing_id';
delete from public.parking_listings where id = '$listing_id';
delete from auth.users where id = '$driver_id';
commit;
SQL
  rm -rf -- "$work_dir"
}
trap cleanup EXIT

if ! docker inspect "$db_container" >/dev/null 2>&1; then
  echo "Supabase database container '$db_container' is not running. Start the local database first." >&2
  exit 1
fi

psql_db <<SQL
begin;
delete from public.bookings
where id in (
  select id from public.schedule_entries where listing_id = '$listing_id'
);
delete from public.schedule_entries where listing_id = '$listing_id';
delete from public.parking_listings where id = '$listing_id';
delete from auth.users where id = '$driver_id';
insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  '$driver_id', 'authenticated', 'authenticated',
  'm03-race-driver@sthavya.invalid', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO Race Driver"}'::jsonb,
  now(), now()
);
insert into public.profiles (id, account_type, full_name)
values ('$driver_id', 'DRIVER', 'DEMO Race Driver');
insert into public.parking_listings (
  id, owner_id, title, locality, parking_type, length_m, width_m,
  hourly_rate_paise, minimum_minutes, status, is_active, is_demo
)
values (
  '$listing_id', '$owner_id', 'DEMO Concurrency Test Bay', 'Raipur',
  'COVERED', 5.00, 2.50, 3000, 60, 'APPROVED', true, true
);
insert into public.listing_vehicle_types (listing_id, vehicle_type)
values ('$listing_id', 'SEDAN');
insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
select '$listing_id', weekday, '09:00', '20:00'
from generate_series(1, 7) as weekday;
commit;
SQL

slot_start="$(psql_db -At -c "
  select (
    ((now() at time zone 'Asia/Kolkata')::date + 1 + time '10:00')
      at time zone 'Asia/Kolkata'
  )::text
")"
slot_end="$(psql_db -At -c "select ('$slot_start'::timestamptz + interval '1 hour')::text")"

set +e
psql_db -At -c "
  select pg_sleep(1);
  select * from public.create_booking(
    '$driver_id', '$request_id', '$listing_id',
    '$slot_start'::timestamptz, '$slot_end'::timestamptz,
    'SEDAN', 3000
  );
" >"$work_dir/booking.log" 2>&1 &
booking_pid=$!

psql_db -At -c "
  select pg_sleep(1);
  select * from public.create_listing_block(
    '$owner_id', '$listing_id',
    '$slot_start'::timestamptz, '$slot_end'::timestamptz,
    'DEMO concurrent conflict test'
  );
" >"$work_dir/block.log" 2>&1 &
block_pid=$!

if wait "$booking_pid"; then
  booking_status=0
else
  booking_status=$?
fi
if wait "$block_pid"; then
  block_status=0
else
  block_status=$?
fi
set -e

if [[ "$booking_status" -eq "$block_status" ]]; then
  cat "$work_dir/booking.log" "$work_dir/block.log" >&2
  echo "Expected exactly one successful write; booking=$booking_status block=$block_status" >&2
  exit 1
fi

if [[ "$booking_status" -ne 0 ]] && ! grep -q 'SLOT_UNAVAILABLE' "$work_dir/booking.log"; then
  cat "$work_dir/booking.log" >&2
  echo "Booking failed for a reason other than the expected slot conflict." >&2
  exit 1
fi
if [[ "$block_status" -ne 0 ]] && ! grep -q 'SLOT_UNAVAILABLE' "$work_dir/block.log"; then
  cat "$work_dir/block.log" >&2
  echo "Block failed for a reason other than the expected slot conflict." >&2
  exit 1
fi

read -r schedule_count booking_count entry_kind < <(
  psql_db -At -F ' ' -c "
    select count(*)::integer, count(b.id)::integer, min(e.kind)
    from public.schedule_entries as e
    left join public.bookings as b on b.id = e.id and b.entry_kind = e.kind
    where e.listing_id = '$listing_id'
      and e.released_at is null
      and e.start_at = '$slot_start'::timestamptz
      and e.end_at = '$slot_end'::timestamptz;
  "
)

if [[ "$schedule_count" != "1" ]] ||
   { [[ "$entry_kind" == "BOOKING" ]] && [[ "$booking_count" != "1" ]]; } ||
   { [[ "$entry_kind" == "BLOCK" ]] && [[ "$booking_count" != "0" ]]; } ||
   [[ "$entry_kind" != "BOOKING" && "$entry_kind" != "BLOCK" ]]; then
  echo "Unexpected persisted state: entries=$schedule_count bookings=$booking_count kind=$entry_kind" >&2
  exit 1
fi

echo "PASS: one concurrent write succeeded, the other returned SLOT_UNAVAILABLE, and one complete schedule record remains."
