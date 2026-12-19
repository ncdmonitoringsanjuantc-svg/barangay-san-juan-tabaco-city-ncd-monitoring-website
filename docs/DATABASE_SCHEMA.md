# Database Schema

The Supabase migrations are applied in order. Migration `004_admin_user_management.sql` adds the account-administration model.

- `profiles`: authentication-linked staff details, contact information, legacy role mirror, and `pending` / `active` / `inactive` status.
- `user_roles`: canonical system role for each user. Role changes are mirrored to `profiles.role` for existing application code.
- `geographic_areas`: approved geographic areas. The existing seed is the barangay record `san-juan`; subzones are not fabricated.
- `user_zone_assignments`: canonical geographic permissions. Historical rows are copied from `user_area_assignments`.
- `user_area_assignments`: retained as a legacy compatibility table; the application and RLS use `user_zone_assignments`.
- `households`: authorized household records and optional approved coordinates.
- `ncd_records`: household-linked disease monitoring records.
- `ncd_patient_registry`: person-level registry fields aligned with the supplied workbook structure.
- `announcements`, `health_resources`, `health_articles`: public content.
- `contact_inquiries`: support submissions.
- `activity_logs`: append-only audit events with actor, affected user, and optional previous/new JSON values.
- `user_settings`: per-user preferences.

The Edge Function uses the service role only on the server. It validates the active administrator and calls `admin_apply_user_record`, which updates profile fields, the canonical role, geographic assignments, account status, and corresponding audit events in a single database transaction. `admin_user_stats` returns account and role totals, including unaccepted invitations. `admin_log_user_action` records invitation-resend and password-reset requests. These functions are executable only by `service_role`.

Do not modify `profiles.role` directly for routine role changes. Use `user_roles`; its database trigger keeps the legacy profile role synchronized.
