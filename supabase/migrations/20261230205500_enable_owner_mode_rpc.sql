-- Allow signed-in DRIVER accounts to upgrade their profile to OWNER mode
-- so they can switch seamlessly between Driver and Owner views in the mobile app.
-- ADMIN accounts are never affected.

create or replace function public.enable_owner_mode()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_account_type text;
begin
  if v_uid is null then
    raise exception using errcode = 'P0001', message = 'AUTH_REQUIRED';
  end if;

  select p.account_type
  into v_account_type
  from public.profiles as p
  where p.id = v_uid
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;

  if v_account_type = 'DRIVER' then
    update public.profiles
    set account_type = 'OWNER',
        updated_at = pg_catalog.now()
    where id = v_uid;
    return 'OWNER';
  end if;

  return v_account_type;
end;
$$;

revoke all on function public.enable_owner_mode() from public, anon;
grant execute on function public.enable_owner_mode() to authenticated;
