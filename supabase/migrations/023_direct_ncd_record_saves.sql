create or replace function public.enforce_ncd_record_review()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_role();
begin
  if tg_op = 'INSERT' then
    if v_role is distinct from 'barangay_nurse' then
      raise exception 'Only an active Barangay Nurse may add NCD records';
    end if;
    new.created_by := auth.uid();
    new.submitted_by := auth.uid();
    new.review_status := 'verified';
    new.reviewed_by := null;
    new.reviewed_at := null;
    return new;
  end if;

  if v_role not in ('administrator', 'barangay_nurse') then
    raise exception 'You are not permitted to update NCD records';
  end if;
  if new.status = 'archived' and v_role not in ('administrator', 'health_officer') then
    raise exception 'Only an administrator or Health Officer may archive NCD records';
  end if;

  new.created_by := old.created_by;
  new.submitted_by := old.submitted_by;

  if old.status is distinct from 'archived' and new.status = 'archived' then
    new.review_status := 'archived';
    new.reviewed_by := auth.uid();
    new.reviewed_at := now();
  elsif old.status = 'archived' and new.status is distinct from 'archived' then
    new.review_status := 'verified';
    new.reviewed_by := null;
    new.reviewed_at := null;
    new.review_comment := null;
  else
    new.review_status := old.review_status;
    new.reviewed_by := old.reviewed_by;
    new.reviewed_at := old.reviewed_at;
    new.review_comment := old.review_comment;
  end if;
  return new;
end;
$$;

drop trigger if exists ncd_records_notify_on_review on public.ncd_records;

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
    v_action := 'ncd_record_submitted';
    v_description := 'Added NCD record ' || new.id;
    v_new := jsonb_build_object(
      'household_id', new.household_id,
      'disease_category', new.disease_category,
      'risk_level', new.risk_level,
      'recorded_date', new.recorded_date,
      'created_at', new.created_at,
      'next_follow_up_date', new.next_follow_up_date
    );
  else
    v_action := case
      when old.status = 'archived' and new.status is distinct from 'archived' then 'ncd_record_restored'
      when old.status is distinct from 'archived' and new.status = 'archived' then 'ncd_record_archived'
      else 'ncd_record_updated'
    end;
    v_description := case v_action
      when 'ncd_record_restored' then 'Restored NCD record ' || new.id
      when 'ncd_record_archived' then 'Archived NCD record ' || new.id
      else 'Updated NCD record ' || new.id
    end;
    v_old := jsonb_build_object(
      'risk_level', old.risk_level,
      'status', old.status,
      'next_follow_up_date', old.next_follow_up_date
    );
    v_new := jsonb_build_object(
      'risk_level', new.risk_level,
      'status', new.status,
      'next_follow_up_date', new.next_follow_up_date
    );
  end if;

  insert into public.activity_logs(user_id, action, module, description, previous_value, new_value)
  values (v_actor, v_action, tg_table_name, v_description, v_old, v_new);
  return null;
end;
$$;
