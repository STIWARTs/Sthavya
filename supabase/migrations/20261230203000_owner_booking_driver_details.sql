-- Expose participating driver contact details to listing owners (and admins)
-- via owner booking RPCs without altering driver-facing booking responses.

create or replace function private.owner_booking_json(
  p_booking_id uuid
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select private.booking_json(b.id, false)
    || jsonb_build_object(
      'driver_name', p.full_name,
      'driver_phone', p.contact_phone,
      'driver_email', u.email
    )
  from public.bookings as b
  join public.profiles as p on p.id = b.driver_id
  left join auth.users as u on u.id = b.driver_id
  where b.id = p_booking_id;
$$;

create or replace function public.list_owner_bookings(
  p_owner_id uuid,
  p_status text default null,
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_listing_owner(p_owner_id);

  if p_status is not null and p_status not in ('CONFIRMED', 'CHECKED_IN', 'COMPLETED', 'CANCELLED', 'NO_SHOW') then
    raise exception using errcode = 'P0001', message = 'INVALID_STATUS_FILTER';
  end if;

  if p_limit is null or p_limit < 1 or p_limit > 101 or p_offset is null or p_offset < 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_PAGINATION';
  end if;

  return query
    select private.owner_booking_json(b.id)
    from public.bookings as b
    join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
    join public.parking_listings as l on l.id = e.listing_id
    where l.owner_id = p_owner_id
      and (p_status is null or b.status = p_status)
    order by e.start_at desc, b.id
    limit p_limit
    offset p_offset;
end;
$$;

create or replace function public.check_in_booking(
  p_actor_id uuid,
  p_booking_id uuid,
  p_booking_code uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing_id uuid;
  v_owner_id uuid;
  v_is_admin boolean := false;
  v_booking public.bookings%rowtype;
begin
  select e.listing_id, l.owner_id
  into v_listing_id, v_owner_id
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.id = p_booking_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  select exists (
    select 1 from public.profiles as p
    where p.id = p_actor_id and p.account_type = 'ADMIN'
  ) into v_is_admin;

  if p_actor_id <> v_owner_id and not v_is_admin then
    raise exception using errcode = 'P0001', message = 'FORBIDDEN';
  end if;

  perform 1 from public.parking_listings where id = v_listing_id for update;

  select * into v_booking from public.bookings where id = p_booking_id for update;

  if p_booking_code is distinct from p_booking_id then
    raise exception using errcode = 'P0001', message = 'BOOKING_CODE_MISMATCH';
  end if;

  if v_booking.status <> 'CONFIRMED' then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  update public.bookings
  set status = 'CHECKED_IN',
      checked_in_at = pg_catalog.now()
  where id = p_booking_id;

  return private.owner_booking_json(p_booking_id);
end;
$$;

create or replace function public.complete_booking(
  p_actor_id uuid,
  p_booking_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing_id uuid;
  v_owner_id uuid;
  v_is_admin boolean := false;
  v_booking public.bookings%rowtype;
begin
  select e.listing_id, l.owner_id
  into v_listing_id, v_owner_id
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.id = p_booking_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  select exists (
    select 1 from public.profiles as p
    where p.id = p_actor_id and p.account_type = 'ADMIN'
  ) into v_is_admin;

  if p_actor_id <> v_owner_id and not v_is_admin then
    raise exception using errcode = 'P0001', message = 'FORBIDDEN';
  end if;

  perform 1 from public.parking_listings where id = v_listing_id for update;

  select * into v_booking from public.bookings where id = p_booking_id for update;

  if v_booking.status <> 'CHECKED_IN' then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  update public.bookings
  set status = 'COMPLETED',
      completed_at = pg_catalog.now()
  where id = p_booking_id;

  return private.owner_booking_json(p_booking_id);
end;
$$;

create or replace function public.mark_booking_no_show(
  p_actor_id uuid,
  p_booking_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing_id uuid;
  v_owner_id uuid;
  v_end_at timestamptz;
  v_is_admin boolean := false;
  v_booking public.bookings%rowtype;
begin
  select e.listing_id, l.owner_id, e.end_at
  into v_listing_id, v_owner_id, v_end_at
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.id = p_booking_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  select exists (
    select 1 from public.profiles as p
    where p.id = p_actor_id and p.account_type = 'ADMIN'
  ) into v_is_admin;

  if p_actor_id <> v_owner_id and not v_is_admin then
    raise exception using errcode = 'P0001', message = 'FORBIDDEN';
  end if;

  perform 1 from public.parking_listings where id = v_listing_id for update;

  select * into v_booking from public.bookings where id = p_booking_id for update;

  if v_booking.status <> 'CONFIRMED' then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  if v_end_at > pg_catalog.now() then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_ENDED';
  end if;

  update public.bookings
  set status = 'NO_SHOW'
  where id = p_booking_id;

  return private.owner_booking_json(p_booking_id);
end;
$$;

revoke all on function private.owner_booking_json(uuid) from public, anon, authenticated;
