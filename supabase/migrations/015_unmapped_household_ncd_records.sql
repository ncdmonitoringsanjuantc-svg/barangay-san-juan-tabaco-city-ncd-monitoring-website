alter table public.ncd_records
  add column household_reference text;

update public.ncd_records r
set household_reference = coalesce(
  (
    select p.reference_no
    from public.household_map_points p
    where p.source_id = r.household_point_source_id
  ),
  (
    select h.reference_no
    from public.households h
    where h.id = r.household_id
  )
)
where r.household_reference is null;

alter table public.ncd_records
  drop constraint if exists ncd_records_map_patient_fields_check;

alter table public.ncd_records
  add constraint ncd_records_map_patient_fields_check
  check (
    (
      first_name is null
      and last_name is null
      and purok is null
      and birth_date is null
      and maintenance is null
    )
    or (
      household_reference is not null
      and household_reference ~ '^H-(0[1-9]|[1-9][0-9]+)$'
      and nullif(btrim(first_name), '') is not null
      and char_length(first_name) <= 100
      and nullif(btrim(last_name), '') is not null
      and char_length(last_name) <= 100
      and disease_category is not null
      and disease_category in ('hypertension', 'diabetes', 'cardiovascular', 'other')
      and purok is not null
      and purok in ('Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6')
      and birth_date is not null
      and nullif(btrim(maintenance), '') is not null
      and char_length(maintenance) <= 500
    )
  );

drop index if exists public.ncd_records_map_patient_disease_unique;
create unique index ncd_records_patient_disease_household_unique
  on public.ncd_records (
    lower(btrim(household_reference)),
    lower(btrim(first_name)),
    lower(btrim(last_name)),
    birth_date,
    lower(btrim(disease_category))
  )
  where household_reference is not null
    and first_name is not null
    and last_name is not null
    and birth_date is not null;

create or replace function public.validate_ncd_map_household()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_reference_no text;
begin
  if tg_op = 'INSERT' and new.first_name is null then
    raise exception 'Enter the NCD patient details and household number';
  end if;

  if new.first_name is null then
    return new;
  end if;

  if new.household_reference is null then
    raise exception 'Enter a positive household number in H-number format';
  end if;
  new.household_reference := btrim(new.household_reference);
  if new.household_reference !~ '^H-(0[1-9]|[1-9][0-9]+)$' then
    raise exception 'Enter a positive household number in H-number format';
  end if;

  if new.household_point_source_id is not null then
    select p.reference_no
    into v_reference_no
    from public.household_map_points p
    where p.source_id = new.household_point_source_id;

    if v_reference_no is null or v_reference_no is distinct from new.household_reference then
      raise exception 'The household number does not match the selected map point';
    end if;
  end if;

  new.household_id := null;
  return new;
end;
$$;

drop trigger if exists ncd_records_map_household_guard on public.ncd_records;
create trigger ncd_records_map_household_guard
before insert or update of household_reference, household_point_source_id, household_id
on public.ncd_records
for each row execute function public.validate_ncd_map_household();

drop policy if exists ncd_records_read on public.ncd_records;
drop policy if exists ncd_records_nurse_insert on public.ncd_records;
drop policy if exists ncd_records_nurse_update on public.ncd_records;

create policy ncd_records_read
  on public.ncd_records for select to authenticated
  using (
    public.current_role() in ('administrator', 'barangay_nurse')
    and (
      (
        household_point_source_id is not null
        and exists (
          select 1
          from public.household_map_points p
          where p.source_id = household_point_source_id
            and public.has_area_access(p.area_id)
        )
      )
      or (
        household_id is not null
        and exists (
          select 1
          from public.households h
          where h.id = household_id
            and public.has_area_access(h.area_id)
        )
      )
      or (
        household_point_source_id is null
        and household_id is null
        and household_reference is not null
      )
    )
  );

