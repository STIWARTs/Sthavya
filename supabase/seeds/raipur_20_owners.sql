-- 20 realistic Raipur owners and approved parking listings
-- Spread across hospitals, markets, malls, transit hubs & residential localities.
-- Idempotent (on conflict do nothing).

insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  ('30000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'rajesh.tiwari@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Rajesh Tiwari","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'priya.deshmukh@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Priya Deshmukh","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000003', 'authenticated', 'authenticated', 'anil.agrawal@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Anil Agrawal","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000004', 'authenticated', 'authenticated', 'sunita.verma@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Sunita Verma","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000005', 'authenticated', 'authenticated', 'vikas.sahu@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Vikas Sahu","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000006', 'authenticated', 'authenticated', 'neha.sharma@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Neha Sharma","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000007', 'authenticated', 'authenticated', 'sandeep.jain@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Sandeep Jain","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000008', 'authenticated', 'authenticated', 'kavita.patel@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Kavita Patel","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000009', 'authenticated', 'authenticated', 'manoj.mishra@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Manoj Mishra","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000010', 'authenticated', 'authenticated', 'pooja.yadav@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Pooja Yadav","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000011', 'authenticated', 'authenticated', 'deepak.gupta@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Deepak Gupta","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000012', 'authenticated', 'authenticated', 'meena.sinha@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Meena Sinha","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000013', 'authenticated', 'authenticated', 'ramesh.dewangan@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Ramesh Dewangan","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000014', 'authenticated', 'authenticated', 'anita.chandrakar@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Anita Chandrakar","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000015', 'authenticated', 'authenticated', 'suresh.pandey@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Suresh Pandey","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000016', 'authenticated', 'authenticated', 'rekha.thakur@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Rekha Thakur","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000017', 'authenticated', 'authenticated', 'ajay.kashyap@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Ajay Kashyap","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000018', 'authenticated', 'authenticated', 'shweta.dubey@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Shweta Dubey","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000019', 'authenticated', 'authenticated', 'nitin.bhatia@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Nitin Bhatia","account_type":"OWNER"}'::jsonb, now(), now()),
  ('30000000-0000-4000-8000-000000000020', 'authenticated', 'authenticated', 'ritu.singhania@raipurpark.example', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{"full_name":"Ritu Singhania","account_type":"OWNER"}'::jsonb, now(), now())
on conflict (id) do nothing;

insert into public.parking_listings (
  id, owner_id, title, description, address_private, locality, location,
  access_instructions, parking_type, length_m, width_m, hourly_rate_paise,
  minimum_minutes, authority_declared_at, status, is_active, is_demo
) values
  -- Central & Hospitals
  ('40000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'Shaded Driveway — Civil Lines', 'Clean covered home driveway 200m from Governor House road with CCTV and gated entry.', 'House 14, Near Circuit House, Civil Lines, Raipur', 'Civil Lines, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6487, 21.2414), 4326)::extensions.geography, 'Call on intercom #14; guard opens blue gate.', 'COVERED', 5.20, 2.60, 3500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'Mekahara Hospital Side Bay', 'Dedicated open bay 3-minute walk from Dr. B.R. Ambedkar Memorial Hospital (Mekahara).', 'Plot 8, Behind Jail Road Pharmacy, Raipur', 'Mekahara, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6428, 21.2546), 4326)::extensions.geography, 'Enter via side lane next to medical store, park in Bay A.', 'OPEN', 4.90, 2.40, 2500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003', 'Ramkrishna CARE Covered Spot', 'Quiet residential porch parking right across from Ramkrishna CARE Hospital, Pachpedi Naka.', 'B-22, Tagore Nagar Lane 2, Raipur', 'Pachpedi Naka, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6552, 21.2248), 4326)::extensions.geography, 'Show QR code at main gate; left bay reserved.', 'COVERED', 5.50, 2.70, 4000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000004', 'AIIMS Gate 1 Home Parking', 'Safe walled courtyard just 350m from AIIMS Raipur OPD entrance.', 'House 5, Tatibandh Colony, Raipur', 'AIIMS / Tatibandh, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.5795, 21.2562), 4326)::extensions.geography, 'Take first right after pharmacy; black sliding gate.', 'COVERED', 5.00, 2.50, 2000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000005', 'MMI Narayana Secure Bay', 'Flat concrete parking near MMI Narayana Hospital, Dhamtari Road.', 'C-9, New Rajendra Nagar, Raipur', 'New Rajendra Nagar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6568, 21.2178), 4326)::extensions.geography, 'Park inside yellow boundary near pillar 2.', 'OPEN', 5.40, 2.60, 3000, 60, now(), 'APPROVED', true, false),

  -- Markets & Commercial
  ('40000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000006', 'Jaistambh Chowk Covered Slot', 'Central covered parking 2 mins walk from Jaistambh Chowk & Shastri Market.', 'Building 3, Kutchery Road, Raipur', 'Jaistambh Chowk, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6337, 21.2449), 4326)::extensions.geography, 'Enter basement ramp; slot #3 marked STHAVYA.', 'COVERED', 4.80, 2.30, 4500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000007', '30000000-0000-4000-8000-000000000007', 'Gol Bazaar Easy Access Bay', 'Skip crowded bazaar streets — safe open bay just outside Gol Bazaar lane.', '11, Sadar Bazaar Link Rd, Raipur', 'Gol Bazaar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6305, 21.2408), 4326)::extensions.geography, 'Ring bell near green shutter; caretaker guides in.', 'OPEN', 4.60, 2.20, 3000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000008', '30000000-0000-4000-8000-000000000008', 'Pandri Cloth Market Bay', 'Shaded parking slot ideal for shoppers heading to Pandri Wholesale Market.', 'Plot 19, Pandri Main Lane, Raipur', 'Pandri, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6512, 21.2584), 4326)::extensions.geography, 'Reverse into covered shed next to staircase.', 'COVERED', 5.30, 2.55, 3500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000009', '30000000-0000-4000-8000-000000000009', 'Malviya Road Budget Spot', 'Affordable open slot near Malviya Road electronics & jewellery shops.', 'Shop Backyard 4, Malviya Road, Raipur', 'Malviya Road, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6352, 21.2392), 4326)::extensions.geography, 'Side alley behind bank ATM; park straight.', 'OPEN', 4.50, 2.20, 1500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000010', '30000000-0000-4000-8000-000000000010', 'Shastri Market Stilt Bay', 'Cool stilt-floor parking protecting cars from harsh afternoon sun.', 'Flat G1, Byron Bazaar Crossing, Raipur', 'Byron Bazaar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6442, 21.2421), 4326)::extensions.geography, 'Drive straight under building arch to spot G1.', 'COVERED', 5.00, 2.50, 2500, 60, now(), 'APPROVED', true, false),

  -- Malls & Hangouts
  ('40000000-0000-4000-8000-000000000011', '30000000-0000-4000-8000-000000000011', 'Magneto Mall Side Villa Bay', 'Avoid mall queue! Private covered SUV bay 250m from Magneto The Mall.', 'Villa 7, Labhandih Enclave, Raipur', 'Labhandih / GE Road, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6828, 21.2426), 4326)::extensions.geography, 'Security opens boom barrier on booking ref.', 'COVERED', 5.80, 2.80, 5000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000012', '30000000-0000-4000-8000-000000000012', 'Telibandha Marine Drive Spot', 'Evening stroll parking steps away from Telibandha Lake / Marine Drive.', 'House 31, Telibandha Main Rd, Raipur', 'Telibandha, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6625, 21.2398), 4326)::extensions.geography, 'Enter white gate facing lake park.', 'OPEN', 5.10, 2.45, 4000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000013', '30000000-0000-4000-8000-000000000013', 'Ambuja Mall Nearby Porch', 'Spacious shaded porch 400m from Ambuja City Centre Mall, Vidhan Sabha Rd.', 'D-12, Mowa Housing Lane, Raipur', 'Mowa / Vidhan Sabha Rd, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6694, 21.2721), 4326)::extensions.geography, 'Call host 2 mins before arrival for gate lock.', 'COVERED', 5.40, 2.60, 3500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000014', '30000000-0000-4000-8000-000000000014', 'Colors Mall Courtyard Bay', 'Secure residential courtyard near Colors Mall, Pachpedi Naka.', 'Plot 6, Dhamtari Rd Side Lane, Raipur', 'Colors Mall Area, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6531, 21.2202), 4326)::extensions.geography, 'Park along left compound wall inside gate.', 'OPEN', 5.00, 2.40, 3000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000015', '30000000-0000-4000-8000-000000000015', 'City Mall 36 Easy Bay', 'Wide SUV-friendly covered spot off GE Road near City Mall 36.', '24, Avanti Vihar Sector 2, Raipur', 'Avanti Vihar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6698, 21.2368), 4326)::extensions.geography, 'Corner house with solar roof; use right bay.', 'COVERED', 5.60, 2.75, 4500, 60, now(), 'APPROVED', true, false),

  -- Transit & Residential Hubs
  ('40000000-0000-4000-8000-000000000016', '30000000-0000-4000-8000-000000000016', 'Raipur Junction Express Bay', 'Overnight-safe covered parking 400m from Raipur Railway Station Platform 1.', '9, Station Road Colony, Raipur', 'Raipur Junction, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6299, 21.2569), 4326)::extensions.geography, 'Watchman available 24x7; show booking QR.', 'COVERED', 5.20, 2.50, 6000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000017', '30000000-0000-4000-8000-000000000017', 'Shankar Nagar Gated Spot', 'Peaceful tree-lined home bay in prime Shankar Nagar near cafes & clinics.', 'Sector 3, B-18, Shankar Nagar, Raipur', 'Shankar Nagar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6611, 21.2512), 4326)::extensions.geography, 'Gate unlocked automatically upon confirmation.', 'COVERED', 5.30, 2.60, 3500, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000018', '30000000-0000-4000-8000-000000000018', 'Devendra Nagar Office Bay', 'Easy weekday parking near Devendra Nagar offices and coaching centres.', 'Sector 2, Plot 41, Devendra Nagar, Raipur', 'Devendra Nagar, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6448, 21.2589), 4326)::extensions.geography, 'Open gravel front yard; park parallel to wall.', 'OPEN', 4.90, 2.35, 2000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000019', '30000000-0000-4000-8000-000000000019', 'ISBT Bhatagaon Safe Yard', 'Gated yard close to New Inter-State Bus Terminal (ISBT), Bhatagaon.', 'Plot 15, Bhatagaon Chowk, Raipur', 'Bhatagaon / ISBT, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6132, 21.2135), 4326)::extensions.geography, 'Park next to office cabin; CCTV active.', 'OPEN', 5.50, 2.70, 2000, 60, now(), 'APPROVED', true, false),
  ('40000000-0000-4000-8000-000000000020', '30000000-0000-4000-8000-000000000020', 'Fafadih Chowk Covered Spot', 'Covered ground-floor bay near Fafadih Chowk & Railway Crossing.', 'Lane 1, Near Fafadih Petrol Pump, Raipur', 'Fafadih, Raipur', extensions.st_setsrid(extensions.st_makepoint(81.6378, 21.2598), 4326)::extensions.geography, 'Enter rolling shutter gate on left.', 'COVERED', 5.00, 2.45, 2500, 60, now(), 'APPROVED', true, false)
on conflict (id) do nothing;

-- Vehicle compatibility for all 20 listings
insert into public.listing_vehicle_types (listing_id, vehicle_type)
select id, v.vt
from public.parking_listings
cross join (values ('TWO_WHEELER'), ('HATCHBACK'), ('SEDAN')) as v(vt)
where id::text like '40000000-0000-4000-8000-%'
on conflict (listing_id, vehicle_type) do nothing;

-- Add SUV compatibility to larger bays (width >= 2.5m)
insert into public.listing_vehicle_types (listing_id, vehicle_type)
select id, 'SUV'
from public.parking_listings
where id::text like '40000000-0000-4000-8000-%'
  and width_m >= 2.50
on conflict (listing_id, vehicle_type) do nothing;

-- Operating hours: Mon-Sun 06:00 - 23:00 for all 20 listings
insert into public.listing_hours (listing_id, weekday, opens_at, closes_at)
select id, d.day, '06:00'::time, '23:00'::time
from public.parking_listings
cross join generate_series(1, 7) as d(day)
where id::text like '40000000-0000-4000-8000-%'
on conflict (listing_id, weekday) do nothing;
