-- Allow authenticated drivers to read/sign ONLY bay PHOTOS (never documents)
-- belonging to APPROVED and active listings.
create or replace function private.is_public_listing_photo(p_object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (storage.foldername(p_object_name))[2] = 'photos'
    and exists (
      select 1
      from public.parking_listings as l
      where l.id::text = (storage.foldername(p_object_name))[1]
        and l.status = 'APPROVED'
        and l.is_active = true
    );
$$;

revoke all on function private.is_public_listing_photo(text) from public, anon;
grant execute on function private.is_public_listing_photo(text) to authenticated;

create policy listing_media_approved_photo_select
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'listing-media'
    and private.is_public_listing_photo(name)
  );
