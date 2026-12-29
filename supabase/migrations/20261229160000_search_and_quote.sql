create or replace function private.quote_amount_paise(
  p_hourly_rate_paise bigint,
  p_start_at timestamptz,
  p_end_at timestamptz
)
returns bigint
language sql
immutable
as $$
  select p_hourly_rate_paise * pg_catalog.ceil(extract(epoch from (p_end_at - p_start_at)) / 3600.0)::bigint;
$$;

create or replace function public.search_available_listings(
  p_lat double precision,
  p_lng double precision,
  p_start_at timestamptz,
  p_end_at timestamptz,
  p_vehicle_type text,
  p_radius_m integer default 3000,
  p_min_hourly_rate_paise bigint default null,
  p_max_hourly_rate_paise bigint default null,
  p_parking_type text default null,
  p_sort text default 'NEAREST',
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_point extensions.geography;
  v_elapsed_seconds numeric;
begin
  if p_lat is null or p_lng is null or p_lat < -90 or p_lat > 90 or p_lng < -180 or p_lng > 180 then
    raise exception using errcode = 'P0001', message = 'INVALID_COORDINATES';
  end if;

  if p_start_at is null or p_end_at is null or p_start_at >= p_end_at then
    raise exception using errcode = 'P0001', message = 'INVALID_TIME_WINDOW';
  end if;

  if p_vehicle_type is null or p_vehicle_type not in ('TWO_WHEELER', 'HATCHBACK', 'SEDAN', 'SUV') then
    raise exception using errcode = 'P0001', message = 'INVALID_VEHICLE_TYPE';
  end if;

  if p_radius_m is null or p_radius_m not in (1000, 3000, 5000) then
    raise exception using errcode = 'P0001', message = 'INVALID_RADIUS';
  end if;

  if p_parking_type is not null and p_parking_type not in ('OPEN', 'COVERED') then
    raise exception using errcode = 'P0001', message = 'INVALID_PARKING_TYPE';
  end if;

  if p_sort is null or p_sort not in ('NEAREST', 'LOWEST_PRICE') then
    raise exception using errcode = 'P0001', message = 'INVALID_SORT';
  end if;

  if p_limit is null or p_limit < 1 or p_limit > 101 or p_offset is null or p_offset < 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_PAGINATION';
  end if;

  v_point := extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography;
  v_elapsed_seconds := extract(epoch from (p_end_at - p_start_at));

  return query
    select jsonb_build_object(
      'id', l.id,
      'title', l.title,
      'locality', l.locality,
      'approximate_location', jsonb_build_object(
        'latitude', round(extensions.st_y(l.location::extensions.geometry)::numeric, 2),
        'longitude', round(extensions.st_x(l.location::extensions.geometry)::numeric, 2)
      ),
      'distance_m', (round(extensions.st_distance(l.location, v_point) / 100.0) * 100)::integer,
      'parking_type', l.parking_type,
      'length_m', l.length_m,
      'width_m', l.width_m,
      'vehicle_types', coalesce(
        (
          select jsonb_agg(v2.vehicle_type order by v2.vehicle_type)
          from public.listing_vehicle_types as v2
          where v2.listing_id = l.id
        ),
        '[]'::jsonb
      ),
      'hourly_rate_paise', l.hourly_rate_paise,
      'quote_amount_paise', private.quote_amount_paise(l.hourly_rate_paise, p_start_at, p_end_at),
      'photos', coalesce(
        (
          select jsonb_agg(
            jsonb_build_object(
              'id', ph.id,
              'storage_path', ph.storage_path,
              'display_order', ph.display_order
            )
            order by ph.display_order, ph.id
          )
          from public.listing_photos as ph
          where ph.listing_id = l.id
        ),
        '[]'::jsonb
      ),
      'is_demo', l.is_demo
    )
    from public.parking_listings as l
    join public.listing_vehicle_types as vt
      on vt.listing_id = l.id and vt.vehicle_type = p_vehicle_type
    join public.listing_hours as lh
      on lh.listing_id = l.id
     and lh.weekday = extract(isodow from (p_start_at at time zone l.time_zone))::smallint
    where l.status = 'APPROVED'
      and l.is_active = true
      and l.location is not null
      and l.hourly_rate_paise is not null
      and extensions.st_dwithin(l.location, v_point, p_radius_m)
      and (p_min_hourly_rate_paise is null or l.hourly_rate_paise >= p_min_hourly_rate_paise)
      and (p_max_hourly_rate_paise is null or l.hourly_rate_paise <= p_max_hourly_rate_paise)
      and (p_parking_type is null or l.parking_type = p_parking_type)
      and v_elapsed_seconds >= (l.minimum_minutes * 60)
      and (p_start_at at time zone l.time_zone)::date = (p_end_at at time zone l.time_zone)::date
      and (p_start_at at time zone l.time_zone)::time >= lh.opens_at
      and (p_end_at at time zone l.time_zone)::time <= lh.closes_at
      and not exists (
        select 1
        from public.schedule_entries as s
        where s.listing_id = l.id
          and s.released_at is null
          and tstzrange(s.start_at, s.end_at, '[)') && tstzrange(p_start_at, p_end_at, '[)')
      )
    order by
      case when p_sort = 'LOWEST_PRICE' then l.hourly_rate_paise else null end asc nulls last,
      case when p_sort = 'NEAREST' then extensions.st_distance(l.location, v_point) else null end asc nulls last,
      l.id asc
    limit p_limit
    offset p_offset;
end;
$$;

create or replace function public.get_public_listing_detail(
  p_listing_id uuid,
  p_start_at timestamptz default null,
  p_end_at timestamptz default null
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', l.id,
    'title', l.title,
    'description', l.description,
    'locality', l.locality,
    'approximate_location', jsonb_build_object(
      'latitude', round(extensions.st_y(l.location::extensions.geometry)::numeric, 2),
      'longitude', round(extensions.st_x(l.location::extensions.geometry)::numeric, 2)
    ),
    'parking_type', l.parking_type,
    'length_m', l.length_m,
    'width_m', l.width_m,
    'hourly_rate_paise', l.hourly_rate_paise,
    'minimum_minutes', l.minimum_minutes,
    'time_zone', l.time_zone,
    'quote_amount_paise', case
      when p_start_at is not null and p_end_at is not null and p_start_at < p_end_at
        then private.quote_amount_paise(l.hourly_rate_paise, p_start_at, p_end_at)
      else null
    end,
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
    ),
    'photos', coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'id', ph.id,
            'storage_path', ph.storage_path,
            'display_order', ph.display_order
          )
          order by ph.display_order, ph.id
        )
        from public.listing_photos as ph
        where ph.listing_id = l.id
      ),
      '[]'::jsonb
    ),
    'is_demo', l.is_demo
  )
  from public.parking_listings as l
  where l.id = p_listing_id
    and l.status = 'APPROVED'
    and l.is_active = true
    and l.location is not null;
$$;

revoke all on function private.quote_amount_paise(bigint, timestamptz, timestamptz) from public, anon, authenticated;
revoke all on function public.search_available_listings(double precision, double precision, timestamptz, timestamptz, text, integer, bigint, bigint, text, text, integer, integer) from public, anon, authenticated;
revoke all on function public.get_public_listing_detail(uuid, timestamptz, timestamptz) from public, anon, authenticated;

grant execute on function public.search_available_listings(double precision, double precision, timestamptz, timestamptz, text, integer, bigint, bigint, text, text, integer, integer) to service_role;
grant execute on function public.get_public_listing_detail(uuid, timestamptz, timestamptz) to service_role;
