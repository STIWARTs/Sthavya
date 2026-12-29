begin;

create extension if not exists pgtap with schema extensions;

select plan(21);

select has_extension('postgis', 'PostGIS is available');
select has_extension('btree_gist', 'btree_gist is available');
select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'parking_listings', 'parking listings table exists');
select has_table('public', 'listing_vehicle_types', 'listing vehicle types table exists');
select has_table('public', 'listing_hours', 'listing hours table exists');
select has_column('public', 'profiles', 'id', 'profile ID column exists');
select has_column('public', 'parking_listings', 'location', 'listing location column exists');
select has_fk('public', 'profiles', 'profiles_id_fkey');
select has_fk('public', 'parking_listings', 'parking_listings_owner_id_fkey');
select has_fk('public', 'listing_vehicle_types', 'listing_vehicle_types_listing_id_fkey');
select has_fk('public', 'listing_hours', 'listing_hours_listing_id_fkey');
select ok(
  (select relrowsecurity from pg_class where oid = 'public.profiles'::regclass),
  'profiles has row level security enabled'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.parking_listings'::regclass),
  'parking listings has row level security enabled'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.listing_vehicle_types'::regclass),
  'listing vehicle types has row level security enabled'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.listing_hours'::regclass),
  'listing hours has row level security enabled'
);
select throws_ok(
  $$insert into public.profiles (id, account_type, full_name)
    values ('10000000-0000-4000-8000-000000000001', 'INVALID', 'Invalid DEMO')$$,
  '23514',
  'new row for relation "profiles" violates check constraint "profiles_account_type_check"',
  'profile account type is restricted'
);
select throws_ok(
  $$insert into public.parking_listings (owner_id, length_m)
    values ('10000000-0000-4000-8000-000000000001', 0)$$,
  '23514',
  'new row for relation "parking_listings" violates check constraint "parking_listings_length_m_check"',
  'listing dimensions must be positive'
);
select throws_ok(
  $$insert into public.parking_listings (owner_id, status)
    values ('10000000-0000-4000-8000-000000000001', 'INVALID')$$,
  '23514',
  'new row for relation "parking_listings" violates check constraint "parking_listings_status_check"',
  'listing status is restricted'
);
select throws_ok(
  $$insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
    values ('20000000-0000-4000-8000-000000000001', 8, '09:00', '20:00')$$,
  '23514',
  'new row for relation "listing_hours" violates check constraint "listing_hours_weekday_check"',
  'listing hours use ISO weekdays'
);
select throws_ok(
  $$insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
    values ('20000000-0000-4000-8000-000000000001', 1, '20:00', '09:00')$$,
  '23514',
  'new row for relation "listing_hours" violates check constraint "listing_hours_check"',
  'listing hours must close after opening'
);

select * from finish();
rollback;
