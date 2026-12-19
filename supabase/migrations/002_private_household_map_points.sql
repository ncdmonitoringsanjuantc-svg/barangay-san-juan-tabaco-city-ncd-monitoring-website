create or replace function public.current_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role::text
  from public.profiles
  where id = auth.uid() and is_active
$$;

create or replace function public.has_area_access(area bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_role() is not null
    and (
      public.current_role() = 'administrator'
      or exists (
        select 1
        from public.user_area_assignments
        where user_id = auth.uid() and area_id = has_area_access.area
      )
    ),
    false
  )
$$;

drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self
  on public.profiles for update
  using (id = auth.uid() and is_active)
  with check (id = auth.uid() and is_active);

revoke update on public.profiles from authenticated;
grant update (full_name, avatar_url, updated_at) on public.profiles to authenticated;

drop policy if exists households_read on public.households;
create policy households_read
  on public.households for select
  using (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and public.has_area_access(area_id)
  );

drop policy if exists households_write on public.households;
create policy households_write
  on public.households for all
  using (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and public.has_area_access(area_id)
  )
  with check (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and public.has_area_access(area_id)
  );

drop policy if exists records_read on public.ncd_records;
create policy records_read
  on public.ncd_records for select
  using (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  );

drop policy if exists records_write on public.ncd_records;
create policy records_write
  on public.ncd_records for all
  using (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  )
  with check (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and exists (
      select 1 from public.households h
      where h.id = household_id and public.has_area_access(h.area_id)
    )
  );

insert into public.geographic_areas (name, code)
values ('Barangay San Juan', 'san-juan')
on conflict (code) do nothing;

create table public.household_map_points (
  source_id text primary key,
  reference_no text not null unique,
  house_no text not null,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  area_id bigint not null references public.geographic_areas(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.household_map_points enable row level security;

create policy household_map_points_read
  on public.household_map_points for select
  using (
    public.current_role() in ('administrator','health_officer','barangay_nurse','barangay_health_worker')
    and public.has_area_access(area_id)
  );

create policy household_map_points_admin_write
  on public.household_map_points for all
  using (public.is_administrator())
  with check (public.is_administrator());

create index household_map_points_area_idx on public.household_map_points(area_id);

create view public.map_household_points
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
      filter (where r.id is not null and r.status in ('active','monitoring')),
    array[]::text[]
  ) as disease_categories,
  coalesce(bool_or(r.risk_level = 'high' and r.status in ('active','monitoring')), false) as high_risk
from public.household_map_points p
left join public.households h on h.reference_no = p.reference_no
left join public.ncd_records r on r.household_id = h.id
group by p.source_id, p.reference_no, p.house_no, p.latitude, p.longitude, p.area_id, h.id;

grant select on public.household_map_points, public.map_household_points to authenticated;
grant select on public.households, public.ncd_records to authenticated;
