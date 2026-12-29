begin;

select plan(6);

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
(
  '00000000-0000-0000-0000-000000000000',
  '66666666-6666-4666-8666-666666666666',
  'authenticated', 'authenticated', 'm10-owner@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M10 Owner","account_type":"OWNER"}'::jsonb,
  now(), now()
),
(
  '00000000-0000-0000-0000-000000000000',
  '77777777-7777-4777-8777-777777777777',
  'authenticated', 'authenticated', 'm10-driver@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M10 Driver","account_type":"DRIVER"}'::jsonb,
  now(), now()
),
(
  '00000000-0000-0000-0000-000000000000',
  '88888888-8888-4888-8888-888888888888',
  'authenticated', 'authenticated', 'm10-admin@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M10 Admin","account_type":"DRIVER"}'::jsonb,
  now(), now()
);

update public.profiles set account_type = 'ADMIN' where id = '88888888-8888-4888-8888-888888888888';

create temp table m10_fixture as
select (
  public.save_owner_listing_draft(
    '66666666-6666-4666-8666-666666666666',
    null,
    jsonb_build_object(
      'title', 'DEMO M10 Bay',
      'description', 'Covered synthetic bay',
      'address_private', 'Private Gate 12',
      'locality', 'Civil Lines',
      'latitude', 21.2414,
      'longitude', 81.6487,
      'access_instructions', 'Ring Bell 4',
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
  '66666666-6666-4666-8666-666666666666',
  (select listing_id from m10_fixture),
  (select listing_id::text || '/photos/1.jpg' from m10_fixture),
  1
);
select public.submit_owner_listing('66666666-6666-4666-8666-666666666666', (select listing_id from m10_fixture), true);
select public.review_admin_listing('88888888-8888-4888-8888-888888888888', (select listing_id from m10_fixture), 'APPROVE', 'OK');

create temp table m10_booking as
select id as booking_id
from public.create_booking(
  '77777777-7777-4777-8777-777777777777',
  '99999999-9999-4999-8999-999999999999',
  (select listing_id from m10_fixture),
  '2027-01-04T10:00:00+05:30'::timestamptz,
  '2027-01-04T11:30:00+05:30'::timestamptz,
  'SEDAN',
  6000
);

select ok(
  (
    select (public.get_booking_detail('77777777-7777-4777-8777-777777777777', booking_id))
      @> '{"address_private":"Private Gate 12","access_instructions":"Ring Bell 4"}'::jsonb
    from m10_booking
  ),
  'participating driver receives private access details while CONFIRMED'
);

select is(
  (
    select count(*)::integer
    from public.list_driver_bookings('77777777-7777-4777-8777-777777777777', 'CONFIRMED', 20, 0)
  ),
  1,
  'driver can list confirmed bookings'
);

select is(
  (
    select count(*)::integer
    from public.list_owner_bookings('66666666-6666-4666-8666-666666666666', 'CONFIRMED', 20, 0)
  ),
  1,
  'owner can list bookings for own listings'
);

select throws_ok(
  $$select public.check_in_booking(
    '66666666-6666-4666-8666-666666666666',
    (select booking_id from m10_booking),
    '00000000-0000-4000-8000-000000000000'
  )$$,
  'P0001',
  'BOOKING_CODE_MISMATCH',
  'check-in rejects mismatched booking code'
);

select ok(
  (
    select (public.check_in_booking(
      '66666666-6666-4666-8666-666666666666',
      booking_id,
      booking_id
    )) @> '{"status":"CHECKED_IN"}'::jsonb
    from m10_booking
  ),
  'owner checks in booking with matching booking code'
);

select ok(
  (
    select (public.complete_booking(
      '66666666-6666-4666-8666-666666666666',
      booking_id
    )) @> '{"status":"COMPLETED"}'::jsonb
    from m10_booking
  ),
  'owner completes checked-in booking'
);

select * from finish();
rollback;
