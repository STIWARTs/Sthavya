create table public.listing_reports (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.parking_listings(id) on delete restrict,
  reporter_id uuid not null references public.profiles(id) on delete restrict,
  reason text not null check (pg_catalog.btrim(reason) <> ''),
  status text not null default 'OPEN' check (status in ('OPEN', 'RESOLVED')),
  resolution_note text,
  resolved_at timestamptz,
  created_at timestamptz not null default pg_catalog.now()
);

create index listing_reports_status_created_idx
  on public.listing_reports (status, created_at desc);

alter table public.listing_reports enable row level security;
revoke all on table public.listing_reports from anon, authenticated;

create or replace function public.create_listing_report(
  p_reporter_id uuid,
  p_listing_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_reason text := pg_catalog.btrim(coalesce(p_reason, ''));
  v_report public.listing_reports%rowtype;
begin
  if v_reason = '' then
    raise exception using errcode = 'P0001', message = 'REPORT_REASON_REQUIRED';
  end if;

  if not exists (select 1 from public.parking_listings where id = p_listing_id) then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  insert into public.listing_reports (listing_id, reporter_id, reason)
  values (p_listing_id, p_reporter_id, v_reason)
  returning * into v_report;

  return jsonb_build_object(
    'id', v_report.id,
    'listing_id', v_report.listing_id,
    'reporter_id', v_report.reporter_id,
    'reason', v_report.reason,
    'status', v_report.status,
    'created_at', v_report.created_at
  );
end;
$$;

create or replace function public.resolve_admin_report(
  p_admin_id uuid,
  p_report_id uuid,
  p_resolution_note text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_note text := pg_catalog.btrim(coalesce(p_resolution_note, ''));
  v_report public.listing_reports%rowtype;
begin
  perform private.assert_admin(p_admin_id);

  if v_note = '' then
    raise exception using errcode = 'P0001', message = 'RESOLUTION_NOTE_REQUIRED';
  end if;

  select * into v_report
  from public.listing_reports
  where id = p_report_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'REPORT_NOT_FOUND';
  end if;

  update public.listing_reports
  set status = 'RESOLVED',
      resolution_note = v_note,
      resolved_at = pg_catalog.now()
  where id = p_report_id
  returning * into v_report;

  insert into public.admin_audit_logs (admin_id, action, entity_type, entity_id, details)
  values (
    p_admin_id,
    'REPORT_RESOLVED',
    'listing_report',
    p_report_id,
    jsonb_build_object('resolution_note', v_note)
  );

  return jsonb_build_object(
    'id', v_report.id,
    'listing_id', v_report.listing_id,
    'reporter_id', v_report.reporter_id,
    'reason', v_report.reason,
    'status', v_report.status,
    'resolution_note', v_report.resolution_note,
    'resolved_at', v_report.resolved_at,
    'created_at', v_report.created_at
  );
end;
$$;

create or replace function public.list_admin_reports(
  p_admin_id uuid,
  p_status text default null,
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin(p_admin_id);

  if p_status is not null and p_status not in ('OPEN', 'RESOLVED') then
    raise exception using errcode = 'P0001', message = 'INVALID_STATUS_FILTER';
  end if;

  return query
    select jsonb_build_object(
      'id', r.id,
      'listing_id', r.listing_id,
      'listing_title', l.title,
      'reporter_id', r.reporter_id,
      'reason', r.reason,
      'status', r.status,
      'resolution_note', r.resolution_note,
      'resolved_at', r.resolved_at,
      'created_at', r.created_at
    )
    from public.listing_reports as r
    join public.parking_listings as l on l.id = r.listing_id
    where (p_status is null or r.status = p_status)
    order by r.created_at desc, r.id
    limit p_limit
    offset p_offset;
end;
$$;

create or replace function public.get_admin_overview(p_admin_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin(p_admin_id);

  return jsonb_build_object(
    'accounts_total', (select count(*) from public.profiles),
    'listings_pending', (select count(*) from public.parking_listings where status = 'PENDING'),
    'listings_approved', (select count(*) from public.parking_listings where status = 'APPROVED'),
    'bookings_total', (select count(*) from public.bookings),
    'bookings_cancelled', (select count(*) from public.bookings where status = 'CANCELLED'),
    'reports_open', (select count(*) from public.listing_reports where status = 'OPEN')
  );
end;
$$;

create or replace function public.list_admin_bookings(
  p_admin_id uuid,
  p_limit integer default 20,
  p_offset integer default 0
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin(p_admin_id);

  return query
    select private.booking_json(b.id, false)
    from public.bookings as b
    order by b.created_at desc, b.id
    limit p_limit
    offset p_offset;
end;
$$;

revoke all on function public.create_listing_report(uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.resolve_admin_report(uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.list_admin_reports(uuid, text, integer, integer) from public, anon, authenticated;
revoke all on function public.get_admin_overview(uuid) from public, anon, authenticated;
revoke all on function public.list_admin_bookings(uuid, integer, integer) from public, anon, authenticated;

grant execute on function public.create_listing_report(uuid, uuid, text) to service_role;
grant execute on function public.resolve_admin_report(uuid, uuid, text) to service_role;
grant execute on function public.list_admin_reports(uuid, text, integer, integer) to service_role;
grant execute on function public.get_admin_overview(uuid) to service_role;
grant execute on function public.list_admin_bookings(uuid, integer, integer) to service_role;
