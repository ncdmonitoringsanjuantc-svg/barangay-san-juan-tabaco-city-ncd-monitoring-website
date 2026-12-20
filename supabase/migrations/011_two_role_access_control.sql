insert into public.activity_logs(
  user_id, affected_user_id, action, module, description, previous_value, new_value
)
select
  null,
  p.id,
  'role_changed',
  'user_management',
  'Migrated legacy role to inactive Barangay Nurse pending administrator review',
  jsonb_build_object('role', r.role::text, 'account_status', p.account_status),
  jsonb_build_object('role', 'barangay_nurse', 'account_status', 'inactive')
from public.profiles p
left join public.user_roles r on r.user_id = p.id
where coalesce(r.role::text, p.role::text) not in ('administrator', 'barangay_nurse');

drop trigger if exists user_roles_sync_profile on public.user_roles;
drop trigger if exists profiles_create_default_role on public.profiles;
drop function if exists public.sync_profile_role();
drop function if exists public.create_default_user_role();
drop function public.admin_apply_user_record(
  uuid, uuid, text, text, text, text, text, public.app_role,
  public.account_status, bigint[], boolean
);

update public.profiles p
set role = 'barangay_nurse',
    account_status = 'inactive',
    is_active = false,
    updated_at = now()
from public.user_roles r
where r.user_id = p.id
  and r.role::text not in ('administrator', 'barangay_nurse');

update public.user_roles
set role = 'barangay_nurse'
where role::text not in ('administrator', 'barangay_nurse');

update public.profiles p
set role = r.role,
    updated_at = now()
from public.user_roles r
where r.user_id = p.id
  and p.role::text is distinct from r.role::text;

update public.profiles p
set role = 'barangay_nurse',
    account_status = 'inactive',
    is_active = false,
    updated_at = now()
where p.role::text not in ('administrator', 'barangay_nurse')
  and not exists (select 1 from public.user_roles r where r.user_id = p.id);

insert into public.user_roles(user_id, role)
select p.id, p.role
from public.profiles p
where not exists (select 1 from public.user_roles r where r.user_id = p.id);

create type public.app_role_two as enum ('administrator', 'barangay_nurse');

alter table public.profiles alter column role drop default;
alter table public.profiles
  alter column role type public.app_role_two using role::text::public.app_role_two;
alter table public.user_roles
  alter column role type public.app_role_two using role::text::public.app_role_two;

drop type public.app_role;
alter type public.app_role_two rename to app_role;
alter table public.profiles alter column role set default 'barangay_nurse';

create or replace function public.current_role()
returns text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select r.role::text
  from public.user_roles r
  join public.profiles p on p.id = r.user_id
  where r.user_id = auth.uid()
    and p.is_active
    and p.account_status = 'active'
$$;

create or replace function public.is_administrator()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(public.current_role() = 'administrator', false)
$$;

create or replace function public.has_area_access(area bigint)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(
    public.current_role() = 'administrator'
    or (
      public.current_role() = 'barangay_nurse'
      and exists (
        select 1
        from public.user_zone_assignments a
        where a.user_id = auth.uid() and a.area_id = has_area_access.area
      )
    ),
    false
  )
$$;

create or replace function public.sync_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.profiles
  set role = new.role, updated_at = now()
  where id = new.user_id and role is distinct from new.role;
  return new;
end;
$$;

create trigger user_roles_sync_profile
after insert or update of role on public.user_roles
for each row execute function public.sync_profile_role();

create or replace function public.create_default_user_role()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.user_roles(user_id, role)
  values (new.id, new.role)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create trigger profiles_create_default_role
after insert on public.profiles
for each row execute function public.create_default_user_role();

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.profiles(id, full_name, email, role, account_status, is_active)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'New Staff Member'),
    new.email,
    'barangay_nurse',
    'inactive',
    false
  )
  on conflict (id) do update set email = excluded.email;
  insert into public.user_settings(user_id) values (new.id) on conflict do nothing;
  return new;
