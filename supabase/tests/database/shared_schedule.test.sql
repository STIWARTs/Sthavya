begin;

create extension if not exists pgtap with schema extensions;

select plan(28);

select has_table('public', 'schedule_entries', 'shared schedule table exists');
select has_table('public', 'bookings', 'bookings table exists');
select ok(
  exists (
    select 1
    from pg_constraint
    where conrelid = 'public.schedule_entries'::regclass
      and conname = 'schedule_entries_no_overlap'
      and contype = 'x'
  ),
  'schedule entries enforce a shared exclusion constraint'
);
select ok(
  exists (
    select 1
    from pg_trigger
    where tgrelid = 'public.schedule_entries'::regclass
      and tgname = 'schedule_entries_require_booking'
      and tgdeferrable
      and tginitdeferred
  ),
  'booking schedule integrity is checked at commit'
);
select ok(
  exists (
    select 1
    from pg_constraint
    where conrelid = 'public.bookings'::regclass
      and conname = 'bookings_schedule_entry_fkey'
      and contype = 'f'
  ),
  'booking references its matching schedule entry'
);
select ok(
  has_function_privilege(
    'service_role',
    'public.create_booking(uuid, uuid, uuid, timestamp with time zone, timestamp with time zone, text, bigint)'::regprocedure,
    'EXECUTE'
  ),
  'service role can call the booking operation'
);
select ok(
  not has_function_privilege(
    'authenticated',
    'public.create_booking(uuid, uuid, uuid, timestamp with time zone, timestamp with time zone, text, bigint)'::regprocedure,
    'EXECUTE'
  ),
  'authenticated clients cannot call the privileged booking operation directly'
);

insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values (
  '10000000-0000-4000-8000-000000000002',
  'authenticated',
  'authenticated',
  'm03-driver@sthavya.invalid',
  '',
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO Schedule Driver"}'::jsonb,
  now(),
  now()
);

insert into public.profiles (id, account_type, full_name)
values (
  '10000000-0000-4000-8000-000000000002',
  'DRIVER',
  'DEMO Schedule Driver'
);

insert into public.parking_listings (
  id, owner_id, title, locality, parking_type, length_m, width_m,
  hourly_rate_paise, minimum_minutes, status, is_active, is_demo
)
values (
  '20000000-0000-4000-8000-000000000002',
  '10000000-0000-4000-8000-000000000001',
  'DEMO Schedule Test Bay',
  'Raipur',
  'COVERED',
  5.00,
  2.50,
  3000,
  60,
  'APPROVED',
  true,
  true
);

insert into public.listing_vehicle_types (listing_id, vehicle_type)
values ('20000000-0000-4000-8000-000000000002', 'SEDAN');

insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
select
  '20000000-0000-4000-8000-000000000002',
  weekday,
  '09:00',
  '20:00'
from generate_series(1, 7) as weekday;

create temporary table m03_context on commit drop as
select
  (
    ((now() at time zone 'Asia/Kolkata')::date + 1 + time '10:00')
      at time zone 'Asia/Kolkata'
  ) as start_at,
  (
    ((now() at time zone 'Asia/Kolkata')::date + 1 + time '10:00')
      at time zone 'Asia/Kolkata'
      + interval '90 minutes'
  ) as end_at;

select lives_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context),
    (select end_at from m03_context),
    'SEDAN',
    6000
  )$$,
  'a valid booking is created'
);

select is(
  (select amount_paise from public.bookings
   where request_id = '30000000-0000-4000-8000-000000000001'),
  6000::bigint,
  'a 90-minute booking is charged for two hours'
);

select is(
  (
    select replayed
    from public.create_booking(
      '10000000-0000-4000-8000-000000000002',
      '30000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000002',
      (select start_at from m03_context),
      (select end_at from m03_context),
      'SEDAN',
      6000
    )
  ),
  true,
  'identical request IDs replay the original booking'
);

select is(
  (select count(*)::integer from public.bookings
   where request_id = '30000000-0000-4000-8000-000000000001'),
  1,
  'request replay does not add another booking'
);

select throws_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '1 hour',
    (select end_at from m03_context),
    'SEDAN',
    6000
  )$$,
  'P0001',
  'REQUEST_ID_REUSED',
  'reusing a request ID for different booking data is rejected'
);

select lives_ok(
  $$select * from public.create_listing_block(
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) - interval '1 hour',
    (select start_at from m03_context),
    'DEMO adjacent block before'
  )$$,
  'a block adjacent before a booking is accepted'
);

