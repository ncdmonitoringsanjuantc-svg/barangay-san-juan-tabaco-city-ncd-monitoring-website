drop policy if exists households_read on public.households;
create policy households_read
  on public.households for select to authenticated
  using (public.current_role() in ('administrator', 'barangay_nurse'));

drop policy if exists household_map_points_read on public.household_map_points;
create policy household_map_points_read
  on public.household_map_points for select to authenticated
  using (public.current_role() in ('administrator', 'barangay_nurse'));

grant select on public.household_map_points, public.map_household_points to authenticated;
