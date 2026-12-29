create table public.schedule_entries (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null
    references public.parking_listings (id) on delete restrict,
  kind text not null check (kind in ('BOOKING', 'BLOCK')),
  start_at timestamptz not null,
  end_at timestamptz not null,
  released_at timestamptz,
  block_reason text,
  created_at timestamptz not null default now(),
  constraint schedule_entries_valid_interval check (start_at < end_at),
  constraint schedule_entries_block_reason check (
    block_reason is null
    or (kind = 'BLOCK' and length(btrim(block_reason)) > 0)
  ),
  constraint schedule_entries_id_kind_key unique (id, kind),
  constraint schedule_entries_no_overlap exclude using gist (
    listing_id extensions.gist_uuid_ops with =,
    tstzrange(start_at, end_at, '[)') with &&
  ) where (released_at is null)
);

create index schedule_entries_listing_start_idx
  on public.schedule_entries (listing_id, start_at);

create table public.bookings (
  id uuid primary key,
  entry_kind text not null default 'BOOKING'
    check (entry_kind = 'BOOKING'),
  driver_id uuid not null
    references public.profiles (id) on delete restrict,
  vehicle_type text not null
    check (vehicle_type in ('TWO_WHEELER', 'HATCHBACK', 'SEDAN', 'SUV')),
  amount_paise bigint not null check (amount_paise > 0),
  hourly_rate_paise bigint not null check (hourly_rate_paise > 0),
  payment_status text not null default 'NOT_REQUIRED'
    check (payment_status = 'NOT_REQUIRED'),
  status text not null default 'CONFIRMED'
    check (status in ('CONFIRMED', 'CHECKED_IN', 'COMPLETED', 'CANCELLED', 'NO_SHOW')),
  request_id uuid not null,
  checked_in_at timestamptz,
  completed_at timestamptz,
  cancelled_at timestamptz,
  cancellation_reason text,
  created_at timestamptz not null default now(),
  constraint bookings_schedule_entry_fkey
    foreign key (id, entry_kind)
    references public.schedule_entries (id, kind)
    on delete restrict,
  constraint bookings_driver_request_id_key unique (driver_id, request_id)
);

create index bookings_driver_created_idx
  on public.bookings (driver_id, created_at desc);

alter table public.schedule_entries enable row level security;
alter table public.bookings enable row level security;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create or replace function private.assert_booking_schedule_integrity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_schedule_id uuid;
  v_schedule_kind text;
  v_owner_id uuid;
  v_driver_id uuid;
  v_booking_status text;
  v_released_at timestamptz;
begin
  if tg_table_name = 'schedule_entries' then
    v_schedule_id := new.id;
    v_schedule_kind := new.kind;

    if v_schedule_kind <> 'BOOKING' then
      return null;
    end if;
  elsif tg_op = 'DELETE' then
    v_schedule_id := old.id;
  else
    v_schedule_id := new.id;
  end if;

  select
    e.kind,
    l.owner_id,
    b.driver_id,
    b.status,
    e.released_at
  into
    v_schedule_kind,
    v_owner_id,
    v_driver_id,
    v_booking_status,
    v_released_at
  from public.schedule_entries as e
  join public.parking_listings as l on l.id = e.listing_id
  left join public.bookings as b on b.id = e.id and b.entry_kind = e.kind
  where e.id = v_schedule_id
    and e.kind = 'BOOKING';

  if not found then
    return null;
  end if;

  if v_driver_id is null then
    raise exception using
      errcode = '23514',
      message = 'BOOKING_SCHEDULE_ENTRY_REQUIRES_BOOKING';
  end if;

  if v_driver_id = v_owner_id then
    raise exception using
      errcode = '23514',
      message = 'BOOKING_DRIVER_MUST_DIFFER_FROM_OWNER';
  end if;

  if (v_booking_status = 'CANCELLED') is distinct from (v_released_at is not null) then
    raise exception using
      errcode = '23514',
      message = 'BOOKING_RELEASE_STATE_MUST_MATCH_STATUS';
  end if;

  return null;
end;
$$;

create constraint trigger schedule_entries_require_booking
after insert or update on public.schedule_entries
deferrable initially deferred
for each row
execute function private.assert_booking_schedule_integrity();

