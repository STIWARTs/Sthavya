begin;

select plan(4);

select has_table('public', 'listing_reports', 'listing_reports table exists');

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
(
  '00000000-0000-0000-0000-000000000000',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  'authenticated', 'authenticated', 'm13-owner@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M13 Owner","account_type":"OWNER"}'::jsonb,
  now(), now()
),
(
  '00000000-0000-0000-0000-000000000000',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
  'authenticated', 'authenticated', 'm13-admin@example.test', 'synthetic', now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{"full_name":"DEMO M13 Admin","account_type":"DRIVER"}'::jsonb,
  now(), now()
);

update public.profiles set account_type = 'ADMIN' where id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

create temp table m13_fixture as
select
  (public.save_owner_listing_draft(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    null,
    '{"title":"DEMO M13 Bay"}'::jsonb
  ) ->> 'id')::uuid as listing_id;

create temp table m13_report as
select
  (public.create_listing_report(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    (select listing_id from m13_fixture),
    'Incorrect opening hours'
  ) ->> 'id')::uuid as report_id;

select is(
  (public.get_admin_overview('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') ->> 'reports_open')::integer,
  1,
  'overview counts open reports'
);

select ok(
  (
    select (public.resolve_admin_report(
      'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
      report_id,
      'Confirmed and updated with owner'
    )) @> '{"status":"RESOLVED"}'::jsonb
    from m13_report
  ),
  'admin resolves open report with note'
);

select is(
  (public.get_admin_overview('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') ->> 'reports_open')::integer,
  0,
  'resolved report decrements open count'
);

select * from finish();
rollback;
