create table public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.profiles(id) on delete restrict,
  action text not null check (pg_catalog.btrim(action) <> ''),
  entity_type text not null check (pg_catalog.btrim(entity_type) <> ''),
  entity_id uuid not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default pg_catalog.now()
);

create index admin_audit_logs_entity_idx
  on public.admin_audit_logs (entity_type, entity_id, created_at desc);

alter table public.admin_audit_logs enable row level security;
revoke all on table public.admin_audit_logs from anon, authenticated;

create or replace function private.assert_admin(p_admin_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_admin_id is null or not exists (
    select 1
    from public.profiles as p
    where p.id = p_admin_id
      and p.account_type = 'ADMIN'
  ) then
    raise exception using errcode = 'P0001', message = 'ADMIN_ACCOUNT_REQUIRED';
  end if;
end;
$$;

create or replace function private.admin_listing_json(p_listing_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select private.listing_draft_json(l.id) || jsonb_build_object(
    'is_active', l.is_active,
    'owner_name', p.full_name
  )
  from public.parking_listings as l
  join public.profiles as p on p.id = l.owner_id
  where l.id = p_listing_id;
$$;

create or replace function public.list_admin_listings(
  p_admin_id uuid,
  p_status text,
  p_limit integer,
  p_offset integer
)
returns setof jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin(p_admin_id);

  if p_limit is null or p_limit < 1 or p_limit > 101
     or p_offset is null or p_offset < 0 then
    raise exception using errcode = 'P0001', message = 'INVALID_PAGINATION';
  end if;

  if p_status is not null and p_status not in ('DRAFT', 'PENDING', 'APPROVED', 'REJECTED', 'SUSPENDED') then
    raise exception using errcode = 'P0001', message = 'INVALID_STATUS_FILTER';
  end if;

  return query
    select private.admin_listing_json(l.id)
    from public.parking_listings as l
    where (p_status is null or l.status = p_status)
    order by
      case when l.status = 'PENDING' then 0 else 1 end,
      l.updated_at desc,
      l.id
    limit p_limit
    offset p_offset;
end;
$$;

create or replace function public.get_admin_listing(
  p_admin_id uuid,
  p_listing_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.assert_admin(p_admin_id);

  if p_listing_id is null then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  return (
    select private.admin_listing_json(l.id)
    from public.parking_listings as l
    where l.id = p_listing_id
  );
end;
$$;

create or replace function public.review_admin_listing(
  p_admin_id uuid,
  p_listing_id uuid,
  p_decision text,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_reason text := pg_catalog.btrim(coalesce(p_reason, ''));
  v_next_status text;
  v_next_active boolean;
begin
  perform private.assert_admin(p_admin_id);

  if p_decision not in ('APPROVE', 'REJECT') then
    raise exception using errcode = 'P0001', message = 'INVALID_REVIEW_DECISION';
  end if;

  if v_reason = '' then
    raise exception using errcode = 'P0001', message = 'REVIEW_REASON_REQUIRED';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  if v_listing.status <> 'PENDING' then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  if p_decision = 'APPROVE' then
    v_next_status := 'APPROVED';
    v_next_active := true;
  else
    v_next_status := 'REJECTED';
    v_next_active := false;
  end if;

  update public.parking_listings
  set status = v_next_status,
      is_active = v_next_active,
      review_note = v_reason,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  insert into public.admin_audit_logs (admin_id, action, entity_type, entity_id, details)
  values (
    p_admin_id,
    case when p_decision = 'APPROVE' then 'LISTING_APPROVED' else 'LISTING_REJECTED' end,
    'parking_listing',
    p_listing_id,
    jsonb_build_object('reason', v_reason, 'previous_status', v_listing.status, 'new_status', v_next_status)
  );

  return private.admin_listing_json(p_listing_id);
end;
$$;

create or replace function public.review_admin_document(
  p_admin_id uuid,
  p_listing_id uuid,
  p_document_id uuid,
  p_decision text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_doc public.owner_documents%rowtype;
  v_status text;
begin
  perform private.assert_admin(p_admin_id);

  if p_decision not in ('ACCEPT', 'REJECT') then
    raise exception using errcode = 'P0001', message = 'INVALID_REVIEW_DECISION';
  end if;

  perform 1
  from public.parking_listings
  where id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  v_status := case when p_decision = 'ACCEPT' then 'ACCEPTED' else 'REJECTED' end;

  update public.owner_documents
  set review_status = v_status
  where id = p_document_id
    and listing_id = p_listing_id
  returning * into v_doc;

  if not found then
    raise exception using errcode = 'P0001', message = 'DOCUMENT_NOT_FOUND';
  end if;

  insert into public.admin_audit_logs (admin_id, action, entity_type, entity_id, details)
  values (
    p_admin_id,
    'DOCUMENT_REVIEWED',
    'owner_document',
    p_document_id,
    jsonb_build_object('listing_id', p_listing_id, 'review_status', v_status)
  );

  return jsonb_build_object(
    'id', v_doc.id,
    'listing_id', v_doc.listing_id,
    'storage_path', v_doc.storage_path,
    'document_type', v_doc.document_type,
    'review_status', v_doc.review_status,
    'created_at', v_doc.created_at
  );
end;
$$;

create or replace function public.suspend_admin_listing(
  p_admin_id uuid,
  p_listing_id uuid,
  p_reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.parking_listings%rowtype;
  v_reason text := pg_catalog.btrim(coalesce(p_reason, ''));
begin
  perform private.assert_admin(p_admin_id);

  if v_reason = '' then
    raise exception using errcode = 'P0001', message = 'REVIEW_REASON_REQUIRED';
  end if;

  select l.*
  into v_listing
  from public.parking_listings as l
  where l.id = p_listing_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'LISTING_NOT_FOUND';
  end if;

  if v_listing.status not in ('APPROVED', 'PENDING') then
    raise exception using errcode = 'P0001', message = 'INVALID_TRANSITION';
  end if;

  update public.parking_listings
  set status = 'SUSPENDED',
      is_active = false,
      review_note = v_reason,
      updated_at = pg_catalog.now()
  where id = p_listing_id;

  insert into public.admin_audit_logs (admin_id, action, entity_type, entity_id, details)
  values (
    p_admin_id,
    'LISTING_SUSPENDED',
    'parking_listing',
    p_listing_id,
    jsonb_build_object('reason', v_reason, 'previous_status', v_listing.status)
  );

  return private.admin_listing_json(p_listing_id);
end;
$$;

revoke all on function private.assert_admin(uuid) from public, anon, authenticated;
revoke all on function private.admin_listing_json(uuid) from public, anon, authenticated;
revoke all on function public.list_admin_listings(uuid, text, integer, integer) from public, anon, authenticated;
revoke all on function public.get_admin_listing(uuid, uuid) from public, anon, authenticated;
revoke all on function public.review_admin_listing(uuid, uuid, text, text) from public, anon, authenticated;
revoke all on function public.review_admin_document(uuid, uuid, uuid, text) from public, anon, authenticated;
revoke all on function public.suspend_admin_listing(uuid, uuid, text) from public, anon, authenticated;

grant execute on function public.list_admin_listings(uuid, text, integer, integer) to service_role;
grant execute on function public.get_admin_listing(uuid, uuid) to service_role;
grant execute on function public.review_admin_listing(uuid, uuid, text, text) to service_role;
grant execute on function public.review_admin_document(uuid, uuid, uuid, text) to service_role;
grant execute on function public.suspend_admin_listing(uuid, uuid, text) to service_role;
