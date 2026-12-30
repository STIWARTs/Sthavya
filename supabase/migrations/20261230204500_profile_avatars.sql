-- Add random cartoon avatar assignment for all existing and newly created profiles.

alter table public.profiles
  add column if not exists avatar_key text
    default ('avatar_' || lpad((floor(random() * 10)::int + 1)::text, 2, '0'));

-- Backfill all existing profiles with a random avatar from avatar_01..avatar_10.
update public.profiles
set avatar_key = 'avatar_' || lpad((floor(random() * 10)::int + 1)::text, 2, '0')
where avatar_key is null;

alter table public.profiles
  alter column avatar_key set not null;

alter table public.profiles
  drop constraint if exists profiles_avatar_key_check;

alter table public.profiles
  add constraint profiles_avatar_key_check
    check (avatar_key in (
      'avatar_01',
      'avatar_02',
      'avatar_03',
      'avatar_04',
      'avatar_05',
      'avatar_06',
      'avatar_07',
      'avatar_08',
      'avatar_09',
      'avatar_10'
    ));

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_account_type text;
  v_full_name text;
  v_avatar_key text;
begin
  v_account_type := coalesce(new.raw_user_meta_data ->> 'account_type', 'DRIVER');
  v_full_name := nullif(btrim(new.raw_user_meta_data ->> 'full_name'), '');
  v_avatar_key := 'avatar_' || lpad((floor(random() * 10)::int + 1)::text, 2, '0');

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

  insert into public.profiles (id, account_type, full_name, avatar_key)
  values (new.id, v_account_type, v_full_name, v_avatar_key);

  return new;
end;
$$;

revoke all on function public.handle_new_auth_user() from public, anon, authenticated;

-- Also expose driver_avatar_key in owner booking responses.
create or replace function private.owner_booking_json(
  p_booking_id uuid
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select private.booking_json(b.id, false)
    || jsonb_build_object(
      'driver_name', p.full_name,
      'driver_phone', p.contact_phone,
      'driver_email', u.email,
      'driver_avatar_key', p.avatar_key
    )
  from public.bookings as b
  join public.profiles as p on p.id = b.driver_id
  left join auth.users as u on u.id = b.driver_id
  where b.id = p_booking_id;
$$;

revoke all on function private.owner_booking_json(uuid) from public, anon, authenticated;
