create table public.listing_photos (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.parking_listings(id) on delete cascade,
  storage_path text not null unique check (pg_catalog.btrim(storage_path) <> ''),
  display_order integer not null check (display_order between 1 and 5),
  created_at timestamptz not null default pg_catalog.now(),
  constraint listing_photos_listing_order_unique unique (listing_id, display_order)
);

create index listing_photos_listing_id_idx
  on public.listing_photos (listing_id, display_order);

create table public.owner_documents (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.parking_listings(id) on delete cascade,
  storage_path text not null unique check (pg_catalog.btrim(storage_path) <> ''),
  document_type text not null check (document_type in ('AUTHORITY', 'OWNERSHIP', 'OTHER')),
  review_status text not null default 'PENDING' check (review_status in ('PENDING', 'ACCEPTED', 'REJECTED')),
  created_at timestamptz not null default pg_catalog.now()
);

create index owner_documents_listing_id_idx
  on public.owner_documents (listing_id, created_at, id);

alter table public.listing_photos enable row level security;
alter table public.owner_documents enable row level security;

revoke all on table public.listing_photos from anon, authenticated;
revoke all on table public.owner_documents from anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-media',
  'listing-media',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create or replace function private.can_access_listing_media(
  p_object_name text,
  p_user_id uuid,
  p_require_editable boolean default false
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user_id is not null and exists (
    select 1
    from public.parking_listings as l
    where l.id::text = (storage.foldername(p_object_name))[1]
      and l.owner_id = p_user_id
      and (not p_require_editable or l.status in ('DRAFT', 'REJECTED'))
  );
$$;

revoke all on function private.can_access_listing_media(text, uuid, boolean) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.can_access_listing_media(text, uuid, boolean) to authenticated;

create policy listing_media_owner_insert
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'listing-media'
    and private.can_access_listing_media(name, auth.uid(), true)
  );

create policy listing_media_owner_select
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'listing-media'
    and private.can_access_listing_media(name, auth.uid(), false)
  );

create policy listing_media_owner_delete
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'listing-media'
    and private.can_access_listing_media(name, auth.uid(), true)
  );

create or replace function private.listing_draft_json(p_listing_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', l.id,
    'owner_id', l.owner_id,
    'title', l.title,
    'description', l.description,
    'address_private', l.address_private,
    'locality', l.locality,
    'latitude', extensions.st_y(l.location::extensions.geometry),
    'longitude', extensions.st_x(l.location::extensions.geometry),
    'access_instructions', l.access_instructions,
    'parking_type', l.parking_type,
    'length_m', l.length_m,
    'width_m', l.width_m,
    'hourly_rate_paise', l.hourly_rate_paise,
    'minimum_minutes', l.minimum_minutes,
    'time_zone', l.time_zone,
    'authority_declared_at', l.authority_declared_at,
    'status', l.status,
    'review_note', l.review_note,
    'is_demo', l.is_demo,
    'created_at', l.created_at,
    'updated_at', l.updated_at,
    'vehicle_types', coalesce(
      (
        select jsonb_agg(v.vehicle_type order by v.vehicle_type)
        from public.listing_vehicle_types as v
        where v.listing_id = l.id
      ),
      '[]'::jsonb
    ),
    'hours', coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'weekday', h.weekday,
            'opens_at', pg_catalog.to_char(h.opens_at, 'HH24:MI'),
            'closes_at', pg_catalog.to_char(h.closes_at, 'HH24:MI')
          )
          order by h.weekday
        )
        from public.listing_hours as h
        where h.listing_id = l.id
      ),
      '[]'::jsonb
    ),
    'photos', coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'id', p.id,
            'listing_id', p.listing_id,
            'storage_path', p.storage_path,
            'display_order', p.display_order,
            'created_at', p.created_at
          )
          order by p.display_order, p.id
        )
        from public.listing_photos as p
        where p.listing_id = l.id
      ),
      '[]'::jsonb
    ),
    'documents', coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'id', d.id,
            'listing_id', d.listing_id,
            'storage_path', d.storage_path,
            'document_type', d.document_type,
            'review_status', d.review_status,
            'created_at', d.created_at
          )
          order by d.created_at, d.id
        )
        from public.owner_documents as d
        where d.listing_id = l.id
      ),
      '[]'::jsonb
    )
  )
  from public.parking_listings as l
  where l.id = p_listing_id;
