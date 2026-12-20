# Administrator User Management

The `/users` route and sidebar entry are available only to an active administrator. The route guard improves the interface; Edge Function authorization and PostgreSQL RLS enforce permissions.

## Provisioning flow

1. An administrator submits staff details, a password (minimum 12 characters), and role in User Management.
2. The browser invokes `create-staff-account`; the service-role key is never sent to the browser.
3. The Edge Function verifies the caller's Auth JWT and active administrator profile, validates the requested role and area IDs, and creates a confirmed Supabase Auth user with the supplied password. No invitation email is sent.
4. The Auth trigger creates the profile. The function calls `admin_apply_user_record` to save the profile, canonical role, assignments, active status, and database audit events. If setup fails, it attempts to remove the incomplete Auth user.
5. The administrator shares the password through a separate secure channel. Users cannot change their own passwords; an administrator must update them through User Management.
6. Only active accounts with an active profile can use protected modules.

Passwords are sent over HTTPS directly to Supabase Auth's server-side Admin API. They are never written to profile or audit tables, logged, or returned in the response. Rotate any credentials that may have been exposed outside the approved secret store.

## Roles and geographic assignments

The only supported roles are `administrator` and `barangay_nurse`. Administrators can manage accounts and content, review the Activity Log, and have read-only access to household and NCD data. Barangay Nurses can view and manage household, NCD, registry, and map data across all geographic areas. Nurses do not need area assignments and cannot manage users or change roles; they can read the Activity Log.

Geographic areas remain useful for classifying records and reports, but no assignment is required to activate a Barangay Nurse. Existing area assignments are not used to limit nurse access.

Migration `011_two_role_access_control.sql` converts existing Health Officer, Barangay Health Worker, and Viewer accounts to inactive Barangay Nurse accounts for administrator review. Existing administrators and Barangay Nurses are preserved. Legacy accounts are not automatically reactivated. After review, an administrator can update an account's role or status.

Roles are stored in `user_roles` and mirrored to `profiles.role`. Historical geographic assignments remain in `user_zone_assignments` and `user_area_assignments`, but are not used to restrict nurse access.

## Account actions

Administrators can search, filter, sort, and paginate profiles; inspect account and sign-in state; edit profile fields, roles, and areas; activate/deactivate accounts; resend an invitation to an unconfirmed email; and directly set another user's password with confirmation. Password changes require at least 12 characters and no more than 72 bytes. The browser sends the password only to the administrator-authorized Edge Function, which updates Supabase Auth and records a sanitized audit event; it never includes the password in audit data. Self-service password changes and password-reset links are disabled in the application. Resending an invitation does not activate an inactive account. An administrator must review and activate it separately after the user completes email confirmation.

Sensitive account actions require confirmation. Deactivation changes the database status first, immediately blocking RLS access, then revokes Auth sessions. Session-revocation errors are reported explicitly for retry. Password-reset emails use Supabase Auth and may be subject to project email rate limits.

## Audit trail

Role, profile, account-status, and area changes are written to `activity_logs` in the same transaction as the database change. Account creation, invitation resends, administrator-managed password changes, sign-ins, and sign-outs are audited as well. Audit rows include the actor, affected profile, action, timestamp, and sanitized previous/new values where applicable. Passwords and tokens are never included in audit data. Browser clients cannot directly read or modify the table; the read-only Activity Log RPC returns authorized, filtered records to Administrators and Barangay Nurses.

## Deployment

Apply the project migrations in order, including `020_activity_log_access_and_queries.sql` and `021_admin_managed_password_changes.sql`, then deploy the function:

```powershell
npx supabase functions deploy create-staff-account
```

Supabase provides the function's server-only environment. Never place a service-role or secret key in `.env.local`, any `VITE_` variable, source code, GitHub Actions, or a static deployment. Bootstrap the first administrator through the documented one-time SQL process in [SETUP_GUIDE.md](./SETUP_GUIDE.md); thereafter, use the administrator interface.
