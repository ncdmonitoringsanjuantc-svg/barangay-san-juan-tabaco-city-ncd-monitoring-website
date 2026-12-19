# RLS Policies

Row Level Security is enabled for application tables exposed through Supabase.

- `current_role()` returns a role only for an active profile with `account_status = 'active'`.
- Administrators and Health Officers have community-wide health-area access. Nurses and Barangay Health Workers use `user_zone_assignments`; viewers do not gain access to private household or NCD records.
- `user_roles` and `user_zone_assignments` are readable only by the assigned user or an active administrator. Authenticated browser clients cannot insert, update, or delete either table.
- Account-management writes run through the `create-staff-account` Edge Function. It verifies the caller's signed-in user and checks the user's active administrator status in the database on every request.
- `admin_apply_user_record` performs profile, role, zone, status, and audit changes transactionally. It rejects invalid geographic IDs, BHW accounts without a zone, self role/status/zone changes, and removal or demotion of the last active administrator.
- Deactivated and pending profiles are rejected by authorization helpers immediately. The Edge Function also bans Auth sessions on deactivation and removes the ban on authorized reactivation.
- `activity_logs` can be read by administrators (or the user who created an event); authenticated clients cannot insert, update, or delete audit entries.
- Profile-picture objects are stored in the private `avatars` bucket; authenticated upload/removal is administrator-only.
- Public content is limited to published records. Private map points remain protected by role and area checks.
- `SUPABASE_SERVICE_ROLE_KEY` must remain in the Edge Function environment and must never be exposed to the Vue application, browser environment variables, or GitHub Pages.

Frontend route guards and hidden navigation improve the interface but are not the security boundary. Database RLS and server-side authorization remain required.