end;
$$;

create or replace function public.admin_apply_user_record(
  p_actor_id uuid,
  p_target_user_id uuid,
  p_full_name text,
  p_phone text,
  p_department text,
  p_position text,
  p_avatar_url text,
  p_role public.app_role,
  p_account_status public.account_status,
  p_area_ids bigint[],
  p_is_invitation boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  previous_profile public.profiles%rowtype;
  previous_role public.app_role;
  previous_areas jsonb;
  new_areas jsonb;
  normalized_area_ids bigint[] := coalesce(p_area_ids, array[]::bigint[]);
  active_admin_count integer;
begin
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = p_actor_id
      and p.is_active
      and p.account_status = 'active'
      and r.role = 'administrator'
  ) then
    raise exception 'Administrator permission required';
  end if;

  perform p.id
  from public.profiles p
  join public.user_roles r on r.user_id = p.id
  where p.is_active and p.account_status = 'active' and r.role = 'administrator'
  order by p.id
  for update of p;

  if p_full_name is null or length(trim(p_full_name)) = 0 then
    raise exception 'Full name is required';
  end if;
  if p_role = 'barangay_nurse'
    and p_account_status = 'active'
    and cardinality(normalized_area_ids) = 0 then
    raise exception 'Active Barangay Nurses require at least one geographic zone';
  end if;
  if p_role = 'administrator' and cardinality(normalized_area_ids) > 0 then
    raise exception 'Administrator accounts do not use geographic zone assignments';
  end if;
  if exists (
    select 1
    from unnest(normalized_area_ids) requested(area_id)
    left join public.geographic_areas area on area.id = requested.area_id
    where area.id is null
  ) then
    raise exception 'One or more geographic zones are invalid';
  end if;

  select * into previous_profile
  from public.profiles
  where id = p_target_user_id
  for update;
  if not found then raise exception 'User profile not found'; end if;

  select role into previous_role
  from public.user_roles
  where user_id = p_target_user_id
  for update;
  if previous_role is null then raise exception 'User role not found'; end if;

  if p_actor_id = p_target_user_id
    and (
      previous_role is distinct from p_role
      or previous_profile.account_status is distinct from p_account_status
      or exists (
        select 1 from public.user_zone_assignments
        where user_id = p_target_user_id and not (area_id = any(normalized_area_ids))
      )
      or exists (
        select 1 from unnest(normalized_area_ids) requested(area_id)
        where not exists (
          select 1 from public.user_zone_assignments assigned
          where assigned.user_id = p_target_user_id and assigned.area_id = requested.area_id
        )
      )
    ) then
    raise exception 'You cannot change your own role, status, or geographic assignments';
  end if;

  if previous_role = 'administrator'
    and (p_account_status <> 'active' or p_role <> 'administrator') then
    select count(*) into active_admin_count
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id <> p_target_user_id
      and p.is_active
      and p.account_status = 'active'
      and r.role = 'administrator';
    if active_admin_count = 0 then
      raise exception 'The last active administrator cannot be deactivated or demoted';
    end if;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('id', area.id, 'name', area.name, 'code', area.code) order by area.name), '[]'::jsonb)
  into previous_areas
  from public.user_zone_assignments assigned
  join public.geographic_areas area on area.id = assigned.area_id
  where assigned.user_id = p_target_user_id;

  select coalesce(jsonb_agg(jsonb_build_object('id', area.id, 'name', area.name, 'code', area.code) order by area.name), '[]'::jsonb)
  into new_areas
  from public.geographic_areas area
  where area.id = any(normalized_area_ids);

  update public.profiles
  set full_name = trim(p_full_name),
      phone = nullif(trim(p_phone), ''),
      department = nullif(trim(p_department), ''),
      position = nullif(trim(p_position), ''),
      avatar_url = nullif(trim(p_avatar_url), ''),
      account_status = p_account_status,
      is_active = (p_account_status = 'active'),
      updated_at = now()
  where id = p_target_user_id;

  insert into public.user_roles(user_id, role, assigned_by, assigned_at)
  values (p_target_user_id, p_role, p_actor_id, now())
  on conflict (user_id) do update
  set role = excluded.role,
      assigned_by = case
        when user_roles.role is distinct from excluded.role or user_roles.assigned_by is null
        then excluded.assigned_by else user_roles.assigned_by
      end,
      assigned_at = case
        when user_roles.role is distinct from excluded.role or user_roles.assigned_by is null
        then excluded.assigned_at else user_roles.assigned_at
      end;

  delete from public.user_zone_assignments
  where user_id = p_target_user_id
    and not (area_id = any(normalized_area_ids));

  insert into public.user_zone_assignments(user_id, area_id, assigned_by)
  select p_target_user_id, requested.area_id, p_actor_id
  from (select distinct unnest(normalized_area_ids) as area_id) requested
  on conflict (user_id, area_id) do nothing;

  if previous_profile.full_name is distinct from trim(p_full_name)
    or previous_profile.phone is distinct from nullif(trim(p_phone), '')
    or previous_profile.department is distinct from nullif(trim(p_department), '')
    or previous_profile.position is distinct from nullif(trim(p_position), '')
    or previous_profile.avatar_url is distinct from nullif(trim(p_avatar_url), '') then
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, previous_value, new_value)
    values (
      p_actor_id, p_target_user_id, 'profile_updated', 'user_management',
      'Updated staff profile information',
      jsonb_build_object('full_name', previous_profile.full_name, 'phone', previous_profile.phone, 'department', previous_profile.department, 'position', previous_profile.position, 'avatar_url', previous_profile.avatar_url),
      jsonb_build_object('full_name', trim(p_full_name), 'phone', nullif(trim(p_phone), ''), 'department', nullif(trim(p_department), ''), 'position', nullif(trim(p_position), ''), 'avatar_url', nullif(trim(p_avatar_url), ''))
    );
  end if;

  if previous_role is distinct from p_role then
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, previous_value, new_value)
    values (p_actor_id, p_target_user_id, 'role_changed', 'user_management', 'Changed assigned system role',
      jsonb_build_object('role', previous_role), jsonb_build_object('role', p_role));
  end if;

  if previous_profile.account_status is distinct from p_account_status then
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, previous_value, new_value)
    values (p_actor_id, p_target_user_id, 'account_status_changed', 'user_management', 'Changed account status',
      jsonb_build_object('status', previous_profile.account_status), jsonb_build_object('status', p_account_status));
  end if;

  if previous_areas is distinct from new_areas then
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, previous_value, new_value)
    values (p_actor_id, p_target_user_id, 'zone_assignments_changed', 'user_management', 'Changed geographic zone assignments',
      previous_areas, new_areas);
  end if;

  if p_is_invitation then
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, new_value)
    values (p_actor_id, p_target_user_id, 'account_invited', 'user_management',
      'Sent a new staff account invitation',
      jsonb_build_object('role', p_role, 'account_status', p_account_status));
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, new_value)
    values (p_actor_id, p_target_user_id, 'role_assigned', 'user_management',
      'Assigned the initial system role',
      jsonb_build_object('role', p_role));
  end if;