create constraint trigger bookings_require_schedule
after insert or update or delete on public.bookings
deferrable initially deferred
for each row
execute function private.assert_booking_schedule_integrity();

create or replace function public.create_booking(
  p_driver_id uuid,
  p_request_id uuid,
  p_listing_id uuid,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_vehicle_type text,
  p_expected_amount_paise bigint
)
returns table (
  id uuid,
  listing_id uuid,
  start_at timestamptz,
  end_at timestamptz,
  vehicle_type text,
  status text,
  amount_paise bigint,
  payment_status text,
  booking_code uuid,
  is_demo boolean,
  replayed boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_existing record;
  v_schedule_id uuid;
  v_start_local timestamp without time zone;
  v_end_local timestamp without time zone;
  v_open time without time zone;
  v_close time without time zone;
  v_amount_paise bigint;
  v_constraint_name text;
begin
  if p_driver_id is null
     or p_request_id is null
     or p_listing_id is null
     or p_start_at is null
     or p_end_at is null
     or p_expected_amount_paise is null
     or p_vehicle_type is null
     or p_vehicle_type not in ('TWO_WHEELER', 'HATCHBACK', 'SEDAN', 'SUV')
     or p_start_at >= p_end_at then
    raise exception using errcode = 'P0001', message = 'INVALID_BOOKING_REQUEST';
  end if;

  select
    b.id,
    e.listing_id,
    e.start_at,
    e.end_at,
    b.vehicle_type,
    b.status,
    b.amount_paise,
    b.payment_status,
    l.is_demo
  into v_existing
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.driver_id = p_driver_id
    and b.request_id = p_request_id;

  if found then
    if v_existing.listing_id <> p_listing_id
       or v_existing.start_at <> p_start_at
       or v_existing.end_at <> p_end_at
       or v_existing.vehicle_type <> p_vehicle_type
       or v_existing.amount_paise <> p_expected_amount_paise then
      raise exception using errcode = 'P0001', message = 'REQUEST_ID_REUSED';
    end if;

    return query
      select
        v_existing.id,
        v_existing.listing_id,
        v_existing.start_at,
        v_existing.end_at,
        v_existing.vehicle_type,
        v_existing.status,
        v_existing.amount_paise,
        v_existing.payment_status,
        v_existing.id,
        v_existing.is_demo,
        true;
    return;
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  select
    b.id,
    e.listing_id,
    e.start_at,
    e.end_at,
    b.vehicle_type,
    b.status,
    b.amount_paise,
    b.payment_status,
    l.is_demo
  into v_existing
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.driver_id = p_driver_id
    and b.request_id = p_request_id;

  if found then
    if v_existing.listing_id <> p_listing_id
       or v_existing.start_at <> p_start_at
       or v_existing.end_at <> p_end_at
       or v_existing.vehicle_type <> p_vehicle_type
       or v_existing.amount_paise <> p_expected_amount_paise then
      raise exception using errcode = 'P0001', message = 'REQUEST_ID_REUSED';
    end if;

    return query
      select
        v_existing.id,
        v_existing.listing_id,
        v_existing.start_at,
        v_existing.end_at,
        v_existing.vehicle_type,
        v_existing.status,
        v_existing.amount_paise,
        v_existing.payment_status,
        v_existing.id,
        v_existing.is_demo,
        true;
    return;
  end if;

  if v_listing.status <> 'APPROVED'
     or not v_listing.is_active
     or v_listing.hourly_rate_paise is null then
    raise exception using errcode = 'P0001', message = 'LISTING_UNAVAILABLE';
  end if;

  if p_start_at <= now() then
    raise exception using errcode = 'P0001', message = 'BOOKING_MUST_BE_FUTURE';
  end if;

  if p_driver_id = v_listing.owner_id then
    raise exception using errcode = 'P0001', message = 'DRIVER_CANNOT_BOOK_OWN_LISTING';
  end if;

  if not exists (
    select 1
    from public.profiles as p
    where p.id = p_driver_id
      and p.account_type in ('DRIVER', 'OWNER')
  ) then
    raise exception using errcode = 'P0001', message = 'DRIVER_NOT_FOUND';
  end if;

  v_start_local := p_start_at at time zone v_listing.time_zone;
  v_end_local := p_end_at at time zone v_listing.time_zone;

  if v_start_local::date <> v_end_local::date then
    raise exception using errcode = 'P0001', message = 'BOOKING_MUST_FIT_ONE_LOCAL_DAY';
  end if;

  if extract(epoch from (p_end_at - p_start_at)) < v_listing.minimum_minutes * 60 then
    raise exception using errcode = 'P0001', message = 'MINIMUM_DURATION_NOT_MET';
  end if;

  select h.opens_at, h.closes_at
  into v_open, v_close
  from public.listing_hours as h
  where h.listing_id = p_listing_id
    and h.weekday = extract(isodow from v_start_local)::smallint;

  if not found
     or v_start_local::time < v_open
     or v_end_local::time > v_close then
    raise exception using errcode = 'P0001', message = 'OUTSIDE_OPERATING_HOURS';
  end if;

  if not exists (
    select 1
    from public.listing_vehicle_types as vt
    where vt.listing_id = p_listing_id
      and vt.vehicle_type = p_vehicle_type
  ) then
    raise exception using errcode = 'P0001', message = 'VEHICLE_NOT_SUPPORTED';
  end if;

  v_amount_paise :=
    ceil(extract(epoch from (p_end_at - p_start_at)) / 3600)::bigint
    * v_listing.hourly_rate_paise;

  if p_expected_amount_paise <> v_amount_paise then
    raise exception using errcode = 'P0001', message = 'PRICE_CHANGED';
  end if;

  begin
    insert into public.schedule_entries (listing_id, kind, start_at, end_at)
    values (p_listing_id, 'BOOKING', p_start_at, p_end_at)
    returning schedule_entries.id into v_schedule_id;

    insert into public.bookings (
      id,
      driver_id,
      vehicle_type,
      amount_paise,
      hourly_rate_paise,
      request_id
    )
    values (
      v_schedule_id,
      p_driver_id,
      p_vehicle_type,
      v_amount_paise,
      v_listing.hourly_rate_paise,
      p_request_id
    );
  exception
    when exclusion_violation then
      raise exception using errcode = 'P0001', message = 'SLOT_UNAVAILABLE';
    when unique_violation then
      get stacked diagnostics v_constraint_name = constraint_name;
      if v_constraint_name <> 'bookings_driver_request_id_key' then
        raise;
      end if;

      select
        b.id,
        e.listing_id,
        e.start_at,
        e.end_at,
        b.vehicle_type,
        b.status,
        b.amount_paise,
        b.payment_status,
        l.is_demo
      into v_existing
      from public.bookings as b
      join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
      join public.parking_listings as l on l.id = e.listing_id
      where b.driver_id = p_driver_id
        and b.request_id = p_request_id;

      if not found
         or v_existing.listing_id <> p_listing_id
         or v_existing.start_at <> p_start_at
         or v_existing.end_at <> p_end_at
         or v_existing.vehicle_type <> p_vehicle_type
         or v_existing.amount_paise <> p_expected_amount_paise then
        raise exception using errcode = 'P0001', message = 'REQUEST_ID_REUSED';
      end if;

      return query
        select
          v_existing.id,
          v_existing.listing_id,
          v_existing.start_at,
          v_existing.end_at,
          v_existing.vehicle_type,
          v_existing.status,
          v_existing.amount_paise,
          v_existing.payment_status,
          v_existing.id,
          v_existing.is_demo,
          true;
      return;
  end;

  return query
    select
      b.id,
      e.listing_id,
      e.start_at,
      e.end_at,
      b.vehicle_type,
      b.status,
      b.amount_paise,
      b.payment_status,
      b.id,
      l.is_demo,
      false
    from public.bookings as b
    join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
    join public.parking_listings as l on l.id = e.listing_id
    where b.id = v_schedule_id;
end;
$$;

create or replace function public.create_listing_block(
  p_owner_id uuid,
  p_listing_id uuid,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_reason text default null
)
returns table (
  id uuid,
  listing_id uuid,
  start_at timestamptz,
  end_at timestamptz,
  block_reason text,
  released_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_block public.schedule_entries%rowtype;
begin
  if p_owner_id is null
     or p_listing_id is null
     or p_start_at is null
     or p_end_at is null
     or p_start_at >= p_end_at
     or (p_reason is not null and length(btrim(p_reason)) = 0) then
    raise exception using errcode = 'P0001', message = 'INVALID_BLOCK_REQUEST';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  if v_listing.owner_id is distinct from p_owner_id then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_OWNED_BY_ACTOR';
  end if;

  begin
    insert into public.schedule_entries (
      listing_id,
      kind,
      start_at,
      end_at,
      block_reason
    )
    values (p_listing_id, 'BLOCK', p_start_at, p_end_at, p_reason)
    returning * into v_block;
  exception
    when exclusion_violation then
      raise exception using errcode = 'P0001', message = 'SLOT_UNAVAILABLE';
  end;

  return query
    select v_block.id, v_block.listing_id, v_block.start_at, v_block.end_at,
      v_block.block_reason, v_block.released_at;
end;
$$;

create or replace function public.release_listing_block(
  p_owner_id uuid,
  p_listing_id uuid,
  p_block_id uuid
)
returns table (
  id uuid,
  listing_id uuid,
  released_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_block public.schedule_entries%rowtype;
begin
  if p_owner_id is null or p_listing_id is null or p_block_id is null then
    raise exception using errcode = 'P0001', message = 'INVALID_BLOCK_REQUEST';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  if v_listing.owner_id is distinct from p_owner_id then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_OWNED_BY_ACTOR';
  end if;

  select e.*
  into v_block
  from public.schedule_entries as e
  where e.id = p_block_id
    and e.listing_id = p_listing_id
    and e.kind = 'BLOCK'
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'BLOCK_NOT_FOUND';
  end if;

  if v_block.released_at is null then
    update public.schedule_entries as e
    set released_at = now()
    where e.id = p_block_id
    returning * into v_block;
  end if;

  return query select v_block.id, v_block.listing_id, v_block.released_at;
end;
$$;

create or replace function public.cancel_booking(
  p_driver_id uuid,
  p_booking_id uuid,
  p_reason text
)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing_id uuid;
  v_listing public.parking_listings%rowtype;
  v_booking public.bookings%rowtype;
  v_entry public.schedule_entries%rowtype;
begin
  if p_driver_id is null
     or p_booking_id is null
     or p_reason is null
     or length(btrim(p_reason)) = 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_CANCELLATION_REQUEST';
  end if;

  select e.listing_id
  into v_listing_id
  from public.schedule_entries as e
  join public.bookings as b on b.id = e.id and b.entry_kind = e.kind
  where b.id = p_booking_id
    and b.driver_id = p_driver_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = v_listing_id
  for update;

  select b.*
  into v_booking
  from public.bookings as b
  where b.id = p_booking_id
    and b.driver_id = p_driver_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  select e.*
  into v_entry
  from public.schedule_entries as e
  where e.id = p_booking_id
    and e.kind = 'BOOKING'
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  if v_booking.status = 'CANCELLED' then
    return v_booking;
  end if;

  if v_booking.status <> 'CONFIRMED' then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  if v_entry.start_at <= now() then
    raise exception using errcode = 'P0001', message = 'CANCELLATION_CUTOFF_PASSED';
  end if;

  update public.bookings as b
  set status = 'CANCELLED',
      cancelled_at = now(),
      cancellation_reason = btrim(p_reason)
  where b.id = p_booking_id
  returning * into v_booking;

  update public.schedule_entries as e
  set released_at = now()
  where e.id = p_booking_id
    and e.kind = 'BOOKING';

  return v_booking;
end;
$$;

revoke all on function public.create_booking(uuid, uuid, uuid, timestamptz, timestamptz, text, bigint)
  from public, anon, authenticated;
revoke all on function public.create_listing_block(uuid, uuid, timestamptz, timestamptz, text)
  from public, anon, authenticated;
revoke all on function public.release_listing_block(uuid, uuid, uuid)
  from public, anon, authenticated;
revoke all on function public.cancel_booking(uuid, uuid, text)
  from public, anon, authenticated;

grant execute on function public.create_booking(uuid, uuid, uuid, timestamptz, timestamptz, text, bigint)
  to service_role;
grant execute on function public.create_listing_block(uuid, uuid, timestamptz, timestamptz, text)
  to service_role;
grant execute on function public.release_listing_block(uuid, uuid, uuid)
  to service_role;
grant execute on function public.cancel_booking(uuid, uuid, text)
  to service_role;
