create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_account_type text;
  v_full_name text;
begin
  v_account_type := coalesce(new.raw_user_meta_data ->> 'account_type', 'DRIVER');
  v_full_name := nullif(btrim(new.raw_user_meta_data ->> 'full_name'), '');

  if v_account_type not in ('DRIVER', 'OWNER') then
    raise exception using
      errcode = 'P0001',
      message = 'SIGNUP_ACCOUNT_TYPE_NOT_ALLOWED';
  end if;

  if v_full_name is null then
    raise exception using
      errcode = 'P0001',
      message = 'SIGNUP_FULL_NAME_REQUIRED';
  end if;

  insert into public.profiles (id, account_type, full_name)
  values (new.id, v_account_type, v_full_name);

  return new;
end;
$$;

revoke all on function public.handle_new_auth_user() from public, anon, authenticated;

create trigger on_auth_user_created
after insert on auth.users
for each row
execute function public.handle_new_auth_user();

create policy profiles_select_own
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id);

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