end;
$$;

create or replace function public.admin_log_user_action(
  p_actor_id uuid,
  p_target_user_id uuid,
  p_action text,
  p_description text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if p_action not in ('invitation_resent', 'password_reset_requested', 'account_created', 'role_assigned') then
    raise exception 'Unsupported account activity action';
  end if;
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = p_actor_id and p.is_active
      and p.account_status = 'active' and r.role = 'administrator'
  ) then
    raise exception 'Administrator permission required';
  end if;
  insert into public.activity_logs(user_id, affected_user_id, action, module, description)
  values (p_actor_id, p_target_user_id, p_action, 'user_management', p_description);
end;
$$;

create or replace function public.admin_user_stats(p_actor_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = p_actor_id and p.is_active
      and p.account_status = 'active' and r.role = 'administrator'
  ) then
    raise exception 'Administrator permission required';
  end if;

  return jsonb_build_object(
    'total', (select count(*) from public.profiles),
    'byStatus', jsonb_build_object(
      'pending', (select count(*) from public.profiles where account_status = 'pending'),
      'active', (select count(*) from public.profiles where account_status = 'active'),
      'inactive', (select count(*) from public.profiles where account_status = 'inactive')
    ),
    'pendingInvitations', (
      select count(*)
      from public.profiles p
      join auth.users u on u.id = p.id
      where u.email_confirmed_at is null
    ),
    'byRole', jsonb_build_object(
      'administrator', (select count(*) from public.user_roles where role = 'administrator'),
      'barangay_nurse', (select count(*) from public.user_roles where role = 'barangay_nurse')
    )
  );
