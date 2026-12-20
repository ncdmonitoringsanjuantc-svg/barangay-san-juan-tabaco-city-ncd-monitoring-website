alter table public.ncd_records
  alter column household_id drop not null,
  add column household_point_source_id text references public.household_map_points(source_id) on delete restrict,
  add column first_name text,
  add column last_name text,
  add column purok text,
  add column birth_date date,
  add column maintenance text;

alter table public.ncd_records
  add constraint ncd_records_map_patient_fields_check
  check (
    household_point_source_id is null
    or (
      nullif(btrim(first_name), '') is not null
      and char_length(first_name) <= 100
      and nullif(btrim(last_name), '') is not null
      and char_length(last_name) <= 100
      and disease_category in ('hypertension', 'diabetes', 'cardiovascular', 'other')
      and purok is not null
      and purok in ('Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6')
      and birth_date is not null
      and nullif(btrim(maintenance), '') is not null
      and char_length(maintenance) <= 500
    )
  );

create unique index ncd_records_map_patient_disease_unique
  on public.ncd_records (
    household_point_source_id,
    lower(btrim(first_name)),
    lower(btrim(last_name)),
    birth_date,
    lower(btrim(disease_category))
  )
  where household_point_source_id is not null;

create or replace function public.validate_ncd_map_household()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_reference_no text;
begin
  if new.household_point_source_id is null then
    if tg_op = 'INSERT' then
      raise exception 'Select an existing household map point for the NCD record';
    elsif old.household_point_source_id is not null then
      raise exception 'An NCD record cannot be detached from its household map point';
    end if;
    return new;
  end if;

  select p.reference_no
  into v_reference_no
  from public.household_map_points p
  where p.source_id = new.household_point_source_id;

  if v_reference_no is null
    or v_reference_no !~ '^H-(0[1-9]|[1-9][0-9]|[1-3][0-6][0-9]|37[0-3])$' then
    raise exception 'Household number must match an authorized map point from H-01 to H-373';
  end if;

  new.household_id := null;
  return new;
end;
$$;

drop trigger if exists ncd_records_map_household_guard on public.ncd_records;
create trigger ncd_records_map_household_guard
before insert or update of household_point_source_id, household_id on public.ncd_records
for each row execute function public.validate_ncd_map_household();

drop policy if exists ncd_records_read on public.ncd_records;
drop policy if exists ncd_records_nurse_insert on public.ncd_records;
drop policy if exists ncd_records_nurse_update on public.ncd_records;
drop policy if exists records_read on public.ncd_records;
drop policy if exists records_write on public.ncd_records;
drop policy if exists records_insert on public.ncd_records;
drop policy if exists records_update on public.ncd_records;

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
    )
  );

create policy ncd_records_nurse_insert
  on public.ncd_records for insert to authenticated
  with check (
    public.current_role() = 'barangay_nurse'
    and household_point_source_id is not null
    and exists (
      select 1
      from public.household_map_points p
      where p.source_id = household_point_source_id
        and public.has_area_access(p.area_id)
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
    )
  );

drop policy if exists ncd_review_history_authorized_read on public.ncd_record_review_history;
create policy ncd_review_history_authorized_read
  on public.ncd_record_review_history for select to authenticated
  using (
    exists (
      select 1
      from public.ncd_records r
      left join public.households h on h.id = r.household_id
      left join public.household_map_points p on p.source_id = r.household_point_source_id
      where r.id = ncd_record_review_history.ncd_record_id
        and public.current_role() in ('administrator', 'barangay_nurse')
        and public.has_area_access(coalesce(p.area_id, h.area_id))
    )
  );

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
  or (r.household_point_source_id is null and r.household_id = h.id)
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
  left join public.household_map_points p on p.source_id = r.household_point_source_id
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
    left join public.household_map_points p on p.source_id = r.household_point_source_id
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
    left join public.household_map_points p on p.source_id = r.household_point_source_id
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
    select a.name as area_name, count(*) as total
    from public.ncd_records r
    left join public.households h on h.id = r.household_id
    left join public.household_map_points p on p.source_id = r.household_point_source_id
    join public.geographic_areas a on a.id = coalesce(p.area_id, h.area_id)
    where r.status in ('active', 'monitoring')
      and (v_role = 'administrator' or public.has_area_access(coalesce(p.area_id, h.area_id)))
      and (p_start_date is null or r.recorded_date >= p_start_date)
      and (p_end_date is null or r.recorded_date <= p_end_date)
    group by a.id, a.name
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

revoke all on function public.health_dashboard_summary(date, date) from public, anon;
grant execute on function public.health_dashboard_summary(date, date) to authenticated;

alter table public.ncd_records replica identity full;
alter table public.households replica identity full;
alter table public.household_map_points replica identity full;

do $$
declare
  v_publication_all_tables boolean;
begin
  select puballtables
  into v_publication_all_tables
  from pg_publication
  where pubname = 'supabase_realtime';

  if not found then
    raise exception 'Supabase Realtime publication was not found';
  end if;

  if not v_publication_all_tables and not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'ncd_records'
  ) then
    execute 'alter publication supabase_realtime add table public.ncd_records';
  end if;
  if not v_publication_all_tables and not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'households'
  ) then
    execute 'alter publication supabase_realtime add table public.households';
  end if;
  if not v_publication_all_tables and not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'household_map_points'
  ) then
    execute 'alter publication supabase_realtime add table public.household_map_points';
  end if;
end;
$$;
