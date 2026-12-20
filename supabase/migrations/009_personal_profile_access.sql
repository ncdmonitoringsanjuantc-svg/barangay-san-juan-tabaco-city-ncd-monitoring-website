revoke update on public.profiles from authenticated;
grant update (full_name, phone, avatar_url, updated_at) on public.profiles to authenticated;

create or replace function public.validate_own_avatar_path()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is not null
    and new.avatar_url is distinct from old.avatar_url
    and new.avatar_url is not null
    and split_part(new.avatar_url, '/', 1) <> auth.uid()::text then
    raise exception 'Profile pictures must belong to your own account';
  end if;
  return new;
end;
$$;

create trigger profiles_avatar_path_guard
before update of avatar_url on public.profiles
for each row execute function public.validate_own_avatar_path();

create policy avatars_owner_manage on storage.objects
  for all to authenticated
  using (
    bucket_id = 'avatars'
    and split_part(name, '/', 1) = auth.uid()::text
  )
  with check (
    bucket_id = 'avatars'
    and split_part(name, '/', 1) = auth.uid()::text
  );

grant select, insert, update, delete on storage.objects to authenticated;
grant select, update on public.user_settings to authenticated;