end;
$$;

revoke all on function public.admin_apply_user_record(uuid, uuid, text, text, text, text, text, public.app_role, public.account_status, bigint[], boolean) from public, anon, authenticated;
grant execute on function public.admin_apply_user_record(uuid, uuid, text, text, text, text, text, public.app_role, public.account_status, bigint[], boolean) to service_role;
revoke all on function public.admin_log_user_action(uuid, uuid, text, text) from public, anon, authenticated;
grant execute on function public.admin_log_user_action(uuid, uuid, text, text) to service_role;
revoke all on function public.admin_user_stats(uuid) from public, anon, authenticated;
grant execute on function public.admin_user_stats(uuid) to service_role;

drop policy if exists households_read on public.households;
drop policy if exists households_write on public.households;
drop policy if exists households_insert on public.households;
drop policy if exists households_update on public.households;
create policy households_read
  on public.households for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and public.has_area_access(area_id)
  );
create policy households_nurse_insert
  on public.households for insert to authenticated
  with check (
    public.current_role() = 'barangay_nurse'
    and public.has_area_access(area_id)
    and status <> 'archived'
    and created_by = auth.uid()
  );
create policy households_nurse_update
  on public.households for update to authenticated
  using (
    public.current_role() = 'barangay_nurse'
    and public.has_area_access(area_id)
  )
  with check (
    public.current_role() = 'barangay_nurse'
    and public.has_area_access(area_id)
  );

drop policy if exists records_read on public.ncd_records;
drop policy if exists records_write on public.ncd_records;
drop policy if exists records_insert on public.ncd_records;
drop policy if exists records_update on public.ncd_records;
create policy ncd_records_read
  on public.ncd_records for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  );
create policy ncd_records_nurse_insert
  on public.ncd_records for insert to authenticated
  with check (
    public.current_role() = 'barangay_nurse'
    and public.has_area_access((
      select h.area_id from public.households h where h.id = household_id
    ))
    and created_by = auth.uid()
    and submitted_by = auth.uid()
    and status <> 'archived'
    and reviewed_by is null
    and reviewed_at is null
  );
create policy ncd_records_nurse_update
  on public.ncd_records for update to authenticated
  using (
    public.current_role() = 'barangay_nurse'
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  )
  with check (
    public.current_role() = 'barangay_nurse'
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  );

drop policy if exists ncd_patient_registry_area_access on public.ncd_patient_registry;
create policy ncd_patient_registry_read
  on public.ncd_patient_registry for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and public.has_area_access(area_id)
  );
create policy ncd_patient_registry_nurse_insert
  on public.ncd_patient_registry for insert to authenticated
  with check (
    public.current_role() = 'barangay_nurse'
    and public.has_area_access(area_id)
    and created_by = auth.uid()
  );
