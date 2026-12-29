create or replace function private.assert_listing_owner(p_owner_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_owner_id is null or not exists (
    select 1
    from public.profiles as p
    where p.id = p_owner_id
      and p.account_type = 'OWNER'
  ) then
    raise exception using errcode = 'P0001', message = 'OWNER_ACCOUNT_REQUIRED';
  end if;
end;
$$;

create or replace function private.listing_draft_json(p_listing_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', l.id,
    'owner_id', l.owner_id,
    'title', l.title,
    'description', l.description,
    'address_private', l.address_private,
    'locality', l.locality,
    'latitude', extensions.st_y(l.location::extensions.geometry),
    'longitude', extensions.st_x(l.location::extensions.geometry),
    'access_instructions', l.access_instructions,
    'parking_type', l.parking_type,
    'length_m', l.length_m,
    'width_m', l.width_m,
    'hourly_rate_paise', l.hourly_rate_paise,
    'minimum_minutes', l.minimum_minutes,
    'time_zone', l.time_zone,
    'status', l.status,
    'review_note', l.review_note,
    'is_demo', l.is_demo,
    'created_at', l.created_at,
    'updated_at', l.updated_at,
    'vehicle_types', coalesce(
      (
        select jsonb_agg(v.vehicle_type order by v.vehicle_type)
        from public.listing_vehicle_types as v
        where v.listing_id = l.id
      ),
      '[]'::jsonb
    ),
    'hours', coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'weekday', h.weekday,
            'opens_at', pg_catalog.to_char(h.opens_at, 'HH24:MI'),
            'closes_at', pg_catalog.to_char(h.closes_at, 'HH24:MI')
          )
          order by h.weekday
        )
        from public.listing_hours as h
        where h.listing_id = l.id
      ),
      '[]'::jsonb
    )
  )
  from public.parking_listings as l
  where l.id = p_listing_id;
$$;

