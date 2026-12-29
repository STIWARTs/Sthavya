begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

select ok(
  exists (
    select 1
    from pg_trigger
    where tgrelid = 'auth.users'::regclass
      and tgname = 'on_auth_user_created'
      and not tgisinternal
  ),
  'auth user creation has a profile trigger'
);
select ok(
  (
    select prosecdef
    from pg_proc
    where oid = 'public.handle_new_auth_user()'::regprocedure
  ),
  'profile creation runs with the function owner privileges'
);
select ok(
  (select relrowsecurity from pg_class where oid = 'public.profiles'::regclass),
  'profiles row level security is enabled'
);
select ok(
  exists (
    select 1
    from pg_policy
    where polrelid = 'public.profiles'::regclass
      and polname = 'profiles_select_own'
  ),
  'profiles has an own-row read policy'
);
select ok(
  has_table_privilege('authenticated', 'public.profiles', 'SELECT'),
  'authenticated users can read profiles subject to row level security'
);
select ok(
  not has_table_privilege('anon', 'public.profiles', 'SELECT'),
  'anonymous clients cannot read profiles'
);
select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'INSERT'),
  'authenticated users cannot create profiles directly'
);
select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'UPDATE'),
  'authenticated users cannot change profile roles or names directly'
);
select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'DELETE'),
  'authenticated users cannot delete profiles directly'
);
select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'TRUNCATE'),
  'authenticated users cannot truncate profiles'
);

insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  (
    '10000000-0000-4000-8000-000000000003',
    'authenticated', 'authenticated', 'm04-driver@sthavya.invalid', '',
    now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"DEMO M04 Driver","account_type":"DRIVER"}'::jsonb,
    now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000004',
    'authenticated', 'authenticated', 'm04-owner@sthavya.invalid', '',
    now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"DEMO M04 Owner","account_type":"OWNER"}'::jsonb,
    now(), now()
  );

select is(
  (select account_type from public.profiles
   where id = '10000000-0000-4000-8000-000000000003'),
  'DRIVER',
  'driver signup creates a driver profile'
);
select is(
  (select full_name from public.profiles
   where id = '10000000-0000-4000-8000-000000000003'),
  'DEMO M04 Driver',
  'driver signup copies the validated display name'
);
select is(
  (select account_type from public.profiles
   where id = '10000000-0000-4000-8000-000000000004'),
  'OWNER',
  'owner signup creates an owner profile'
);
select is(
  (select full_name from public.profiles
   where id = '10000000-0000-4000-8000-000000000004'),
  'DEMO M04 Owner',
  'owner signup copies the validated display name'
);
select throws_ok(
  $$insert into auth.users (
      id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    )
    values (
      '10000000-0000-4000-8000-000000000005',
      'authenticated', 'authenticated', 'm04-admin@sthavya.invalid', '',
      now(), '{"provider":"email","providers":["email"]}'::jsonb,
      '{"full_name":"DEMO M04 Admin","account_type":"ADMIN"}'::jsonb,
      now(), now()
    )$$,
  'P0001',
  'SIGNUP_ACCOUNT_TYPE_NOT_ALLOWED',
  'public signup cannot create an admin profile'
);

set local role authenticated;
set local request.jwt.claim.sub = '10000000-0000-4000-8000-000000000003';
select is(
  (select count(*)::integer from public.profiles),
  1,
  'a driver can see only their own profile'
);
select is(
  (select id::text from public.profiles),
  '10000000-0000-4000-8000-000000000003',
  'the driver read policy returns the signed-in profile'
);
set local request.jwt.claim.sub = '10000000-0000-4000-8000-000000000004';
select is(
  (select count(*)::integer from public.profiles),
  1,
  'an owner can see only their own profile'
);
select is(
  (select id::text from public.profiles),
  '10000000-0000-4000-8000-000000000004',
  'the owner read policy returns the signed-in profile'
);
reset role;

select * from finish();
rollback;
