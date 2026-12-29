begin;

select plan(9);

select has_table('public', 'admin_audit_logs', 'admin_audit_logs table exists');

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
(
  '00000000-0000-0000-0000-000000000000',
  '22222222-2222-4222-8222-222222222222',
  'authenticated', 'authenticated', 'm07-owner@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M07 Owner","account_type":"OWNER"}'::jsonb,
  now(), now()
),
(
  '00000000-0000-0000-0000-000000000000',
  '33333333-3333-4333-8333-333333333333',
  'authenticated', 'authenticated', 'm07-admin@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M07 Admin","account_type":"DRIVER"}'::jsonb,
  now(), now()
);

-- Promote synthetic operator account to ADMIN (as operator provisioning does)
update public.profiles
set account_type = 'ADMIN', full_name = 'DEMO M07 Admin'
where id = '33333333-3333-4333-8333-333333333333';

create temp table m07_fixture as
select (
  public.save_owner_listing_draft(
    '22222222-2222-4222-8222-222222222222',
    null,
    jsonb_build_object(
      'title', 'DEMO M07 Bay',
      'description', 'Synthetic bay for review',
      'address_private', 'Demo address, Raipur',
      'locality', 'Civil Lines, Raipur',
      'latitude', 21.2414,
      'longitude', 81.6487,
      'access_instructions', 'Gate code demo',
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

select public.add_owner_listing_photo(
  '22222222-2222-4222-8222-222222222222',
  (select listing_id from m07_fixture),
  (select listing_id::text || '/photos/1.jpg' from m07_fixture),
  1
);

select public.submit_owner_listing(
  '22222222-2222-4222-8222-222222222222',
  (select listing_id from m07_fixture),
  true
);

select throws_ok(
  $$select public.review_admin_listing(
    '22222222-2222-4222-8222-222222222222',
    (select listing_id from m07_fixture),
    'APPROVE',
    'Not admin'
  )$$,
  'P0001',
  'ADMIN_ACCOUNT_REQUIRED',
  'non-admin cannot review listings'
);

select throws_ok(
  $$select public.review_admin_listing(
    '33333333-3333-4333-8333-333333333333',
    (select listing_id from m07_fixture),
    'REJECT',
    '   '
  )$$,
  'P0001',
  'REVIEW_REASON_REQUIRED',
  'rejection requires non-empty reason'
);

select ok(
  (
    select (public.review_admin_listing(
      '33333333-3333-4333-8333-333333333333',
      listing_id,
      'APPROVE',
      'Submission complete and DEMO compliant'
    )) @> '{"status":"APPROVED","is_active":true}'::jsonb
    from m07_fixture
  ),
  'admin approves pending listing and activates it'
);

select throws_ok(
  $$select public.review_admin_listing(
    '33333333-3333-4333-8333-333333333333',
    (select listing_id from m07_fixture),
    'REJECT',
    'Too late'
  )$$,
  'P0001',
  'INVALID_TRANSITION',
  'cannot reject an already approved listing'
);

select ok(
  (
    select (public.suspend_admin_listing(
      '33333333-3333-4333-8333-333333333333',
      listing_id,
      'Operational review'
    )) @> '{"status":"SUSPENDED","is_active":false}'::jsonb
    from m07_fixture
  ),
  'admin can suspend approved listing'
);

select is(
  (
    select count(*)::integer
    from public.admin_audit_logs
    where entity_id = (select listing_id from m07_fixture)
  ),
  2,
  'approve and suspend actions are recorded in audit log'
);

create temp table m07_reject_fixture as
select (
  public.save_owner_listing_draft(
    '22222222-2222-4222-8222-222222222222',
    null,
    jsonb_build_object(
      'title', 'DEMO M07 Reject Bay',
      'description', 'Synthetic bay for rejection',
      'address_private', 'Demo lane, Raipur',
      'locality', 'Raipur',
      'latitude', 21.25,
      'longitude', 81.63,
      'access_instructions', 'Entry gate',
      'parking_type', 'OPEN',
      'length_m', 4.5,
      'width_m', 2.2,
      'hourly_rate_paise', 2000,
      'minimum_minutes', 60,
      'time_zone', 'Asia/Kolkata',
      'vehicle_types', jsonb_build_array('HATCHBACK'),
      'hours', jsonb_build_array(
        jsonb_build_object('weekday', 2, 'opens_at', '08:00', 'closes_at', '18:00')
      )
    )
  ) ->> 'id'
)::uuid as listing_id;

select public.add_owner_listing_photo(
  '22222222-2222-4222-8222-222222222222',
  (select listing_id from m07_reject_fixture),
  (select listing_id::text || '/photos/1.jpg' from m07_reject_fixture),
  1
);

select public.submit_owner_listing(
  '22222222-2222-4222-8222-222222222222',
  (select listing_id from m07_reject_fixture),
  true
);

select ok(
  (
    select (public.review_admin_listing(
      '33333333-3333-4333-8333-333333333333',
      listing_id,
      'REJECT',
      'Photo is unclear'
    )) @> '{"status":"REJECTED","is_active":false,"review_note":"Photo is unclear"}'::jsonb
    from m07_reject_fixture
  ),
  'admin rejects pending listing with reason and keeps it inactive'
);

select is(
  (
    select count(*)::integer
    from public.list_admin_listings('33333333-3333-4333-8333-333333333333', 'REJECTED', 20, 0)
  ),
  1,
  'admin can filter listings by status'
);

select * from finish();
rollback;
