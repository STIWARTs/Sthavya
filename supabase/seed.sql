insert into auth.users (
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
)
values (
  '10000000-0000-4000-8000-000000000001',
  'authenticated',
  'authenticated',
  'demo-owner@sthavya.invalid',
  '',
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO Owner"}'::jsonb,
  now(),
  now()
)
on conflict (id) do nothing;

insert into public.profiles (id, account_type, full_name)
values (
  '10000000-0000-4000-8000-000000000001',
  'OWNER',
  'DEMO Owner'
)
on conflict (id) do nothing;

insert into public.parking_listings (
  id,
  owner_id,
  title,
  description,
  address_private,
  locality,
  location,
  access_instructions,
  parking_type,
  length_m,
  width_m,
  hourly_rate_paise,
  minimum_minutes,
  is_demo
)
values (
  '20000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000001',
  'DEMO Covered Bay',
  'Synthetic sample listing for local development; not a real partner.',
  'DEMO address, Raipur',
  'Raipur',
  extensions.st_setsrid(extensions.st_makepoint(81.6296, 21.2514), 4326)::extensions.geography,
  'DEMO entrance instructions',
  'COVERED',
  5.00,
  2.50,
  3000,
  60,
  true
)
on conflict (id) do nothing;

insert into public.listing_vehicle_types (listing_id, vehicle_type)
values
  ('20000000-0000-4000-8000-000000000001', 'SEDAN'),
  ('20000000-0000-4000-8000-000000000001', 'HATCHBACK')
on conflict (listing_id, vehicle_type) do nothing;

insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
values
  ('20000000-0000-4000-8000-000000000001', 1, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 2, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 3, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 4, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 5, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 6, '09:00', '20:00'),
  ('20000000-0000-4000-8000-000000000001', 7, '09:00', '20:00')
on conflict (listing_id, weekday) do nothing;