create or replace function public.save_owner_listing_draft(
  p_owner_id uuid,
  p_listing_id uuid,
  p_fields jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing_id uuid;
  v_listing public.parking_listings%rowtype;
  v_field_name text;
  v_vehicle_type text;
  v_seen_vehicle_types text[] := array[]::text[];
  v_hour jsonb;
  v_weekday smallint;
  v_seen_weekdays smallint[] := array[]::smallint[];
  v_opens_at time;
  v_closes_at time;
  v_latitude double precision;
  v_longitude double precision;
  v_allowed_fields text[] := array[
    'title',
    'description',
    'address_private',
    'locality',
    'latitude',
    'longitude',
    'access_instructions',
    'parking_type',
    'length_m',
    'width_m',
    'vehicle_types',
    'hourly_rate_paise',
    'minimum_minutes',
    'time_zone',
    'hours'
  ];
begin
  perform private.assert_listing_owner(p_owner_id);

  if p_fields is null or jsonb_typeof(p_fields) <> 'object' then
    raise exception using errcode = 'P0001', message = 'INVALID_LISTING_FIELDS';
  end if;

  select k.key
  into v_field_name
  from jsonb_object_keys(p_fields) as k(key)
  where not (k.key = any(v_allowed_fields))
  limit 1;

  if v_field_name is not null then
    raise exception using errcode = 'P0001', message = 'INVALID_LISTING_FIELDS';
  end if;

  if (p_fields ? 'latitude') <> (p_fields ? 'longitude') then
    raise exception using errcode = 'P0001', message = 'INVALID_LISTING_LOCATION';
  end if;

  if p_fields ? 'latitude' then
    if jsonb_typeof(p_fields -> 'latitude') = 'number' then
      v_latitude := (p_fields ->> 'latitude')::double precision;
    elsif jsonb_typeof(p_fields -> 'latitude') <> 'null' then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_LOCATION';
    end if;

    if jsonb_typeof(p_fields -> 'longitude') = 'number' then
      v_longitude := (p_fields ->> 'longitude')::double precision;
    elsif jsonb_typeof(p_fields -> 'longitude') <> 'null' then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_LOCATION';
    end if;

    if (v_latitude is null) <> (v_longitude is null)
       or (v_latitude is not null and (
         v_latitude < -90 or v_latitude > 90
         or v_longitude < -180 or v_longitude > 180
       )) then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_LOCATION';
    end if;
  end if;

  if p_fields ? 'vehicle_types' then
    if jsonb_typeof(p_fields -> 'vehicle_types') <> 'array' then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_VEHICLES';
    end if;

    if exists (
      select 1
      from jsonb_array_elements(p_fields -> 'vehicle_types') as vehicle(value)
      where jsonb_typeof(vehicle.value) <> 'string'
    ) then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_VEHICLES';
    end if;

    if exists (
      select 1
      from jsonb_array_elements_text(p_fields -> 'vehicle_types') as vehicle(value)
      group by vehicle.value
      having count(*) > 1
    ) then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_VEHICLES';
    end if;
  end if;

  if p_fields ? 'hours' then
    if jsonb_typeof(p_fields -> 'hours') <> 'array' then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_HOURS';
    end if;

    if exists (
      select 1
      from jsonb_array_elements(p_fields -> 'hours') as hours(value)
      where jsonb_typeof(hours.value) <> 'object'
    ) then
      raise exception using errcode = 'P0001', message = 'INVALID_LISTING_HOURS';
    end if;
  end if;

  if p_listing_id is null then
    insert into public.parking_listings (owner_id)
    values (p_owner_id)
    returning id into v_listing_id;
  else
    select l.*
    into v_listing
    from public.parking_listings as l
    where l.id = p_listing_id
      and l.owner_id = p_owner_id
    for update;

    if not found then
      raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
    end if;

    if v_listing.status not in ('DRAFT', 'REJECTED') then
      raise exception using errcode = 'P0001', message = 'LISTING_NOT_EDITABLE';
    end if;

    v_listing_id := v_listing.id;
  end if;

  update public.parking_listings as l
  set title = case
        when p_fields ? 'title' then nullif(pg_catalog.btrim(p_fields ->> 'title'), '')
        else l.title
      end,
      description = case
        when p_fields ? 'description' then nullif(pg_catalog.btrim(p_fields ->> 'description'), '')
        else l.description
      end,
      address_private = case
        when p_fields ? 'address_private' then nullif(pg_catalog.btrim(p_fields ->> 'address_private'), '')
        else l.address_private
      end,
      locality = case
        when p_fields ? 'locality' then nullif(pg_catalog.btrim(p_fields ->> 'locality'), '')
        else l.locality
      end,
      location = case
        when p_fields ? 'latitude' and v_latitude is null then null
        when p_fields ? 'latitude' then
          extensions.st_setsrid(
            extensions.st_makepoint(v_longitude, v_latitude),
            4326
          )::extensions.geography
        else l.location
      end,
      access_instructions = case
        when p_fields ? 'access_instructions' then nullif(pg_catalog.btrim(p_fields ->> 'access_instructions'), '')
        else l.access_instructions
      end,
      parking_type = case
        when p_fields ? 'parking_type' then p_fields ->> 'parking_type'
        else l.parking_type
      end,
      length_m = case
        when p_fields ? 'length_m' then (p_fields ->> 'length_m')::numeric
        else l.length_m
      end,
      width_m = case
        when p_fields ? 'width_m' then (p_fields ->> 'width_m')::numeric
        else l.width_m
      end,
      hourly_rate_paise = case
        when p_fields ? 'hourly_rate_paise' then (p_fields ->> 'hourly_rate_paise')::bigint
        else l.hourly_rate_paise
      end,
      minimum_minutes = case
        when p_fields ? 'minimum_minutes' then (p_fields ->> 'minimum_minutes')::integer
        else l.minimum_minutes
      end,
      time_zone = case
        when p_fields ? 'time_zone' then p_fields ->> 'time_zone'
        else l.time_zone
      end,
      status = case when l.status = 'REJECTED' then 'DRAFT' else l.status end,
      review_note = case when l.status = 'REJECTED' then null else l.review_note end,
      updated_at = pg_catalog.now()
  where l.id = v_listing_id
  returning l.* into v_listing;

  if p_fields ? 'vehicle_types' then
    delete from public.listing_vehicle_types
    where listing_id = v_listing_id;

    for v_vehicle_type in
      select jsonb_array_elements_text(p_fields -> 'vehicle_types')
    loop
      if v_vehicle_type is null
         or v_vehicle_type not in ('TWO_WHEELER', 'HATCHBACK', 'SEDAN', 'SUV')
         or v_vehicle_type = any(v_seen_vehicle_types) then
        raise exception using errcode = 'P0001', message = 'INVALID_LISTING_VEHICLES';
      end if;

      v_seen_vehicle_types := pg_catalog.array_append(v_seen_vehicle_types, v_vehicle_type);
      insert into public.listing_vehicle_types (listing_id, vehicle_type)
      values (v_listing_id, v_vehicle_type);
    end loop;
  end if;

  if p_fields ? 'hours' then
    delete from public.listing_hours
    where listing_id = v_listing_id;

    for v_hour in
      select hours.value
      from jsonb_array_elements(p_fields -> 'hours') as hours(value)
    loop
      if coalesce(v_hour ->> 'weekday', '') !~ '^[1-7]$'
         or coalesce(v_hour ->> 'opens_at', '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
         or coalesce(v_hour ->> 'closes_at', '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
        raise exception using errcode = 'P0001', message = 'INVALID_LISTING_HOURS';
      end if;

      v_weekday := (v_hour ->> 'weekday')::smallint;
      v_opens_at := (v_hour ->> 'opens_at')::time;
      v_closes_at := (v_hour ->> 'closes_at')::time;

      if v_weekday = any(v_seen_weekdays) or v_opens_at >= v_closes_at then
        raise exception using errcode = 'P0001', message = 'INVALID_LISTING_HOURS';
      end if;

      v_seen_weekdays := pg_catalog.array_append(v_seen_weekdays, v_weekday);
      insert into public.listing_hours (
        listing_id,
        weekday,
        opens_at,
        closes_at
      )
      values (v_listing_id, v_weekday, v_opens_at, v_closes_at);
    end loop;
  end if;

  return private.listing_draft_json(v_listing_id);
end;
$$;

create or replace function public.list_owner_listing_drafts(
  p_owner_id uuid,
  p_limit integer,
  p_offset integer
)
returns setof jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_listing_owner(p_owner_id);

  if p_limit is null or p_limit < 1 or p_limit > 101
     or p_offset is null or p_offset < 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_PAGINATION';
  end if;

  return query
    select private.listing_draft_json(l.id)
    from public.parking_listings as l
    where l.owner_id = p_owner_id
    order by l.updated_at desc, l.id
    limit p_limit
    offset p_offset;
end;
$$;

create or replace function public.get_owner_listing_draft(
  p_owner_id uuid,
  p_listing_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_listing_owner(p_owner_id);

  if p_listing_id is null then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  return (
    select private.listing_draft_json(l.id)
    from public.parking_listings as l
    where l.id = p_listing_id
      and l.owner_id = p_owner_id
  );
end;
$$;

revoke all on function private.assert_listing_owner(uuid) from public, anon, authenticated;
revoke all on function private.listing_draft_json(uuid) from public, anon, authenticated;
revoke all on function public.save_owner_listing_draft(uuid, uuid, jsonb) from public, anon, authenticated;
revoke all on function public.list_owner_listing_drafts(uuid, integer, integer) from public, anon, authenticated;
revoke all on function public.get_owner_listing_draft(uuid, uuid) from public, anon, authenticated;

grant execute on function public.save_owner_listing_draft(uuid, uuid, jsonb) to service_role;
grant execute on function public.list_owner_listing_drafts(uuid, integer, integer) to service_role;
grant execute on function public.get_owner_listing_draft(uuid, uuid) to service_role;
