create or replace function public.normalize_maintenance_name(p_maintenance text)
returns text
language sql
immutable
set search_path = pg_catalog, public
as $$
  with source as (
    select lower(regexp_replace(
      translate(
        coalesce(p_maintenance, ''),
        U&'\00A0\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\202F\205F\3000\FEFF',
        '                '
      ),
      '[[:space:]]+',
      ' ',
      'g'
    )) as value
  ),
  parts as (
    select btrim(regexp_replace(
      regexp_replace(
        part.value,
        '[[:space:]]+[0-9]+([.,][0-9]+)?([[:space:]]*(mg|mcg|ug|g|ml|iu))?([[:space:]]*(tablet|tablets|tab|tabs|capsule|capsules|cap|caps|once|twice|daily|od|bd|bid|tid|qid).*)?$',
        '',
        'gi'
      ),
      '[0-9]+([.,][0-9]+)?[[:space:]]*(mg|mcg|ug|g|ml|iu)([[:space:]].*)?$',
      '',
      'gi'
    )) as value
    from source
    cross join lateral regexp_split_to_table(source.value, '[[:space:]]*[/+][[:space:]]*') as part(value)
  ),
  ingredients as (
    select distinct
      case lower(value)
        when 'losartan' then 'Losartan'
        when 'amlodipine' then 'Amlodipine'
        when 'telmisartan' then 'Telmisartan'
        when 'irbesartan' then 'Irbesartan'
        when 'metformin' then 'Metformin'
        else initcap(value)
      end as name
    from parts
    where value <> ''
  )
  select case
    when count(*) = 0 then 'Not Specified'
    when count(*) = 1 then min(name)
    else string_agg(
      name,
      ' + '
      order by
        case lower(name)
          when 'losartan' then 1
          when 'telmisartan' then 2
          when 'irbesartan' then 3
          when 'amlodipine' then 4
          when 'metformin' then 5
          else 100
        end,
        lower(name)
    )
  end
  from ingredients;
$$;

revoke all on function public.normalize_maintenance_name(text) from public, anon, authenticated;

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
  v_summary jsonb;
  v_disease_distribution jsonb;
  v_maintenance_distribution jsonb;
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

  select coalesce(
    jsonb_agg(jsonb_build_object('label', ranked.medication, 'value', ranked.total)
      order by ranked.total desc, ranked.medication),
    '[]'::jsonb
  )
  into v_maintenance_distribution
  from (
    select grouped.medication, grouped.total
    from (
      select normalized.medication, count(distinct normalized.id) as total
      from (
        select r.id, public.normalize_maintenance_name(r.maintenance) as medication
        from public.ncd_records r
        left join public.households h on h.id = r.household_id
        left join public.household_map_points p
          on p.source_id = r.household_point_source_id
          or (r.household_point_source_id is null and p.reference_no = r.household_reference)
        where r.status in ('active', 'monitoring')
          and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
          and (p_start_date is null or r.recorded_date >= p_start_date)
          and (p_end_date is null or r.recorded_date <= p_end_date)
      ) normalized
      where normalized.medication <> 'Not Specified'
      group by normalized.medication
    ) grouped
    order by grouped.total desc, grouped.medication
    limit 10
  ) ranked;

  return jsonb_set(
    jsonb_set(v_summary, '{diseaseDistribution}', v_disease_distribution, true),
    '{maintenanceDistribution}',
    v_maintenance_distribution,
    true
  );
end;
$$;

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;
