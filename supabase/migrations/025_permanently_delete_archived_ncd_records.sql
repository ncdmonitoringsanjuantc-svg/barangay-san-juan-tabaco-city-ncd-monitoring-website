create or replace function public.delete_archived_ncd_record(p_record_id bigint)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_record public.ncd_records%rowtype;
begin
  if public.current_role() is distinct from 'barangay_nurse' then
    raise exception 'Only an active Barangay Nurse may permanently delete archived NCD records';
  end if;

  select *
  into v_record
  from public.ncd_records
  where id = p_record_id
  for update;

  if not found or v_record.status is distinct from 'archived' then
    raise exception 'Only archived NCD records can be permanently deleted';
  end if;

  if not (
    (
      v_record.household_point_source_id is not null
      and exists (
        select 1
        from public.household_map_points p
        where p.source_id = v_record.household_point_source_id
          and public.has_area_access(p.area_id)
      )
    )
    or (
      v_record.household_id is not null
      and exists (
        select 1
        from public.households h
        where h.id = v_record.household_id
          and public.has_area_access(h.area_id)
      )
    )
    or (
      v_record.household_point_source_id is null
      and v_record.household_id is null
      and v_record.household_reference is not null
    )
  ) then
    raise exception 'You do not have access to permanently delete this NCD record';
  end if;

  delete from public.ncd_record_review_history
  where ncd_record_id = v_record.id;

  insert into public.activity_logs(user_id, action, module, description, previous_value)
  values (
    auth.uid(),
    'ncd_record_deleted',
    'ncd_records',
    'Permanently deleted archived NCD record ' || v_record.id,
    jsonb_build_object('record_id', v_record.id, 'status', v_record.status)
  );

  delete from public.ncd_records
  where id = v_record.id;
end;
$$;

revoke all on function public.delete_archived_ncd_record(bigint) from public, anon, authenticated;
grant execute on function public.delete_archived_ncd_record(bigint) to authenticated;
