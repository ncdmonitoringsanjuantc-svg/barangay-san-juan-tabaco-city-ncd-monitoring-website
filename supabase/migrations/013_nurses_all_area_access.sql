create or replace function public.has_area_access(area bigint)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(public.current_role() in ('administrator', 'barangay_nurse'), false)
$$;
