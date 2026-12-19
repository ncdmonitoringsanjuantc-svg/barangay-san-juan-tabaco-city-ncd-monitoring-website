create type public.account_status as enum ('pending', 'active', 'inactive');

alter table public.profiles
  add column phone text,
  add column department text,
  add column position text,
  add column account_status public.account_status not null default 'active';

update public.profiles
set account_status = case when is_active then 'active'::public.account_status else 'inactive'::public.account_status end;

create table public.user_roles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  role public.app_role not null,
  assigned_by uuid references public.profiles(id) on delete set null,
  assigned_at timestamptz not null default now()
);

create table public.user_zone_assignments (
  user_id uuid not null references public.profiles(id) on delete cascade,
  area_id bigint not null references public.geographic_areas(id) on delete cascade,
  assigned_by uuid references public.profiles(id) on delete set null,
  assigned_at timestamptz not null default now(),
  primary key (user_id, area_id)
);

alter table public.activity_logs
  add column affected_user_id uuid references public.profiles(id) on delete set null,
  add column previous_value jsonb,
  add column new_value jsonb;

insert into public.user_roles (user_id, role)
select id, role from public.profiles
on conflict (user_id) do nothing;

insert into public.user_zone_assignments (user_id, area_id)
select user_id, area_id from public.user_area_assignments
on conflict (user_id, area_id) do nothing;

create index user_roles_role_idx on public.user_roles(role);
create index user_zone_assignments_area_idx on public.user_zone_assignments(area_id);
create index activity_affected_user_idx on public.activity_logs(affected_user_id, created_at desc);

alter table public.user_roles enable row level security;
alter table public.user_zone_assignments enable row level security;

create policy user_roles_read on public.user_roles
  for select to authenticated
  using (user_id = auth.uid() or public.is_administrator());

create policy user_zone_assignments_read on public.user_zone_assignments
  for select to authenticated
  using (user_id = auth.uid() or public.is_administrator());

revoke all on public.user_roles from anon, authenticated;
grant select on public.user_roles to authenticated;
revoke all on public.user_zone_assignments from anon, authenticated;
grant select on public.user_zone_assignments to authenticated;
revoke insert, update, delete on public.user_area_assignments from anon, authenticated;

create or replace function public.current_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select r.role::text
  from public.user_roles r
  join public.profiles p on p.id = r.user_id
  where r.user_id = auth.uid()
    and p.is_active
    and p.account_status = 'active'
$$;

create or replace function public.has_area_access(area bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_role() in ('administrator', 'health_officer')
    or exists (
      select 1
      from public.user_zone_assignments a
      where a.user_id = auth.uid() and a.area_id = has_area_access.area
    ),
    false
  )
$$;

create or replace function public.sync_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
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
set search_path = public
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
set search_path = public
as $$
begin
  insert into public.profiles(id, full_name, email, role, account_status, is_active)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'New Staff Member'),
    new.email,
    'viewer',
    'pending',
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
set search_path = public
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
  where p.is_active
    and p.account_status = 'active'
    and r.role = 'administrator'
  order by p.id
  for update of p;

  if p_full_name is null or length(trim(p_full_name)) = 0 then
    raise exception 'Full name is required';
  end if;

  if p_role = 'barangay_health_worker'
     and p_account_status in ('pending', 'active')
     and cardinality(normalized_area_ids) = 0 then
    raise exception 'Barangay Health Workers require at least one geographic zone';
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

  if not found then
    raise exception 'User profile not found';
  end if;

  select role into previous_role
  from public.user_roles
  where user_id = p_target_user_id
  for update;

  if p_actor_id = p_target_user_id
     and (previous_role is distinct from p_role
       or previous_profile.account_status is distinct from p_account_status
       or exists (
         select 1 from public.user_zone_assignments
         where user_id = p_target_user_id
           and not (area_id = any(normalized_area_ids))
       )
       or exists (
         select 1 from unnest(normalized_area_ids) requested(area_id)
         where not exists (
           select 1 from public.user_zone_assignments assigned
           where assigned.user_id = p_target_user_id and assigned.area_id = requested.area_id
         )
       )) then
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
  where user_id = p_target_user_id and not (area_id = any(normalized_area_ids));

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
    values (
      p_actor_id, p_target_user_id, 'account_invited', 'user_management',
      'Sent a new staff account invitation',
      jsonb_build_object('role', p_role, 'account_status', p_account_status)
    );
    insert into public.activity_logs(user_id, affected_user_id, action, module, description, previous_value, new_value)
    values (
      p_actor_id, p_target_user_id, 'role_assigned', 'user_management',
      'Assigned the initial system role',
      null,
      jsonb_build_object('role', p_role)
    );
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
set search_path = public
as $$
begin
  if p_action not in ('invitation_resent', 'password_reset_requested') then
    raise exception 'Unsupported account activity action';
  end if;
  if not exists (
    select 1 from public.profiles p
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
set search_path = public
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
      where p.account_status = 'pending' and u.email_confirmed_at is null
    ),
    'byRole', jsonb_build_object(
      'administrator', (select count(*) from public.user_roles where role = 'administrator'),
      'health_officer', (select count(*) from public.user_roles where role = 'health_officer'),
      'barangay_nurse', (select count(*) from public.user_roles where role = 'barangay_nurse'),
      'barangay_health_worker', (select count(*) from public.user_roles where role = 'barangay_health_worker'),
      'viewer', (select count(*) from public.user_roles where role = 'viewer')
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

revoke insert, update, delete on public.activity_logs from anon, authenticated;
grant select on public.activity_logs to authenticated;

create policy avatars_admin_manage on storage.objects
  for all to authenticated
  using (bucket_id = 'avatars' and public.is_administrator())
  with check (bucket_id = 'avatars' and public.is_administrator());