select lives_ok(
  $$select * from public.create_listing_block(
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select end_at from m03_context),
    (select end_at from m03_context) + interval '30 minutes',
    'DEMO adjacent block after'
  )$$,
  'a block adjacent after a booking is accepted'
);

select throws_ok(
  $$select * from public.create_listing_block(
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '30 minutes',
    (select start_at from m03_context) + interval '45 minutes',
    'DEMO overlapping block'
  )$$,
  'P0001',
  'SLOT_UNAVAILABLE',
  'a block cannot overlap a booking'
);

select throws_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000002',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '3 hours',
    (select start_at from m03_context) + interval '4 hours',
    'SEDAN',
    6000
  )$$,
  'P0001',
  'PRICE_CHANGED',
  'a stale or incorrect expected price is rejected'
);

select lives_ok(
  $$select * from public.create_listing_block(
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '3 hours',
    (select start_at from m03_context) + interval '4 hours',
    'DEMO block for booking conflict test'
  )$$,
  'an owner can create a block in an otherwise free interval'
);

select throws_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000001',
    '30000000-0000-4000-8000-000000000003',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '3 hours',
    (select start_at from m03_context) + interval '4 hours',
    'SEDAN',
    3000
  )$$,
  'P0001',
  'DRIVER_CANNOT_BOOK_OWN_LISTING',
  'a listing owner cannot book their own listing'
);

select lives_ok(
  $$select public.cancel_booking(
    '10000000-0000-4000-8000-000000000002',
    (select id from public.bookings
      where request_id = '30000000-0000-4000-8000-000000000001'),
    'DEMO test cancellation'
  )$$,
  'the driver can cancel a future confirmed booking'
);

select is(
  (select status from public.bookings
   where request_id = '30000000-0000-4000-8000-000000000001'),
  'CANCELLED',
  'cancellation updates booking status'
);

select ok(
  (select e.released_at is not null
   from public.bookings as b
   join public.schedule_entries as e on e.id = b.id
   where b.request_id = '30000000-0000-4000-8000-000000000001'),
  'cancellation releases its schedule interval'
);

select lives_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000004',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context),
    (select end_at from m03_context),
    'SEDAN',
    6000
  )$$,
  'a cancelled interval can be booked again'
);

select throws_ok(
  $$select * from public.create_booking(
    '10000000-0000-4000-8000-000000000002',
    '30000000-0000-4000-8000-000000000005',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '3 hours',
    (select start_at from m03_context) + interval '4 hours',
    'SEDAN',
    3000
  )$$,
  'P0001',
  'SLOT_UNAVAILABLE',
  'a booking cannot overlap an owner block'
);

select throws_ok(
  $$select * from public.create_listing_block(
    null,
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '5 hours',
    (select start_at from m03_context) + interval '6 hours',
    null
  )$$,
  'P0001',
  'INVALID_BLOCK_REQUEST',
  'block creation requires an owner identity'
);

select throws_ok(
  $$select * from public.create_listing_block(
    '10000000-0000-4000-8000-000000000002',
    '20000000-0000-4000-8000-000000000002',
    (select start_at from m03_context) + interval '5 hours',
    (select start_at from m03_context) + interval '6 hours',
    null
  )$$,
  'P0001',
  'LISTING_NOT_OWNED_BY_ACTOR',
  'only the listing owner can add a block'
);

select lives_ok(
  $$select * from public.release_listing_block(
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    (
      select id
      from public.create_listing_block(
        '10000000-0000-4000-8000-000000000001',
        '20000000-0000-4000-8000-000000000002',
        (select start_at from m03_context) + interval '7 hours',
        (select start_at from m03_context) + interval '8 hours',
        'DEMO block release test'
      )
    )
  )$$,
  'the listing owner can release a block'
);

select is(
  (select count(*)::integer from public.schedule_entries
   where listing_id = '20000000-0000-4000-8000-000000000002'
     and block_reason = 'DEMO block release test'
     and released_at is not null),
  1,
  'block release marks the interval as released'
);

select throws_ok(
  $$insert into public.schedule_entries (listing_id, kind, start_at, end_at)
    values (
      '20000000-0000-4000-8000-000000000002',
      'OTHER',
      (select start_at from m03_context),
      (select end_at from m03_context)
    )$$,
  '23514',
  'new row for relation "schedule_entries" violates check constraint "schedule_entries_kind_check"',
  'schedule entry kinds are restricted'
);

select * from finish();
rollback;
