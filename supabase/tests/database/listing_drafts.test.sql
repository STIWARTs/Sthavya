begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

select ok(
  to_regprocedure('public.save_owner_listing_draft(uuid,uuid,jsonb)') is not null,
  'owner draft save function exists'
);
select ok(
  has_function_privilege(
    'service_role',
    'public.save_owner_listing_draft(uuid,uuid,jsonb)',
    'EXECUTE'
  ),
  'the API service role can save owner drafts'
);
select ok(
  not has_function_privilege(
    'authenticated',
    'public.save_owner_listing_draft(uuid,uuid,jsonb)',
    'EXECUTE'
  ),
  'authenticated clients cannot bypass the API to save drafts'
);

insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  (
    '10000000-0000-4000-8000-000000000010',
    'authenticated', 'authenticated', 'm05-owner-a@sthavya.invalid', '',
    now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"DEMO M05 Owner A","account_type":"OWNER"}'::jsonb,
    now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000011',
    'authenticated', 'authenticated', 'm05-owner-b@sthavya.invalid', '',
    now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"DEMO M05 Owner B","account_type":"OWNER"}'::jsonb,
    now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000012',
    'authenticated', 'authenticated', 'm05-driver@sthavya.invalid', '',
    now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"DEMO M05 Driver","account_type":"DRIVER"}'::jsonb,
    now(), now()
  );

create temporary table saved_listing as
select public.save_owner_listing_draft(
  '10000000-0000-4000-8000-000000000010',
  null,
  '{
    "title": "DEMO Covered Bay",
    "length_m": 5,
    "width_m": 2.5,
    "hourly_rate_paise": 3000,
    "vehicle_types": ["SEDAN", "HATCHBACK"],
    "latitude": 21.25,
    "longitude": 81.63,
    "hours": [{"weekday": 1, "opens_at": "09:00", "closes_at": "20:00"}]
  }'::jsonb
) as data;

select is(
  (select data ->> 'status' from saved_listing),
  'DRAFT',
  'an owner can create a draft listing'
);
select is(
  (select data ->> 'is_demo' from saved_listing),
  'true',
  'created listings are labelled as demo data'
);
select is(
  (select (data ->> 'latitude')::numeric from saved_listing),
  21.25::numeric,
  'latitude is returned from the stored geography point'
);
select is(
  (select (data ->> 'longitude')::numeric from saved_listing),
  81.63::numeric,
  'longitude is returned from the stored geography point'
);
select is(
  (select data -> 'vehicle_types' ->> 0 from saved_listing),
  'HATCHBACK',
  'compatible vehicle types are stored'
);
select is(
  (select jsonb_array_length(data -> 'hours') from saved_listing),
  1,
  'weekly operating hours are stored'
);

create temporary table updated_listing as
select public.save_owner_listing_draft(
  '10000000-0000-4000-8000-000000000010',
  (select (data ->> 'id')::uuid from saved_listing),
  '{
    "title": "DEMO Updated Bay",
    "vehicle_types": [],
    "hours": [],
    "latitude": null,
    "longitude": null
  }'::jsonb
) as data;

select is(
  (select data ->> 'title' from updated_listing),
  'DEMO Updated Bay',
  'an owner can update a draft'
);
select is(
  (select data ->> 'status' from updated_listing),
  'DRAFT',
  'editing a draft keeps its status'
);
select is(
  (
    select jsonb_array_length(data -> 'vehicle_types')
      + jsonb_array_length(data -> 'hours')
    from updated_listing
  ),
  0,
  'empty arrays clear vehicle types and operating hours'
);
select is(
  (select data ->> 'latitude' from updated_listing),
  null,
  'an owner can clear an incomplete location'
);
select is(
  (
    select public.get_owner_listing_draft(
      '10000000-0000-4000-8000-000000000010',
      (data ->> 'id')::uuid
    ) ->> 'title'
    from updated_listing
  ),
  'DEMO Updated Bay',
  'an owner can retrieve their saved draft'
);
select is(
  (
    select public.get_owner_listing_draft(
      '10000000-0000-4000-8000-000000000011',
      (data ->> 'id')::uuid
    )
    from updated_listing
  ),
  null::jsonb,
  'a different owner cannot retrieve the listing'
);

create temporary table incomplete_listing as
select public.save_owner_listing_draft(
  '10000000-0000-4000-8000-000000000010',
  null,
  '{}'::jsonb
) as data;
select is(
  (select data ->> 'title' from incomplete_listing),
  null,
  'an incomplete draft can be created and saved'
);

select throws_ok(
  $$select public.save_owner_listing_draft(
    '10000000-0000-4000-8000-000000000010',
    (select (data ->> 'id')::uuid from saved_listing),
    '{"length_m": 0}'::jsonb
  )$$,
  '23514',
  'new row for relation "parking_listings" violates check constraint "parking_listings_length_m_check"',
  'non-positive dimensions are rejected'
);
select throws_ok(
  $$select public.save_owner_listing_draft(
    '10000000-0000-4000-8000-000000000010',
    (select (data ->> 'id')::uuid from saved_listing),
    '{"hours": [{"weekday": 1, "opens_at": "20:00", "closes_at": "09:00"}]}'::jsonb
  )$$,
  'P0001',
  'INVALID_LISTING_HOURS',
  'invalid operating hours are rejected'
);
select throws_ok(
  $$select public.save_owner_listing_draft(
    '10000000-0000-4000-8000-000000000011',
    (select (data ->> 'id')::uuid from saved_listing),
    '{"title": "Not this owner''s listing"}'::jsonb
  )$$,
  'P0001',
  'LISTING_NOT_FOUND',
  'an owner cannot edit another owner''s draft'
);

update public.parking_listings
set status = 'APPROVED'
where id = (select (data ->> 'id')::uuid from saved_listing);
select throws_ok(
  $$select public.save_owner_listing_draft(
    '10000000-0000-4000-8000-000000000010',
    (select (data ->> 'id')::uuid from saved_listing),
    '{"title": "Approved listing edit"}'::jsonb
  )$$,
  'P0001',
  'LISTING_NOT_EDITABLE',
  'M05 does not edit approved listings'
);
select throws_ok(
  $$select public.save_owner_listing_draft(
    '10000000-0000-4000-8000-000000000012',
    null,
    '{}'::jsonb
  )$$,
  'P0001',
  'OWNER_ACCOUNT_REQUIRED',
  'drivers cannot create owner listings'
);

insert into public.parking_listings (owner_id, title, status)
values ('10000000-0000-4000-8000-000000000010', 'DEMO Rejected Listing', 'REJECTED');
create temporary table revised_listing as
select public.save_owner_listing_draft(
  '10000000-0000-4000-8000-000000000010',
  (
    select id
    from public.parking_listings
    where owner_id = '10000000-0000-4000-8000-000000000010'
      and title = 'DEMO Rejected Listing'
  ),
  '{"title": "DEMO Revised Listing"}'::jsonb
) as data;
select is(
  (select data ->> 'status' from revised_listing),
  'DRAFT',
  'editing a rejected listing returns it to draft'
);

select * from finish();
rollback;
