# Administrator User Management

The `/users` route and its sidebar entry are available only to an active, non-demo administrator. The route guard is an interface safeguard; server-side role verification and PostgreSQL RLS enforce the actual permissions.

## Provisioning flow

1. The administrator submits staff details, role, and any approved geographic assignments from the User Management page.
2. The browser invokes `create-staff-account`; the service-role key is never sent to the browser.
3. The Edge Function verifies the caller's Auth JWT and active administrator profile, validates the requested role and area IDs, and sends a Supabase Auth invitation.
4. The Auth trigger creates a pending profile. The function calls `admin_apply_user_record` to save the profile, canonical role, assignments, and audit events transactionally.
5. The invitation redirects to the application's `/reset-password` page. After setting a password, the invited user remains pending until an administrator activates the account.
6. Only active accounts with an active profile can use protected database modules.

If transactional profile setup fails after an invitation is issued, the function attempts to remove the incomplete Auth account and reports whether cleanup succeeded. It does not report a successful account when a required database write fails.

## Roles and geographic assignments

Supported roles are `administrator`, `health_officer`, `barangay_nurse`, `barangay_health_worker`, and `viewer`. The selector is populated from `geographic_areas` in Supabase; the application does not invent Purok/zone records. A Barangay Health Worker must have at least one valid geographic assignment. Multiple approved areas are supported. Health Officers have community-wide health-area access; nurses may have optional area assignments; viewers have read-only public-information access.

Role assignments are stored in `user_roles`. Area permissions are stored in `user_zone_assignments`. `profiles.role` and `user_area_assignments` are retained only for compatibility; the role mirror is maintained by a database trigger, and current RLS checks use the canonical tables.

## Account actions

Administrators can search, filter, sort, and paginate real profile data; inspect invitation and sign-in state; edit profile fields, roles, and zones; activate/deactivate accounts; resend incomplete invitations; and send password-reset emails. Sensitive actions require a confirmation. Activation is rejected until the user's email invitation has been accepted. Deactivation changes the database status first, immediately blocking RLS access, then revokes Auth sessions; a session-revocation error is returned explicitly for retry.

The invitation resend action uses Supabase Auth's resend-signup confirmation endpoint and reports any Auth error. Supabase default email delivery may be rate-limited; configure an approved SMTP provider for operational use. Password reset requests use Supabase Auth email recovery and never expose or store a plaintext password.

## Audit trail

Role, profile, account-status, and zone changes are written to `activity_logs` in the same transaction as the database change. Invitations, invitation resends, and administrator-initiated password resets are audited as well. Audit rows include the actor, affected profile, action, timestamp, and previous/new values where applicable. Browser clients cannot modify or delete log rows; the Activity History page reads persisted log records.

## Deployment

After applying migrations through `004_admin_user_management.sql`, deploy the function:

```powershell
npx supabase functions deploy create-staff-account
```

Supabase provides the function's server-only environment. Never place a service-role or secret key in `.env.local`, any `VITE_` variable, source code, GitHub Actions, or a static deployment. Bootstrap the very first administrator through the documented one-time SQL process in [SETUP_GUIDE.md](./SETUP_GUIDE.md); thereafter, use the administrator interface.
