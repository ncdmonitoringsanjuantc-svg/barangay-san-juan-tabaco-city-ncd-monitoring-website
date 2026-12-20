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
  coalesce(bool_or(r.risk_level = 'high'), false) as high_risk,
  h.household_head,
  h.address,
  a.name as area_name
from public.household_map_points p
left join public.households h on h.reference_no = p.reference_no
left join public.ncd_records r
  on (
    r.household_point_source_id = p.source_id
    or (r.household_point_source_id is null and r.household_reference = p.reference_no)
    or (r.household_point_source_id is null and r.household_reference is null and r.household_id = h.id)
  )
  and r.status <> 'archived'
left join public.geographic_areas a on a.id = p.area_id
group by p.source_id, p.reference_no, p.house_no, p.latitude, p.longitude, p.area_id,
  h.id, h.household_head, h.address, a.name;

grant select on public.household_map_points, public.map_household_points to authenticated;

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
  v_households_with_records bigint;
  v_high_risk_records bigint;
  v_disease_distribution jsonb;
  v_purok_distribution jsonb;
  v_age_distribution jsonb;
  v_maintenance_distribution jsonb;
  v_monthly_trend jsonb;
  v_area_distribution jsonb;
begin
  if v_role is null or v_role not in ('administrator', 'barangay_nurse') then
    raise exception 'An active authenticated account is required';
  end if;
  if p_start_date is not null and p_end_date is not null and p_start_date > p_end_date then
    raise exception 'The report start date must not be after its end date';
  end if;

  select count(*)
  into v_total_households
  from (
    select lower(btrim(p.reference_no)) as reference_no
    from public.household_map_points p
    where public.has_area_access(p.area_id)
      and nullif(btrim(p.reference_no), '') is not null
    union
    select lower(btrim(h.reference_no)) as reference_no
    from public.households h
    where public.has_area_access(h.area_id)
      and nullif(btrim(h.reference_no), '') is not null
  ) authorized_households;

  select count(*) filter (where h.status = 'active')
  into v_active_households
  from public.households h
  where public.has_area_access(h.area_id)
    and (p_start_date is null or h.created_at >= p_start_date::timestamptz)
    and (p_end_date is null or h.created_at < (p_end_date + 1)::timestamptz);

  select
    count(distinct r.id) filter (where r.status <> 'archived'),
    count(distinct r.id) filter (where r.status <> 'archived' and r.risk_level = 'high'),
    count(distinct coalesce(
      'ref:' || nullif(lower(btrim(r.household_reference)), ''),
      'ref:' || nullif(lower(btrim(p.reference_no)), ''),
      'ref:' || nullif(lower(btrim(h.reference_no)), ''),
      'point:' || r.household_point_source_id,
      'household:' || r.household_id::text
    )) filter (where r.status <> 'archived')
  into v_total_records, v_high_risk_records, v_households_with_records
  from public.ncd_records r
  left join public.households h on h.id = r.household_id
  left join public.household_map_points p
    on p.source_id = r.household_point_source_id
    or (r.household_point_source_id is null and p.reference_no = r.household_reference)
  where (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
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
      count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status <> 'archived'
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by category
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('label', buckets.label, 'value', coalesce(counts.total, 0)) order by buckets.sort_order), '[]'::jsonb)
  into v_purok_distribution
  from (values
    (1, 'Purok 1'), (2, 'Purok 2'), (3, 'Purok 3'),
    (4, 'Purok 4'), (5, 'Purok 5'), (6, 'Purok 6')
  ) as buckets(sort_order, label)
  left join (
    select r.purok as label, count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status <> 'archived'
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by r.purok
  ) counts on counts.label = buckets.label;

  select coalesce(jsonb_agg(jsonb_build_object('label', buckets.label, 'value', coalesce(counts.total, 0)) order by buckets.sort_order), '[]'::jsonb)
  into v_age_distribution
  from (values
    (1, 'Under 18'), (2, '18–34'), (3, '35–49'),
    (4, '50–64'), (5, '65+'), (6, 'Unknown')
  ) as buckets(sort_order, label)
  left join (
    select case
        when r.birth_date is null or r.birth_date > current_date then 'Unknown'
        when date_part('year', age(current_date, r.birth_date)) < 18 then 'Under 18'
        when date_part('year', age(current_date, r.birth_date)) < 35 then '18–34'
        when date_part('year', age(current_date, r.birth_date)) < 50 then '35–49'
        when date_part('year', age(current_date, r.birth_date)) < 65 then '50–64'
        else '65+'
      end as label,
      count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status <> 'archived'
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by label
  ) counts on counts.label = buckets.label;

  select coalesce(jsonb_agg(jsonb_build_object('label', grouped.label, 'value', grouped.total) order by grouped.total desc, grouped.label), '[]'::jsonb)
  into v_maintenance_distribution
  from (
    select initcap(normalized.maintenance_key) as label, normalized.total
    from (
      select lower(regexp_replace(btrim(r.maintenance), '[[:space:]]+', ' ', 'g')) as maintenance_key,
        count(distinct r.id) as total
      from public.ncd_records r
      left join public.households h on h.id = r.household_id
      left join public.household_map_points p
        on p.source_id = r.household_point_source_id
        or (r.household_point_source_id is null and p.reference_no = r.household_reference)
      where r.status <> 'archived'
        and nullif(btrim(r.maintenance), '') is not null
        and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
        and (p_start_date is null or r.recorded_date >= p_start_date)
        and (p_end_date is null or r.recorded_date <= p_end_date)
      group by maintenance_key
      order by total desc, maintenance_key
      limit 10
    ) normalized
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('month', grouped.month, 'count', grouped.total) order by grouped.month), '[]'::jsonb)
  into v_monthly_trend
  from (
    select to_char(date_trunc('month', r.recorded_date), 'YYYY-MM') as month, count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    where r.status <> 'archived'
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
      count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    left join public.geographic_areas a on a.id = coalesce(p.area_id, h.area_id)
    where r.status <> 'archived'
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
    'totalNcdCases', v_total_records,
    'householdsWithLinkedNcdRecords', v_households_with_records,
    'highRiskRecords', v_high_risk_records,
    'reportStartDate', p_start_date,
    'reportEndDate', p_end_date,
    'diseaseDistribution', v_disease_distribution,
    'purokDistribution', v_purok_distribution,
    'ageDistribution', v_age_distribution,
    'maintenanceDistribution', v_maintenance_distribution,
    'monthlyTrend', v_monthly_trend,
    'areaDistribution', v_area_distribution
  );
end;
$$;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
