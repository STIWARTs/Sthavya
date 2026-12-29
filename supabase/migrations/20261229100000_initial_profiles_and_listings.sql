create schema if not exists extensions;

create extension if not exists postgis with schema extensions;
create extension if not exists btree_gist with schema extensions;

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  account_type text not null
    check (account_type in ('DRIVER', 'OWNER', 'ADMIN')),
  full_name text not null check (length(btrim(full_name)) > 0),
  contact_phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.parking_listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null
    references public.profiles (id) on delete restrict,
  title text,
  description text,
  address_private text,
  locality text,
  location extensions.geography(Point, 4326),
  access_instructions text,
  parking_type text
    check (parking_type is null or parking_type in ('OPEN', 'COVERED')),
  length_m numeric(5, 2)
    check (length_m is null or length_m > 0),
  width_m numeric(5, 2)
    check (width_m is null or width_m > 0),
  hourly_rate_paise bigint
    check (hourly_rate_paise is null or hourly_rate_paise > 0),
  minimum_minutes integer not null default 60
    check (minimum_minutes >= 60),
  time_zone text not null default 'Asia/Kolkata'
    check (length(btrim(time_zone)) > 0),
  authority_declared_at timestamptz,
  status text not null default 'DRAFT'
    check (status in ('DRAFT', 'PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED')),
  is_active boolean not null default false,
  review_note text,
  is_demo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index parking_listings_owner_id_status_idx
  on public.parking_listings (owner_id, status);

create index parking_listings_location_gist_idx
  on public.parking_listings using gist (location);

create table public.listing_vehicle_types (
  listing_id uuid not null
    references public.parking_listings (id) on delete cascade,
  vehicle_type text not null
    check (vehicle_type in ('TWO_WHEELER', 'HATCHBACK', 'SEDAN', 'SUV')),
  primary key (listing_id, vehicle_type)
);

create table public.listing_hours (
  listing_id uuid not null
    references public.parking_listings (id) on delete cascade,
  weekday smallint not null check (weekday between 1 and 7),
  opens_at time not null,
  closes_at time not null,
  primary key (listing_id, weekday),
  check (closes_at > opens_at)
);

alter table public.profiles enable row level security;
alter table public.parking_listings enable row level security;
alter table public.listing_vehicle_types enable row level security;
alter table public.listing_hours enable row level security;