create policy ncd_records_nurse_insert
  on public.ncd_records for insert to authenticated
  with check (
    public.current_role() = 'barangay_nurse'
    and household_reference ~ '^H-(0[1-9]|[1-9][0-9]+)$'
    and (
      household_point_source_id is null
      or exists (
        select 1
        from public.household_map_points p
        where p.source_id = household_point_source_id
          and public.has_area_access(p.area_id)
      )
    )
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
    and (
      (
        household_point_source_id is not null
        and exists (
          select 1
          from public.household_map_points p
          where p.source_id = household_point_source_id
            and public.has_area_access(p.area_id)
        )
      )
      or (
        household_id is not null
        and exists (
          select 1
          from public.households h
          where h.id = household_id
            and public.has_area_access(h.area_id)
        )
      )
      or (
        household_point_source_id is null
        and household_id is null
        and household_reference is not null
      )
    )
  )
  with check (
    public.current_role() = 'barangay_nurse'
    and (
      (
        household_point_source_id is not null
        and exists (
          select 1
          from public.household_map_points p
          where p.source_id = household_point_source_id
            and public.has_area_access(p.area_id)
        )
      )
      or (
        household_id is not null
        and exists (
          select 1
          from public.households h
          where h.id = household_id
            and public.has_area_access(h.area_id)
        )
      )
      or (
        household_point_source_id is null
        and household_id is null
        and household_reference is not null
      )
    )
  );

create or replace function public.health_dashboard_summary(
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
  left join public.households h on h.id = r.household_id
  left join public.household_map_points p
    on p.source_id = r.household_point_source_id
    or (r.household_point_source_id is null and p.reference_no = r.household_reference)
  where r.status in ('active', 'monitoring')
    and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
    and (p_start_date is null or r.recorded_date >= p_start_date)
    and (p_end_date is null or r.recorded_date <= p_end_date);

  select coalesce(jsonb_agg(jsonb_build_object('label', grouped.category, 'value', grouped.total) order by grouped.category), '[]'::jsonb)
  into v_disease_distribution
  from (
    select case
        when r.disease_category ilike '%hypertension%' then 'Hypertension'
        when r.disease_category ilike '%diabetes%' then 'Diabetes'
        when r.disease_category ilike '%cardiovascular%' then 'Cardiovascular'
        else 'Other NCD'
      end as category,
      count(*) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by category
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('month', grouped.month, 'count', grouped.total) order by grouped.month), '[]'::jsonb)
  into v_monthly_trend
  from (
    select to_char(date_trunc('month', r.recorded_date), 'YYYY-MM') as month, count(*) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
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
    select coalesce(a.name, 'Unmapped (' || coalesce(r.purok, 'No Purok') || ')') as area_name,
      count(*) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    left join public.geographic_areas a on a.id = coalesce(p.area_id, h.area_id)
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by coalesce(a.name, 'Unmapped (' || coalesce(r.purok, 'No Purok') || ')')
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

create or replace view public.map_household_points
with (security_invoker = true)
as
select
  p.source_id,
  p.reference_no,
  p.house_no,
  p.latitude,
  p.longitude,
  p.area_id,
  h.id as household_id,
  coalesce(
    array_agg(distinct lower(r.disease_category))
      filter (where r.id is not null),
    array[]::text[]
  ) as disease_categories,
  coalesce(bool_or(r.risk_level = 'high' and r.status in ('active', 'monitoring')), false) as high_risk,
  h.household_head,
  h.address,
  a.name as area_name
from public.household_map_points p
left join public.households h on h.reference_no = p.reference_no
left join public.ncd_records r
  on r.household_point_source_id = p.source_id
  or (
    r.household_point_source_id is null
    and r.household_reference = p.reference_no
  )
  or (
    r.household_point_source_id is null
    and r.household_reference is null
    and r.household_id = h.id
  )
left join public.geographic_areas a on a.id = p.area_id
group by p.source_id, p.reference_no, p.house_no, p.latitude, p.longitude, p.area_id,
  h.id, h.household_head, h.address, a.name;

grant select on public.household_map_points, public.map_household_points to authenticated;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