create policy ncd_patient_registry_nurse_update
  on public.ncd_patient_registry for update to authenticated
  using (public.current_role() = 'barangay_nurse' and public.has_area_access(area_id))
  with check (public.current_role() = 'barangay_nurse' and public.has_area_access(area_id));

drop policy if exists household_map_points_read on public.household_map_points;
drop policy if exists household_map_points_admin_write on public.household_map_points;
create policy household_map_points_read
  on public.household_map_points for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and public.has_area_access(area_id)
  );

drop policy if exists ncd_review_history_authorized_read on public.ncd_record_review_history;
create policy ncd_review_history_authorized_read
  on public.ncd_record_review_history for select to authenticated
  using (
    exists (
      select 1
      from public.ncd_records r
      join public.households h on h.id = r.household_id
      where r.id = ncd_record_review_history.ncd_record_id
        and public.current_role() in ('administrator', 'barangay_nurse')
        and public.has_area_access(h.area_id)
    )
  );

drop policy if exists areas_read on public.geographic_areas;
create policy geographic_areas_active_read
  on public.geographic_areas for select to authenticated
  using (public.current_role() in ('administrator', 'barangay_nurse'));

drop policy if exists activity_read on public.activity_logs;
create policy activity_read_admin
  on public.activity_logs for select to authenticated
  using (public.current_role() = 'administrator');

drop policy if exists announcements_public on public.announcements;
create policy announcements_read_published
  on public.announcements for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and (is_published or public.current_role() = 'administrator')
  );
create policy announcements_admin_insert
  on public.announcements for insert to authenticated
  with check (public.current_role() = 'administrator');
create policy announcements_admin_update
  on public.announcements for update to authenticated
  using (public.current_role() = 'administrator')
  with check (public.current_role() = 'administrator');
create policy announcements_admin_delete
  on public.announcements for delete to authenticated
  using (public.current_role() = 'administrator');

drop policy if exists health_content_public on public.health_resources;
create policy health_resources_read_published
  on public.health_resources for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and (is_published or public.current_role() = 'administrator')
  );
create policy health_resources_admin_insert
  on public.health_resources for insert to authenticated
  with check (public.current_role() = 'administrator');
create policy health_resources_admin_update
  on public.health_resources for update to authenticated
  using (public.current_role() = 'administrator')
  with check (public.current_role() = 'administrator');
create policy health_resources_admin_delete
  on public.health_resources for delete to authenticated
  using (public.current_role() = 'administrator');

drop policy if exists articles_public on public.health_articles;
create policy health_articles_read_published
  on public.health_articles for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and (is_published or public.current_role() = 'administrator')
  );
create policy health_articles_admin_insert
  on public.health_articles for insert to authenticated
  with check (public.current_role() = 'administrator');
create policy health_articles_admin_update
  on public.health_articles for update to authenticated
  using (public.current_role() = 'administrator')
  with check (public.current_role() = 'administrator');
create policy health_articles_admin_delete
  on public.health_articles for delete to authenticated
  using (public.current_role() = 'administrator');

grant select on public.profiles, public.user_roles, public.user_zone_assignments, public.geographic_areas to service_role;
grant select on public.geographic_areas to authenticated;
grant select, insert, update on public.household_map_points to service_role;
grant select on public.household_map_points, public.map_household_points to authenticated;
grant select, insert, update on public.households, public.ncd_records, public.ncd_patient_registry to authenticated;
revoke delete on public.households, public.ncd_records, public.ncd_patient_registry from anon, authenticated;
grant select, insert, update, delete on public.announcements, public.health_articles, public.health_resources to authenticated;

