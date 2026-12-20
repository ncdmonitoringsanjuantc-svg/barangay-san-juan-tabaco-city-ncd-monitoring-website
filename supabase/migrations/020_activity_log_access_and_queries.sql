drop policy if exists activity_read on public.activity_logs;
drop policy if exists activity_read_admin on public.activity_logs;
drop policy if exists activity_read_authorized on public.activity_logs;

create policy activity_read_authorized
  on public.activity_logs for select to authenticated
  using (public.current_role() in ('administrator', 'barangay_nurse'));

revoke insert, update, delete, select on public.activity_logs from anon, authenticated;

create or replace function public.audit_health_record_change()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_action text;
  v_description text;
  v_actor uuid := auth.uid();
  v_actor_name text;
  v_old jsonb;
  v_new jsonb;
begin
  if tg_table_name = 'households' then
    if tg_op = 'INSERT' then
      v_action := 'household_registered';
      v_description := 'Registered household ' || new.reference_no;
      v_new := jsonb_build_object('area_id', new.area_id, 'members_count', new.members_count, 'status', new.status);
    else
      v_action := 'household_updated';
      v_description := 'Updated household ' || new.reference_no;
      v_old := jsonb_build_object('area_id', old.area_id, 'members_count', old.members_count, 'status', old.status);
      v_new := jsonb_build_object('area_id', new.area_id, 'members_count', new.members_count, 'status', new.status);
    end if;
  elsif tg_op = 'INSERT' then
    select p.full_name into v_actor_name
    from public.profiles p
    where p.id = v_actor;
    v_action := 'ncd_record_submitted';
    v_description := 'Submitted NCD record ' || new.id || ' for review';
    v_new := jsonb_build_object(
      'household_id', new.household_id,
      'disease_category', new.disease_category,
      'risk_level', new.risk_level,
      'review_status', new.review_status,
      'recorded_date', new.recorded_date,
      'next_follow_up_date', new.next_follow_up_date
    );
    insert into public.ncd_record_review_history(ncd_record_id, actor_id, actor_name, new_status)
    values (new.id, v_actor, coalesce(v_actor_name, 'Authorized user'), new.review_status);
  else
    if new.review_status is distinct from old.review_status then
      select p.full_name into v_actor_name
      from public.profiles p
      where p.id = v_actor;
    end if;
    v_action := case
      when old.status = 'archived' and new.status is distinct from 'archived' then 'ncd_record_restored'
      when new.review_status is distinct from old.review_status and new.review_status = 'verified' then 'ncd_record_verified'
      when new.review_status is distinct from old.review_status and new.review_status = 'returned_for_correction' then 'ncd_record_returned'
      when new.review_status is distinct from old.review_status and new.review_status = 'archived' then 'ncd_record_archived'
      else 'ncd_record_updated'
    end;
    v_description := case v_action
      when 'ncd_record_restored' then 'Restored NCD record ' || new.id
      when 'ncd_record_verified' then 'Verified NCD record ' || new.id
      when 'ncd_record_returned' then 'Returned NCD record ' || new.id || ' for correction'
      when 'ncd_record_archived' then 'Archived NCD record ' || new.id
      else 'Updated NCD record ' || new.id
    end;
    v_old := jsonb_build_object(
      'review_status', old.review_status,
      'risk_level', old.risk_level,
      'status', old.status,
      'next_follow_up_date', old.next_follow_up_date
    );
    v_new := jsonb_build_object(
      'review_status', new.review_status,
      'risk_level', new.risk_level,
      'status', new.status,
      'next_follow_up_date', new.next_follow_up_date
    );
    if new.review_status is distinct from old.review_status then
      insert into public.ncd_record_review_history(ncd_record_id, actor_id, actor_name, previous_status, new_status, comment)
      values (new.id, v_actor, coalesce(v_actor_name, 'Authorized user'), old.review_status, new.review_status, new.review_comment);
    end if;
  end if;

  insert into public.activity_logs(user_id, action, module, description, previous_value, new_value)
  values (v_actor, v_action, tg_table_name, v_description, v_old, v_new);
  return null;
end;
$$;