$$;

create or replace function private.assert_editable_owner_listing(
  p_owner_id uuid,
  p_listing_id uuid
)
returns public.parking_listings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
begin
  perform private.assert_listing_owner(p_owner_id);

  if p_listing_id is null then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
    and l.owner_id = p_owner_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  if v_listing.status not in ('DRAFT', 'REJECTED') then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_EDITABLE';
  end if;

  return v_listing;
end;
$$;

create or replace function public.add_owner_listing_photo(
  p_owner_id uuid,
  p_listing_id uuid,
  p_storage_path text,
  p_display_order integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_path text := pg_catalog.btrim(coalesce(p_storage_path, ''));
  v_count integer;
  v_photo public.listing_photos%rowtype;
begin
  v_listing := private.assert_editable_owner_listing(p_owner_id, p_listing_id);

  if v_path = '' or v_path not like (p_listing_id::text || '/%') or pg_catalog.strpos(v_path, '..') > 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_STORAGE_PATH';
  end if;

  if p_display_order is null or p_display_order < 1 or p_display_order > 5 then
    raise exception using errcode = 'P0001', message = 'INVALID_PHOTO';
  end if;

  select count(*)
  into v_count
  from public.listing_photos as p
  where p.listing_id = p_listing_id;

  if v_count >= 5 then
    raise exception using errcode = 'P0001', message = 'PHOTO_LIMIT_EXCEEDED';
  end if;

  insert into public.listing_photos (listing_id, storage_path, display_order)
  values (p_listing_id, v_path, p_display_order)
  returning * into v_photo;

  update public.parking_listings
  set status = 'DRAFT',
      review_note = case when v_listing.status = 'REJECTED' then null else review_note end,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  return jsonb_build_object(
    'id', v_photo.id,
    'listing_id', v_photo.listing_id,
    'storage_path', v_photo.storage_path,
    'display_order', v_photo.display_order,
    'created_at', v_photo.created_at
  );
end;
$$;

create or replace function public.delete_owner_listing_photo(
  p_owner_id uuid,
  p_listing_id uuid,
  p_photo_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_photo public.listing_photos%rowtype;
begin
  v_listing := private.assert_editable_owner_listing(p_owner_id, p_listing_id);

  delete from public.listing_photos as p
  where p.id = p_photo_id
    and p.listing_id = p_listing_id
  returning * into v_photo;

  if not found then
    raise exception using errcode = 'P0001', message = 'PHOTO_NOT_FOUND';
  end if;

  update public.parking_listings
  set status = 'DRAFT',
      review_note = case when v_listing.status = 'REJECTED' then null else review_note end,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  return jsonb_build_object(
    'id', v_photo.id,
    'listing_id', v_photo.listing_id,
    'storage_path', v_photo.storage_path
  );
end;
$$;

create or replace function public.add_owner_listing_document(
  p_owner_id uuid,
  p_listing_id uuid,
  p_storage_path text,
  p_document_type text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_path text := pg_catalog.btrim(coalesce(p_storage_path, ''));
  v_document public.owner_documents%rowtype;
begin
  v_listing := private.assert_editable_owner_listing(p_owner_id, p_listing_id);

  if v_path = '' or v_path not like (p_listing_id::text || '/%') or pg_catalog.strpos(v_path, '..') > 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_STORAGE_PATH';
  end if;

  if p_document_type is null or p_document_type not in ('AUTHORITY', 'OWNERSHIP', 'OTHER') then
    raise exception using errcode = 'P0001', message = 'INVALID_DOCUMENT';
  end if;

  insert into public.owner_documents (listing_id, storage_path, document_type)
  values (p_listing_id, v_path, p_document_type)
  returning * into v_document;

  update public.parking_listings
  set status = 'DRAFT',
      review_note = case when v_listing.status = 'REJECTED' then null else review_note end,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  return jsonb_build_object(
    'id', v_document.id,
    'listing_id', v_document.listing_id,
    'storage_path', v_document.storage_path,
    'document_type', v_document.document_type,
    'review_status', v_document.review_status,
    'created_at', v_document.created_at
  );
end;
$$;

create or replace function public.delete_owner_listing_document(
  p_owner_id uuid,
  p_listing_id uuid,
  p_document_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_document public.owner_documents%rowtype;
begin
  v_listing := private.assert_editable_owner_listing(p_owner_id, p_listing_id);

  delete from public.owner_documents as d
  where d.id = p_document_id
    and d.listing_id = p_listing_id
  returning * into v_document;

  if not found then
    raise exception using errcode = 'P0001', message = 'DOCUMENT_NOT_FOUND';
  end if;

  update public.parking_listings
  set status = 'DRAFT',
      review_note = case when v_listing.status = 'REJECTED' then null else review_note end,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  return jsonb_build_object(
    'id', v_document.id,
    'listing_id', v_document.listing_id,
    'storage_path', v_document.storage_path
  );
end;
$$;

create or replace function public.submit_owner_listing(
  p_owner_id uuid,
  p_listing_id uuid,
  p_authority_declared boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_vehicle_count integer;
  v_hours_count integer;
  v_photo_count integer;
begin
  v_listing := private.assert_editable_owner_listing(p_owner_id, p_listing_id);

  if p_authority_declared is distinct from true then
    raise exception using errcode = 'P0001', message = 'AUTHORITY_REQUIRED';
  end if;

  if v_listing.title is null
     or v_listing.description is null
     or v_listing.address_private is null
     or v_listing.locality is null
     or v_listing.location is null
     or v_listing.access_instructions is null
     or v_listing.parking_type is null
     or v_listing.length_m is null
     or v_listing.width_m is null
     or v_listing.hourly_rate_paise is null
     or v_listing.minimum_minutes is null
     or v_listing.time_zone is null then
    raise exception using errcode = 'P0001', message = 'LISTING_INCOMPLETE';
  end if;

  select count(*) into v_vehicle_count
  from public.listing_vehicle_types
  where listing_id = p_listing_id;

  select count(*) into v_hours_count
  from public.listing_hours
  where listing_id = p_listing_id;

  select count(*) into v_photo_count
  from public.listing_photos
  where listing_id = p_listing_id;

  if v_vehicle_count < 1 or v_hours_count < 1 or v_photo_count < 1 then
    raise exception using errcode = 'P0001', message = 'LISTING_INCOMPLETE';
  end if;

  if v_photo_count > 5 then
    raise exception using errcode = 'P0001', message = 'PHOTO_LIMIT_EXCEEDED';
  end if;

  update public.parking_listings
  set status = 'PENDING',
      is_active = false,
      authority_declared_at = pg_catalog.now(),
      review_note = null,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  return private.listing_draft_json(p_listing_id);
end;
$$;

revoke all on function private.assert_editable_owner_listing(uuid, uuid) from public, anon, authenticated;
revoke all on function public.add_owner_listing_photo(uuid, uuid, text, integer) from public, anon, authenticated;
revoke all on function public.delete_owner_listing_photo(uuid, uuid, uuid) from public, anon, authenticated;
revoke all on function public.add_owner_listing_document(uuid, uuid, text, text) from public, anon, authenticated;
revoke all on function public.delete_owner_listing_document(uuid, uuid, uuid) from public, anon, authenticated;
revoke all on function public.submit_owner_listing(uuid, uuid, boolean) from public, anon, authenticated;

grant execute on function public.add_owner_listing_photo(uuid, uuid, text, integer) to service_role;
grant execute on function public.delete_owner_listing_photo(uuid, uuid, uuid) to service_role;
grant execute on function public.add_owner_listing_document(uuid, uuid, text, text) to service_role;
grant execute on function public.delete_owner_listing_document(uuid, uuid, uuid) to service_role;
grant execute on function public.submit_owner_listing(uuid, uuid, boolean) to service_role;