create or replace function public.enforce_ncd_record_review()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if public.current_role() is distinct from 'barangay_nurse' then
    raise exception 'Only an active Barangay Nurse may create or update NCD records';
  end if;

  if tg_op = 'INSERT' then
    new.created_by := auth.uid();
    new.submitted_by := auth.uid();
    new.review_status := 'pending_review';
    new.reviewed_by := null;
    new.reviewed_at := null;
    return new;
  end if;

  new.created_by := old.created_by;
  new.submitted_by := old.submitted_by;
  if new.review_status is distinct from old.review_status then
    new.reviewed_by := auth.uid();
    new.reviewed_at := now();
  else
    new.reviewed_by := old.reviewed_by;
    new.reviewed_at := old.reviewed_at;
    new.review_comment := old.review_comment;
  end if;
  return new;
end;
$$;

drop function if exists public.health_dashboard_summary();
create function public.health_dashboard_summary(
  p_start_date date default null,
  p_end_date date default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_role();
  v_total_households bigint;
  v_active_households bigint;
  v_total_records bigint;
  v_high_risk_records bigint;
  v_disease_distribution jsonb;
  v_monthly_trend jsonb;
  v_area_distribution jsonb;
begin
  if v_role is null or v_role not in ('administrator', 'barangay_nurse') then
    raise exception 'An active authenticated account is required';
  end if;
  if p_start_date is not null and p_end_date is not null and p_start_date > p_end_date then
    raise exception 'The report start date must not be after its end date';
  end if;

  select count(*), count(*) filter (where h.status = 'active')
  into v_total_households, v_active_households
  from public.households h
  where (v_role = 'administrator' or public.has_area_access(h.area_id))
    and (p_start_date is null or h.created_at >= p_start_date::timestamptz)
    and (p_end_date is null or h.created_at < (p_end_date + 1)::timestamptz);

  select count(*), count(*) filter (where r.risk_level = 'high')
  into v_total_records, v_high_risk_records
  from public.ncd_records r
  join public.households h on h.id = r.household_id
  where r.status in ('active', 'monitoring')
    and (v_role = 'administrator' or public.has_area_access(h.area_id))
    and (p_start_date is null or r.recorded_date >= p_start_date)
    and (p_end_date is null or r.recorded_date <= p_end_date);

  select coalesce(jsonb_agg(jsonb_build_object('label', grouped.category, 'value', grouped.total) order by grouped.category), '[]'::jsonb)
  into v_disease_distribution
  from (
    select case
        when r.disease_category ilike '%hypertension%' then 'Hypertension'
        when r.disease_category ilike '%diabetes%' then 'Diabetes'
        else 'Other NCD'
      end as category,
      count(*) as total
    from public.ncd_records r
    join public.households h on h.id = r.household_id
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(h.area_id))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by category
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('month', grouped.month, 'count', grouped.total) order by grouped.month), '[]'::jsonb)
  into v_monthly_trend
  from (
    select to_char(date_trunc('month', r.recorded_date), 'YYYY-MM') as month, count(*) as total
    from public.ncd_records r
    join public.households h on h.id = r.household_id
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(h.area_id))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
      and (
        p_start_date is not null
        or p_end_date is not null
        or r.recorded_date >= date_trunc('month', current_date) - interval '11 months'
      )
    group by date_trunc('month', r.recorded_date)
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('label', grouped.area_name, 'value', grouped.total) order by grouped.area_name), '[]'::jsonb)
  into v_area_distribution
  from (
    select a.name as area_name, count(*) as total
    from public.ncd_records r
    join public.households h on h.id = r.household_id
    join public.geographic_areas a on a.id = h.area_id
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(h.area_id))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by a.id, a.name
  ) grouped;

  return jsonb_build_object(
    'role', v_role,
    'registeredHouseholds', v_total_households,
    'activeHouseholds', v_active_households,
    'totalNcdRecords', v_total_records,
    'highRiskRecords', v_high_risk_records,
    'reportStartDate', p_start_date,
    'reportEndDate', p_end_date,
    'diseaseDistribution', v_disease_distribution,
    'monthlyTrend', v_monthly_trend,
    'areaDistribution', v_area_distribution
  );
end;
$$;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
