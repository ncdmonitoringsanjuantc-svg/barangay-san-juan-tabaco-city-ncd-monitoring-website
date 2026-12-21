alter function public.health_dashboard_summary(date, date)
  rename to health_dashboard_summary_top_ten;

revoke all on function public.health_dashboard_summary_top_ten(date, date)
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
  v_summary jsonb;
  v_top_five jsonb;
begin
  v_summary := public.health_dashboard_summary_top_ten(p_start_date, p_end_date);

  select coalesce(jsonb_agg(item.value order by item.ordinality), '[]'::jsonb)
  into v_top_five
  from jsonb_array_elements(
    coalesce(v_summary -> 'maintenanceDistribution', '[]'::jsonb)
  ) with ordinality as item(value, ordinality)
  where item.ordinality <= 5;

  return jsonb_set(v_summary, '{maintenanceDistribution}', v_top_five, true);
end;
$$;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
