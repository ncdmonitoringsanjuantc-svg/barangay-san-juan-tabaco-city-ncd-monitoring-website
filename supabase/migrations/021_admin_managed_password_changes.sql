create or replace function public.admin_log_user_action(
  p_actor_id uuid,
  p_target_user_id uuid,
  p_action text,
  p_description text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if p_action not in (
    'invitation_resent',
    'password_reset_requested',
    'password_changed_by_admin',
    'account_created',
    'role_assigned'
  ) then
    raise exception 'Unsupported account activity action';
  end if;
  if not exists (
    select 1
    from public.profiles p
    join public.user_roles r on r.user_id = p.id
    where p.id = p_actor_id and p.is_active
      and p.account_status = 'active' and r.role = 'administrator'
  ) then
    raise exception 'Administrator permission required';
  end if;
  insert into public.activity_logs(user_id, affected_user_id, action, module, description)
  values (p_actor_id, p_target_user_id, p_action, 'user_management', p_description);
end;
$$;

revoke all on function public.admin_log_user_action(uuid, uuid, text, text) from public, anon, authenticated;
grant execute on function public.admin_log_user_action(uuid, uuid, text, text) to service_role;
