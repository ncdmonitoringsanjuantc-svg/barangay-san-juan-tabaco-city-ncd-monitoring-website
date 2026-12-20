create or replace function public.enforce_ncd_record_review()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_role text := public.current_role();
begin
  if tg_op = 'INSERT' then
    if v_role is distinct from 'barangay_nurse' then
      raise exception 'Only an active Barangay Nurse may add NCD records';
    end if;
    new.created_by := auth.uid();
    new.submitted_by := auth.uid();
    new.review_status := 'verified';
    new.reviewed_by := null;
    new.reviewed_at := null;
    return new;
  end if;

  if v_role not in ('administrator', 'barangay_nurse') then
    raise exception 'You are not permitted to update NCD records';
  end if;

  new.created_by := old.created_by;
  new.submitted_by := old.submitted_by;

  if old.status is distinct from 'archived' and new.status = 'archived' then
    new.review_status := 'archived';
    new.reviewed_by := auth.uid();
    new.reviewed_at := now();
  elsif old.status = 'archived' and new.status is distinct from 'archived' then
    new.review_status := 'verified';
    new.reviewed_by := null;
    new.reviewed_at := null;
    new.review_comment := null;
  else
    new.review_status := old.review_status;
    new.reviewed_by := old.reviewed_by;
    new.reviewed_at := old.reviewed_at;
    new.review_comment := old.review_comment;
  end if;
  return new;
end;
$$;