create or replace function public.read_activity_log_page(
  p_search text,
  p_from timestamptz,
  p_to timestamptz,
  p_user_id uuid,
  p_role text,
  p_activity_type text,
  p_module text,
  p_limit integer,
  p_offset integer,
  p_today_start timestamptz,
  p_today_end timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_result jsonb;
begin
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = auth.uid()
      and p.is_active
      and p.account_status = 'active'
      and r.role in ('administrator', 'barangay_nurse')
  ) then
    raise exception 'Authorized staff access is required';
  end if;

  if p_limit < 1 or p_limit > 100 or p_offset < 0 then
    raise exception 'Invalid activity log page';
  end if;
  if p_role is not null and p_role not in ('administrator', 'barangay_nurse') then
    raise exception 'Invalid activity log role filter';
  end if;
  if p_activity_type is not null and p_activity_type not in (
    'created', 'updated', 'archived', 'restored', 'login', 'logout', 'account_management', 'other'
  ) then
    raise exception 'Invalid activity type filter';
  end if;

  with base as (
    select
      a.id,
      a.user_id,
      a.affected_user_id,
      a.action,
      a.module,
      a.description,
      a.previous_value - 'phone' - 'email' - 'avatar_url' - 'password' - 'password_hash' - 'token' - 'access_token' - 'refresh_token' as previous_value,
      a.new_value - 'phone' - 'email' - 'avatar_url' - 'password' - 'password_hash' - 'token' - 'access_token' - 'refresh_token' as new_value,
      a.created_at,
      coalesce(nullif(p.full_name, ''), case when a.user_id is null then 'System' else 'Former user' end) as actor_name,
      ar.role::text as actor_role,
      coalesce(nullif(affected.full_name, ''), case when a.affected_user_id is null then null else 'Former user' end) as affected_name,
      affected_role.role::text as affected_role,
      case
        when a.action = 'login' then 'login'
        when a.action = 'logout' then 'logout'
        when a.action = 'ncd_record_archived' then 'archived'
        when a.action = 'ncd_record_restored' then 'restored'
        when a.action in ('household_registered', 'ncd_record_submitted', 'account_created', 'account_invited') then 'created'
        when a.action in ('household_updated', 'ncd_record_updated', 'ncd_record_verified', 'ncd_record_returned') then 'updated'
        when a.module = 'user_management' then 'account_management'
        else 'other'
      end as activity_type
    from public.activity_logs a
    left join public.profiles p on p.id = a.user_id
    left join public.user_roles ar on ar.user_id = a.user_id
    left join public.profiles affected on affected.id = a.affected_user_id
    left join public.user_roles affected_role on affected_role.user_id = a.affected_user_id
  ),
  filtered as (
    select *
    from base
    where (p_from is null or created_at >= p_from)
      and (p_to is null or created_at < p_to)
      and (p_user_id is null or user_id = p_user_id)
      and (p_role is null or actor_role = p_role)
      and (p_activity_type is null or activity_type = p_activity_type)
      and (p_module is null or module = p_module)
      and (
        nullif(trim(p_search), '') is null
        or actor_name ilike '%' || trim(p_search) || '%'
        or coalesce(affected_name, '') ilike '%' || trim(p_search) || '%'
        or action ilike '%' || trim(p_search) || '%'
        or module ilike '%' || trim(p_search) || '%'
        or coalesce(description, '') ilike '%' || trim(p_search) || '%'
      )
  ),
  stats as (
    select
      count(*)::integer as total,
      count(*) filter (where created_at >= p_today_start and created_at < p_today_end)::integer as today,
      count(*) filter (where activity_type in ('login', 'logout'))::integer as login,
      count(*) filter (where activity_type in ('created', 'updated', 'archived', 'restored'))::integer as modifications
    from base
  )
  select jsonb_build_object(
    'rows', coalesce((
      select jsonb_agg(to_jsonb(page_rows) order by page_rows.created_at desc, page_rows.id desc)
      from (
        select *
        from filtered
        order by created_at desc, id desc
        limit p_limit
        offset p_offset
      ) page_rows
    ), '[]'::jsonb),
    'total', (select count(*) from filtered),
    'summary', (select to_jsonb(stats) from stats),
    'options', jsonb_build_object(
      'users', coalesce((
        select jsonb_agg(jsonb_build_object('id', user_options.user_id, 'name', user_options.actor_name, 'role', user_options.actor_role) order by user_options.actor_name)
        from (
          select distinct on (user_id) user_id, actor_name, actor_role
          from base
          where user_id is not null
          order by user_id, actor_name
        ) user_options
      ), '[]'::jsonb),
      'modules', coalesce((
        select jsonb_agg(module_options.module order by module_options.module)
        from (select distinct module from base where module is not null) module_options
      ), '[]'::jsonb)
    )
  )
  into v_result;

  return v_result;
end;
$$;

revoke all on function public.read_activity_log_page(text, timestamptz, timestamptz, uuid, text, text, text, integer, integer, timestamptz, timestamptz) from public, anon, authenticated;
grant execute on function public.read_activity_log_page(text, timestamptz, timestamptz, uuid, text, text, text, integer, integer, timestamptz, timestamptz) to authenticated;

create or replace function public.record_auth_activity(p_action text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_actor uuid := auth.uid();
begin
  if p_action not in ('login', 'logout') then
    raise exception 'Unsupported authentication activity';
  end if;
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = v_actor
      and p.is_active
      and p.account_status = 'active'
      and r.role in ('administrator', 'barangay_nurse')
  ) then
    raise exception 'Authorized staff access is required';
  end if;

  insert into public.activity_logs(user_id, action, module, description)
  values (
    v_actor,
    p_action,
    'authentication',
    case p_action when 'login' then 'Signed in' else 'Signed out' end
  );
end;
$$;

revoke all on function public.record_auth_activity(text) from public, anon;
grant execute on function public.record_auth_activity(text) to authenticated;
