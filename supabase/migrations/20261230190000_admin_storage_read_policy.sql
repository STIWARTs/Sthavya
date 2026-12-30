-- Allow ADMIN accounts to read / sign URLs for all listing media (photos & documents)
create or replace function private.is_admin_user(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user_id is not null and exists (
    select 1
    from public.profiles as p
    where p.id = p_user_id
      and p.account_type = 'ADMIN'
  );
$$;

revoke all on function private.is_admin_user(uuid) from public, anon;
grant execute on function private.is_admin_user(uuid) to authenticated;

create policy listing_media_admin_select
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'listing-media'
    and private.is_admin_user(auth.uid())
  );
