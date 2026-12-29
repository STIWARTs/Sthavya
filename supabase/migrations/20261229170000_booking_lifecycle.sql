create or replace function private.booking_json(
  p_booking_id uuid,
  p_include_private boolean default false
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', b.id,
    'listing_id', e.listing_id,
    'listing_title', l.title,
    'locality', l.locality,
    'driver_id', b.driver_id,
    'start_at', e.start_at,
    'end_at', e.end_at,
    'vehicle_type', b.vehicle_type,
    'status', b.status,
    'amount_paise', b.amount_paise,
    'hourly_rate_paise', b.hourly_rate_paise,
    'payment_status', b.payment_status,
    'booking_code', b.id,
    'checked_in_at', b.checked_in_at,
    'completed_at', b.completed_at,
    'cancelled_at', b.cancelled_at,
    'cancellation_reason', b.cancellation_reason,
    'is_demo', l.is_demo,
    'created_at', b.created_at
  ) || case
    when p_include_private and b.status in ('CONFIRMED', 'CHECKED_IN') then
      jsonb_build_object(
        'address_private', l.address_private,
        'access_instructions', l.access_instructions
      )
    else '{}'::jsonb
  end
  from public.bookings as b
  join public.schedule_entries as e on e.id = b.id and e.kind = b.entry_kind
  join public.parking_listings as l on l.id = e.listing_id
  where b.id = p_booking_id;
$$;

create or replace function public.list_driver_bookings(
  p_driver_id uuid,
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
  if p_status is not null and p_status not in ('CONFIRMED', 'CHECKED_IN', 'COMPLETED', 'CANCELLED', 'NO_SHOW') then
    raise exception using errcode = 'P0001', message = 'INVALID_STATUS_FILTER';
  end if;

  if p_limit is null or p_limit < 1 or p_limit > 101 or p_offset is null or p_offset < 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_PAGINATION';
  end if;

  return query
    select private.booking_json(b.id, false)
    from public.bookings as b
    where b.driver_id = p_driver_id
      and (p_status is null or b.status = p_status)
    order by b.created_at desc, b.id
    limit p_limit
    offset p_offset;
end;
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
    select private.booking_json(b.id, false)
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

create or replace function public.get_booking_detail(
  p_actor_id uuid,
  p_booking_id uuid
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_driver_id uuid;
  v_owner_id uuid;
  v_is_admin boolean := false;
begin
  select b.driver_id, l.owner_id
  into v_driver_id, v_owner_id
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

  if p_actor_id <> v_driver_id and p_actor_id <> v_owner_id and not v_is_admin then
    raise exception using errcode = 'P0001', message = 'BOOKING_NOT_FOUND';
  end if;

  return private.booking_json(p_booking_id, true);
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

  return private.booking_json(p_booking_id, false);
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

  return private.booking_json(p_booking_id, false);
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

  return private.booking_json(p_booking_id, false);
end;
$$;

revoke all on function private.booking_json(uuid, boolean) from public, anon, authenticated;
revoke all on function public.list_driver_bookings(uuid, text, integer, integer) from public, anon, authenticated;
revoke all on function public.list_owner_bookings(uuid, text, integer, integer) from public, anon, authenticated;
revoke all on function public.get_booking_detail(uuid, uuid) from public, anon, authenticated;
revoke all on function public.check_in_booking(uuid, uuid, uuid) from public, anon, authenticated;
revoke all on function public.complete_booking(uuid, uuid) from public, anon, authenticated;
revoke all on function public.mark_booking_no_show(uuid, uuid) from public, anon, authenticated;

grant execute on function public.list_driver_bookings(uuid, text, integer, integer) to service_role;
grant execute on function public.list_owner_bookings(uuid, text, integer, integer) to service_role;
grant execute on function public.get_booking_detail(uuid, uuid) to service_role;
grant execute on function public.check_in_booking(uuid, uuid, uuid) to service_role;
grant execute on function public.complete_booking(uuid, uuid) to service_role;
grant execute on function public.mark_booking_no_show(uuid, uuid) to service_role;
