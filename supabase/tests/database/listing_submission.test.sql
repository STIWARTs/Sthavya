begin;

select plan(12);

select has_table('public', 'listing_photos', 'listing_photos table exists');
select has_table('public', 'owner_documents', 'owner_documents table exists');

select ok(
  exists (
    select 1
    from storage.buckets
    where id = 'listing-media'
      and public = false
  ),
  'listing-media private bucket exists'
);

insert into auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
) values (
  '00000000-0000-0000-0000-000000000000',
  '11111111-1111-4111-8111-111111111111',
  'authenticated',
  'authenticated',
  'm06-owner@example.test',
  'synthetic-not-a-real-hash',
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M06 Owner","account_type":"OWNER"}'::jsonb,
  now(),
  now()
);

select throws_ok(
  $$select public.submit_owner_listing(
    '11111111-1111-4111-8111-111111111111',
    (public.save_owner_listing_draft(
      '11111111-1111-4111-8111-111111111111',
      null,
      '{"title":"DEMO Incomplete"}'::jsonb
    ) ->> 'id')::uuid,
    false
  )$$,
  'P0001',
  'AUTHORITY_REQUIRED',
  'submission rejects missing authority declaration'
);

select throws_ok(
  $$select public.submit_owner_listing(
    '11111111-1111-4111-8111-111111111111',
    (public.save_owner_listing_draft(
      '11111111-1111-4111-8111-111111111111',
      null,
      '{"title":"DEMO Incomplete"}'::jsonb
    ) ->> 'id')::uuid,
    true
  )$$,
  'P0001',
  'LISTING_INCOMPLETE',
  'submission rejects incomplete listing'
);

create temp table m06_fixture as
select (
  public.save_owner_listing_draft(
    '11111111-1111-4111-8111-111111111111',
    null,
    jsonb_build_object(
      'title', 'DEMO M06 Bay',
      'description', 'Synthetic covered bay',
      'address_private', 'Demo lane, Raipur',
      'locality', 'Civil Lines, Raipur',
      'latitude', 21.2414,
      'longitude', 81.6487,
      'access_instructions', 'Ring the demo bell',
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
)::uuid as listing_id;

select throws_ok(
  $$select public.submit_owner_listing(
    '11111111-1111-4111-8111-111111111111',
    (select listing_id from m06_fixture),
    true
  )$$,
  'P0001',
  'LISTING_INCOMPLETE',
  'submission rejects listing with zero photos'
);

select throws_ok(
  $$select public.add_owner_listing_photo(
    '11111111-1111-4111-8111-111111111111',
    (select listing_id from m06_fixture),
    'wrong-prefix/photo.jpg',
    1
  )$$,
  'P0001',
  'INVALID_STORAGE_PATH',
  'photo path must be scoped to listing id'
);

select is(
  (
    select (public.add_owner_listing_photo(
      '11111111-1111-4111-8111-111111111111',
      listing_id,
      listing_id::text || '/photos/1.jpg',
      1
    ) ->> 'display_order')::integer
    from m06_fixture
  ),
  1,
  'owner can add a photo to draft'
);

select is(
  (
    select count(*)::integer
    from (
      select public.add_owner_listing_photo(
        '11111111-1111-4111-8111-111111111111',
        listing_id,
        listing_id::text || '/photos/' || n || '.jpg',
        n
      )
      from m06_fixture, generate_series(2, 5) as n
    ) as inserted
  ),
  4,
  'owner can add up to five photos'
);

select throws_ok(
  $$select public.add_owner_listing_photo(
    '11111111-1111-4111-8111-111111111111',
    (select listing_id from m06_fixture),
    (select listing_id::text || '/photos/6.jpg' from m06_fixture),
    1
  )$$,
  'P0001',
  'PHOTO_LIMIT_EXCEEDED',
  'sixth photo is rejected'
);

select is(
  (
    select public.add_owner_listing_document(
      '11111111-1111-4111-8111-111111111111',
      listing_id,
      listing_id::text || '/documents/demo-authority.pdf',
      'AUTHORITY'
    ) ->> 'review_status'
    from m06_fixture
  ),
  'PENDING',
  'owner can add optional synthetic supporting attachment'
);

select ok(
  (
    select (
      public.submit_owner_listing(
        '11111111-1111-4111-8111-111111111111',
        listing_id,
        true
      )
    ) @> '{"status":"PENDING"}'::jsonb
    from m06_fixture
  ),
  'complete listing with photos and authority declaration transitions to PENDING'
);

select * from finish();
rollback;
