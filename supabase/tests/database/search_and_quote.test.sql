begin;

select plan(9);

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
(
  '00000000-0000-0000-0000-000000000000',
  '44444444-4444-4444-8444-444444444444',
  'authenticated', 'authenticated', 'm08-owner@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M08 Owner","account_type":"OWNER"}'::jsonb,
  now(), now()
),
(
  '00000000-0000-0000-0000-000000000000',
  '55555555-5555-4555-8555-555555555555',
  'authenticated', 'authenticated', 'm08-admin@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M08 Admin","account_type":"DRIVER"}'::jsonb,
  now(), now()
);

update public.profiles set account_type = 'ADMIN' where id = '55555555-5555-4555-8555-555555555555';

-- Helper: insert approved near bay (Raipur 21.2414, 81.6487) - Rs 30/hr, SEDAN, Mon (2026-12-28) 09:00-20:00 IST
create temp table m08_near as
select (
  public.save_owner_listing_draft(
    '44444444-4444-4444-8444-444444444444',
    null,
    jsonb_build_object(
      'title', 'DEMO M08 Near Bay',
      'description', 'Covered near bay',
      'address_private', 'Secret Lane 1',
      'locality', 'Civil Lines',
      'latitude', 21.2414,
      'longitude', 81.6487,
      'access_instructions', 'Secret Gate 99',
      'parking_type', 'COVERED',
      'length_m', 5.0,
      'width_m', 2.5,
      'hourly_rate_paise', 3000,
      'minimum_minutes', 60,
      'time_zone', 'Asia/Kolkata',
      'vehicle_types', jsonb_build_array('SEDAN'),
      'hours', jsonb_build_array(
        jsonb_build_object('weekday', 1, 'opens_at', '09:00', 'closes_at', '20:00')
      )
    )
  ) ->> 'id'
)::uuid as id;

select public.add_owner_listing_photo(
  '44444444-4444-4444-8444-444444444444',
  (select id from m08_near),
  (select id::text || '/photos/1.jpg' from m08_near),
  1
);
select public.submit_owner_listing('44444444-4444-4444-8444-444444444444', (select id from m08_near), true);
select public.review_admin_listing('55555555-5555-4555-8555-555555555555', (select id from m08_near), 'APPROVE', 'OK');

-- Far bay (~10 km away)
create temp table m08_far as
select (
  public.save_owner_listing_draft(
    '44444444-4444-4444-8444-444444444444',
    null,
    jsonb_build_object(
      'title', 'DEMO M08 Far Bay',
      'description', 'Far bay',
      'address_private', 'Far Lane',
      'locality', 'Outskirts',
      'latitude', 21.3314,
      'longitude', 81.6487,
      'access_instructions', 'Gate',
      'parking_type', 'OPEN',
      'length_m', 5.0,
      'width_m', 2.5,
      'hourly_rate_paise', 2000,
      'minimum_minutes', 60,
      'time_zone', 'Asia/Kolkata',
      'vehicle_types', jsonb_build_array('SEDAN'),
      'hours', jsonb_build_array(
        jsonb_build_object('weekday', 1, 'opens_at', '09:00', 'closes_at', '20:00')
      )
    )
  ) ->> 'id'
)::uuid as id;

select public.add_owner_listing_photo(
  '44444444-4444-4444-8444-444444444444',
  (select id from m08_far),
  (select id::text || '/photos/1.jpg' from m08_far),
  1
);
select public.submit_owner_listing('44444444-4444-4444-8444-444444444444', (select id from m08_far), true);
select public.review_admin_listing('55555555-5555-4555-8555-555555555555', (select id from m08_far), 'APPROVE', 'OK');

-- 2027-01-04 is Monday in Asia/Kolkata
-- 1. 90-minute quote rounds up to 2 hours = 6000 paise
select is(
  (
    select (res ->> 'quote_amount_paise')::bigint
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:30:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  6000::bigint,
  '90-minute booking rounds up to 2 hours (6000 paise)'
);

-- 2. Radius excludes far bay (~10 km away)
select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:00:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_far)
  ),
  0,
  '3 km radius excludes listing 10 km away'
);

-- 3. Incompatible vehicle type returns no match
select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:00:00+05:30'::timestamptz,
      'SUV', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  0,
  'incompatible vehicle type is filtered out'
);

-- 4. Outside operating hours (07:00-08:00 IST before 09:00 open)
select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T07:00:00+05:30'::timestamptz,
      '2027-01-04T08:00:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  0,
  'window outside Asia/Kolkata operating hours is excluded'
);

-- 5. Price filter excludes near bay when max rate is 2500 paise
select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:00:00+05:30'::timestamptz,
      'SEDAN', 3000, null, 2500
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  0,
  'max_hourly_rate_paise excludes pricier bay'
);

-- 6. Private fields omitted and approximate_location rounded to 2 decimal places
select ok(
  (
    select not (res ? 'address_private')
       and not (res ? 'access_instructions')
       and (res -> 'approximate_location' ->> 'latitude')::numeric = 21.24
       and (res -> 'approximate_location' ->> 'longitude')::numeric = 81.65
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:00:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  'search response omits private fields and rounds approximate location'
);

-- 7. Blocking interval excludes bay during overlap
select public.create_listing_block(
  '44444444-4444-4444-8444-444444444444',
  (select id from m08_near),
  '2027-01-04T10:30:00+05:30'::timestamptz,
  '2027-01-04T12:00:00+05:30'::timestamptz,
  'Maintenance'
);

select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      '2027-01-04T11:00:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  0,
  'blocked interval excludes listing from search'
);

-- 8. Adjacent interval (09:00-10:00 before 10:30 block) remains available
select is(
  (
    select count(*)::integer
    from public.search_available_listings(
      21.2414, 81.6487,
      '2027-01-04T09:00:00+05:30'::timestamptz,
      '2027-01-04T10:00:00+05:30'::timestamptz,
      'SEDAN', 3000
    ) as res
    where (res ->> 'id')::uuid = (select id from m08_near)
  ),
  1,
  'non-overlapping window remains available'
);

-- 9. Public detail omits private address and access instructions
select ok(
  (
    select not (detail ? 'address_private')
       and not (detail ? 'access_instructions')
       and (detail ->> 'description') = 'Covered near bay'
    from public.get_public_listing_detail((select id from m08_near)) as detail
  ),
  'public detail includes description and omits private fields'
);

select * from finish();
rollback;
