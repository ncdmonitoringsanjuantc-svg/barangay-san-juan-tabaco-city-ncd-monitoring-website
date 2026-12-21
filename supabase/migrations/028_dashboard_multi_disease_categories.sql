alter function public.health_dashboard_summary(date, date)
  rename to health_dashboard_summary_single_category;

revoke all on function public.health_dashboard_summary_single_category(date, date)
  from public, anon, authenticated;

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
  v_summary jsonb;
  v_disease_distribution jsonb;
begin
  v_summary := public.health_dashboard_summary_single_category(p_start_date, p_end_date);

  select coalesce(
    jsonb_agg(jsonb_build_object('label', grouped.category, 'value', grouped.total) order by grouped.category),
    '[]'::jsonb
  )
  into v_disease_distribution
  from (
    select case lower(btrim(selected.category_value))
        when 'hypertension' then 'Hypertension'
        when 'diabetes' then 'Diabetes'
        when 'cardiovascular' then 'Cardiovascular'
        else 'Other NCD'
      end as category,
      count(distinct r.id) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p
      on p.source_id = r.household_point_source_id
      or (r.household_point_source_id is null and p.reference_no = r.household_reference)
    cross join lateral unnest(string_to_array(r.disease_category, ',')) as selected(category_value)
    where r.status <> 'archived'
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by category
  ) grouped;

  return jsonb_set(v_summary, '{diseaseDistribution}', v_disease_distribution, true);
end;
$$;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
