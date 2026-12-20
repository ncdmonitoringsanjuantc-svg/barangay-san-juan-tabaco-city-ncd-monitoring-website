create or replace function public.health_dashboard_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_role();
  v_min_group_size constant bigint := 5;
  v_total_households bigint;
  v_active_households bigint;
  v_total_records bigint;
  v_high_risk_records bigint;
  v_disease_distribution jsonb;
  v_monthly_trend jsonb;
  v_area_distribution jsonb;
begin
  if v_role is null or v_role not in (
    'administrator', 'health_officer', 'barangay_nurse', 'barangay_health_worker', 'viewer'
  ) then
    raise exception 'An active authenticated account is required';
  end if;

  select count(*), count(*) filter (where h.status = 'active')
  into v_total_households, v_active_households
  from public.households h
  where v_role = 'viewer' or public.has_area_access(h.area_id);

  select count(*), count(*) filter (where r.risk_level = 'high')
  into v_total_records, v_high_risk_records
  from public.ncd_records r
  join public.households h on h.id = r.household_id
  where r.status in ('active', 'monitoring')
    and (v_role = 'viewer' or public.has_area_access(h.area_id));

  select coalesce(jsonb_agg(jsonb_build_object(
    'label', grouped.category,
    'value', case
      when v_role = 'viewer' and grouped.total < v_min_group_size then null
      else grouped.total
    end
  ) order by grouped.category), '[]'::jsonb)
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
      and (v_role = 'viewer' or public.has_area_access(h.area_id))
    group by category
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('month', grouped.month, 'count', grouped.total) order by grouped.month), '[]'::jsonb)
  into v_monthly_trend
  from (
    select to_char(date_trunc('month', r.recorded_date), 'YYYY-MM') as month,
      count(*) as total
    from public.ncd_records r
    join public.households h on h.id = r.household_id
    where r.status in ('active', 'monitoring')
      and r.recorded_date >= date_trunc('month', current_date) - interval '11 months'
      and (v_role = 'viewer' or public.has_area_access(h.area_id))
    group by date_trunc('month', r.recorded_date)
    having v_role <> 'viewer' or count(*) >= v_min_group_size
  ) grouped;

  select coalesce(jsonb_agg(jsonb_build_object('label', grouped.area_name, 'value', grouped.total) order by grouped.area_name), '[]'::jsonb)
  into v_area_distribution
  from (
    select a.name as area_name, count(*) as total
    from public.ncd_records r
    join public.households h on h.id = r.household_id
    join public.geographic_areas a on a.id = h.area_id
    where r.status in ('active', 'monitoring')
      and (v_role = 'viewer' or public.has_area_access(h.area_id))
    group by a.id, a.name
    having v_role <> 'viewer' or count(*) >= v_min_group_size
  ) grouped;

  return jsonb_build_object(
    'role', v_role,
    'registeredHouseholds', case when v_role = 'viewer' and v_total_households < v_min_group_size then null else v_total_households end,
    'activeHouseholds', case when v_role = 'viewer' and v_active_households < v_min_group_size then null else v_active_households end,
    'totalNcdRecords', case when v_role = 'viewer' then null else v_total_records end,
    'highRiskRecords', case when v_role = 'viewer' and v_high_risk_records < v_min_group_size then null else v_high_risk_records end,
    'diseaseDistribution', v_disease_distribution,
    'monthlyTrend', v_monthly_trend,
    'areaDistribution', v_area_distribution
  );
end;
$$;

revoke all on function public.health_dashboard_summary() from public, anon;
grant execute on function public.health_dashboard_summary() to authenticated;
