# AI Project Context: Barangay San Juan NCD Monitoring and Health Mapping

**Last reviewed:** 2026-12-20
**Repository:** `ncdmonitoringsanjuantc-svg/barangay-san-juan-tabaco-city-ncd-monitoring-website`

This document is a working orientation for future contributors and AI assistants. It describes the application as it exists in the repository, its data and authorization boundaries, and external setup that must not be assumed. Read it alongside the relevant source files before making changes.

## 1. What this project is

The Barangay San Juan NCD Monitoring and Health Mapping System is a Vue single-page web application for:

- Publishing community-facing information about the project, NCDs, health support, and verified barangay contacts.
- Giving authenticated, active staff a private dashboard, household health map, and NCD record workflows.
- Giving Administrators account, article, contact-directory, and audit-log management tools.
- Giving Barangay Nurses health-record workflows without administrator account-management permissions.

The public website is not a public patient portal. Public pages may display only published education/contact information and approved public geography. Patient-identifying records, exact household coordinates, and protected statistics belong to authenticated routes and are protected by PostgreSQL Row Level Security (RLS), not just by hidden buttons or client-side guards.

The supported application roles are exactly **Administrator** and **Barangay Nurse**. Account status is separately represented as `pending`, `active`, or `inactive`.

## 2. Current state and important caveats

- Public landing, public About, public NCD Information, public Contact & Support, and the split-screen Sign In experience are implemented.
- About, NCD Information, and Contact reuse the same Vue views in public and authenticated route trees. There are not separate public copies of those modules.
- Operational screens live under `/app`; old root-level operational paths redirect for compatibility.
- Supabase services, migrations `001`–`019`, and the account-management Edge Function are present in the repository.
- A production build passed during the latest implementation work: `npm run build` (`vue-tsc -b && vite build`). `git diff --check` also passed. There is no test/lint script in `package.json`.
- **Do not assume the hosted Supabase project has the latest migrations.** Migration `019_public_health_education.sql` was added to the repository, but was not applied remotely during the previous work. Confirm migration state with the authorized project owner before diagnosing missing public NCD content.
- A browser check showed the public site and sign-in rendering and confirmed that an unauthenticated request to `/app/health-map` redirects to sign-in. Supabase-backed public sections showed their configured error states in that local run; live credentials, RLS state, stored records, and hosted deployment were not confirmed by that check.
- Do not invent contact names, phone numbers, emails, addresses, office hours, map coordinates, emergency hotlines, patient information, or contributor photographs. Contact details are entered by an Administrator. Contributor photos were not found in repository assets, so the public and About pages use labeled placeholders.
- The private QGIS household-point source is not meant to be copied into `public/`. GIS import is a separate, privileged operation; do not assume points have been imported.
- The worktree has contained numerous pre-existing modified, deleted, and untracked files. Check `git status` before editing or staging; do not revert unrelated work.
- TypeScript/Vue source files have sibling emitted `.js` files in `src/` because the current TypeScript build emits alongside source. Treat `.ts` and `.vue` as source-of-truth, do not hand-edit emitted files, and re-run the build after changes.

## 3. Technologies

### Runtime and UI

- **Vue 3** with `<script setup>` single-file components.
- **TypeScript** in views, services, router, store, and shared content.
- **Vue Router 4** using HTML5 history and the GitHub Pages base path.
- **Pinia** for the authentication/session state store.
- **Poppins** loaded from Google Fonts; the interface uses maroon/red/orange, white, and neutral palettes.
- **lucide-vue-next** for icons.
- Responsive CSS, including a public mobile navigation menu and an authenticated mobile sidebar.

### Data, mapping, and utilities

- **Supabase JS** (`@supabase/supabase-js`) for Auth, PostgREST table access, Storage, Edge Function calls, RPC calls, and Realtime subscriptions.
- **Supabase / PostgreSQL** for relational data, database functions/triggers, and RLS.
- **Leaflet** for public and authenticated maps. The authenticated map uses the supplied QGIS boundary/road vectors and OpenStreetMap tiles.
- **fflate** to create the NCD-record `.xlsx` download in the browser.
- **Chart.js** and **leaflet.markercluster** are dependencies, but the currently inspected dashboard uses CSS/HTML visualizations and the active map code uses Leaflet markers; do not assume either package is used by every page.

### Build and hosting

- **Vite 6** with the Vue plugin; **TypeScript 5.7** and `vue-tsc` for type-check/build.
- **GitHub Actions** builds and publishes `dist` to **GitHub Pages**.
- The workflow uses Node.js 20 and copies `dist/index.html` to `dist/404.html` so Vue Router deep links work on Pages.
- The Vite base is `/barangay-san-juan-tabaco-city-ncd-monitoring-website/`; do not remove or hardcode around it without also updating routing, asset URLs, Auth redirect allowlists, and deployment.

## 4. Local development and configuration

From the repository root:

```powershell
npm install
Copy-Item .env.example .env.local
# Set the two public values in .env.local, then:
npm run dev
```

Frontend environment variables:

```dotenv
VITE_SUPABASE_URL=https://your-project-ref.supabase.co
VITE_SUPABASE_ANON_KEY=sb_publishable_your_key_here
```

The browser key must be a Supabase publishable/anonymous key. Never put `service_role`, secret API keys, database passwords, or other privileged credentials in a `VITE_` variable, source file, or static deployment. The GitHub Actions workflow expects `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` repository secrets.

The Supabase client is created in `src/services/supabase.ts`. It enables persistent browser sessions, token refresh, and URL-session detection. When either public setting is missing, `isSupabaseConfigured` is false and the app enters a clearly labeled preview/demo path. Demo sign-in is not real authentication and does not create durable Supabase data.

Useful commands:

```powershell
npm run dev
npm run build
npm run preview
npm run import:qgis-households -- "C:\path\to\House_3.js"
```

The last command is a privileged optional import; see the GIS section before running it. No test runner is currently declared in `package.json`.

## 5. Routing and access control

The route definitions and navigation guards are in `src/router/index.ts`; role allowlists are in `src/roleAccess.ts`.

| Route | Access and purpose |
| --- | --- |
| `/` | Public landing page |
| `/about` | Public shared About view |
| `/ncd-information` | Public shared NCD education view; only published content should be returned |
| `/contact-support` | Public shared contact directory; only active/published contacts and published office data should be returned |
| `/login` | Supabase email/password sign-in; no public account registration |
| `/forgot-password` | Supabase password recovery email |
| `/reset-password` | Auth-link password reset flow |
| `/app` | Protected Dashboard |
| `/app/health-map` | Protected household/NCD map |
| `/app/ncd-records` | Protected record management |
| `/app/ncd-information` | Shared information view in the application shell |
| `/app/about` | Shared About view in the application shell |
| `/app/contact-support` | Shared contact directory in the application shell |
| `/app/users` | Administrator-only User Management |
| `/app/activity` | Read-only Activity Log for Administrators and Barangay Nurses |
| `/app/profile` | Signed-in user's profile |
| `/app/settings` | Signed-in user's preferences |

`/contact` and `/contact-public` redirect to `/contact-support`. Legacy operational paths such as `/dashboard`, `/health-map`, `/ncd-records`, `/analytics`, `/households`, `/users`, `/activity`, `/profile`, and `/settings` redirect under `/app`. There is no active standalone Analytics or Household Management view: `/app/analytics` redirects to `/app`, and `/app/households` redirects to `/app/ncd-records`. Older source/generated files for removed screens should not be treated as routable features.

### Sign-in and route guard behavior

1. The router restores the Supabase session for protected routes and `/login`.
2. The auth store reads the signed-in user, their `profiles` row, and canonical role from `user_roles`.
3. Missing profile/role or unsupported role signs the user out; `is_active` and `account_status` must indicate an active account for app access.
4. Protected routes redirect unsigned users to `/login?redirect=...`.
5. After sign-in, `LoginView.vue` permits only a resolved `/app` route that appears in that user's role allowlist; unsafe, public, unknown, or unauthorized destinations fall back to `/app`.
6. `/app/users` and `/app/activity` also have administrator-only route metadata. UI hiding is supplementary: Edge Function authorization and database RLS remain the enforcement boundary.
7. The public website remains browsable without sign-in. If an already-authenticated user selects “Open system,” the public navigation links to `/app`.

The login screen has client-side email/password validation, a show/hide password control, busy/error states, and a safe return path. Forgot-password uses Supabase Auth. There is no public signup form. In preview mode, a valid-looking email and minimum-length password open the demo; that must not be mistaken for a real account.

## 6. User-facing features

### Public landing page (`PublicLandingView.vue`)

- Sticky navigation to Home, About, NCD Information, and Contact & Support; active-section state and smooth anchor navigation on the landing page; accessible mobile menu.
- Hero introducing the system, with “Explore the System” and Sign In actions.
- A real public GIS preview based on the approved boundary and road layers. It does not show patient names, health records, or private household coordinates.
- About preview with the general objective, shared specific objectives, intended users, mission, vision, proponent, and developers. Contributor portraits are placeholders pending verified image assets.
- NCD introduction, up to six active disease categories and six health-topic categories, featured article previews, and links into the full information center. Data comes from Supabase; loading, empty, retry, and error states are present.
- Contact preview for published Captain/Nurse/BHW entries and office information, including phone/email/directions links when data exists. The service strip points residents toward NCD monitoring, checkups, household information, community programs, and general barangay assistance. No inquiries or form are present.
- A preview of Dashboard, Community Health Map, Analytics and Reports, Household Management, NCD Record Management, and public NCD Information. Restricted feature links go through `/app` routes and therefore require authentication.
- Call-to-action and maroon footer with project information, quick links, and verified office information only.

### Shared About view (`AboutView.vue`)

- Explains the system, why it was developed, objectives, features, intended roles, mission/vision, project team, and technologies.
- Reuses project identity data in `src/content/projectInfo.ts` rather than maintaining separate contributor/objective copies.
- Uses the reusable map composable for the public boundary/road context. Links target public routes or `/app` according to the current route.

### NCD Information Center (`NCDInformationView.vue`)

- Public and authenticated browsing use the same component and Supabase content service.
- Introductory NCD explanation and simple education cards address risk factors, everyday habits, early detection, prevention, and ongoing care.
- Disease and topic categories, search, category/type/topic filtering, popular topics, featured articles, and recent published articles.
- Article detail pages render organized sections such as overview, types, symptoms, risk factors, complications, prevention, management, monitoring, when to seek care, related articles, and source references.
- Admin content workspace manages article and category records, image upload/removal, preview, publication/featured/archive state, and category activation/order. A manager is shown only to an active, authenticated Administrator; Nurses and the public are readers.
- Images are in a private `ncd-information` Storage bucket. The service requests short-lived signed URLs. Public image access relies on migration 019's RLS policy, which allows only images associated with published, non-archived articles.
- Migrations seed the disease categories Hypertension, Diabetes, Heart Disease, Kidney Disease, Cancer, and Chronic Respiratory Disease, plus health topics. Actual article text/content is managed in the database; do not assume all desired articles are present just because categories are seeded.

### Contact & Health Support (`ContactView.vue`)

- Public and authenticated versions reuse one component. The authenticated version is inside `AppShell`; the public version is under `PublicSiteLayout`.
- Displays published Barangay Captain and Nurse profiles, all published BHW profiles, office details, office map/directions, operating/consultation schedules, and available contact methods.
- Help cards route five common needs to the appropriate Nurse, BHW, Captain, or office: NCD monitoring, checkups, household health information, community programs, and barangay assistance.
- Contact directory search covers name, position, assigned service area, phone, and office location; filters include position and BHW service area. It includes clear/reset, loading, error, empty, and missing-data states.
- `tel:` and `mailto:` actions are created only when contact data exists. Directions links must be secure HTTPS URLs entered by an Administrator. Do not supply unverified emergency numbers or coordinates.
- Active Administrators can manage personnel and office details, upload/replace JPG/PNG/WebP photos, change active/published state, preview, and save. Nurses have read-only access. The service limits profile photos to 5 MB.
- The module has **no Send Inquiry button, form, message input, or submission workflow**. The legacy `contact_inquiries` table is retained for historical data but browser access and anonymous inserts were revoked in migration 018.

### Authenticated App Shell (`AppShell.vue`)

- Sidebar navigation, top bar, role/name profile control, notifications popover, logout, and responsive mobile drawer.
- Sidebar items are filtered using the role-navigation allowlist. User Management is Administrator-only; the read-only Activity Log is available to active Administrators and Barangay Nurses.
- Dark/light theme toggle persists in browser `localStorage` under `ncd-monitor-theme`. Settings data also contains email/health-alert preferences; those preferences are not proof that email delivery is implemented.
- Notification polling runs every 60 seconds; users can mark one/all as read. Database notifications include announcement publication. NCD record review notifications are disabled; notification failures are displayed.

### Dashboard (`DashboardView.vue`)

- Calls the role-checked PostgreSQL RPC `health_dashboard_summary`, not a client-side query that returns every patient's records.
- Displays aggregate household and NCD totals, linked-household count, a leading disease category, non-archived NCD records by Purok, age distribution, disease distribution, common maintenance entries, and a 12-month trend. Archived NCD records are excluded from these summaries. The summary service validates the RPC response shape and surfaces errors.
- Realtime subscriptions to NCD, household, and map-point changes debounce a dashboard refresh.
- Current Dashboard invocation uses the RPC's default date scope; the RPC accepts optional start/end dates, but do not assume a standalone Analytics page or date-filter UI is currently routed.

### Community Health Map (`HealthMapView.vue`)

- Leaflet map with OpenStreetMap tile layer and supplied public GeoJSON for the barangay boundary and road network.
- Private household markers are fetched from `map_household_points` and are available only to an active Administrator or Nurse under RLS. Markers use disease-priority colors; map legend explains the categories.
- Search by household reference, filters by Purok/disease, layer toggles, marker counts, geographic summary by Purok, zoom extent reset, full-screen control, and distance measurement.
- Selecting an authorized marker loads its NCD records into a detail panel. An active Nurse can add/edit a linked NCD record there. Realtime changes refresh points/records.
- Without Supabase, public geographic layers can still load but exact household markers do not. Unmatched NCD record references remain in records/dashboard and do not get fabricated markers or household rows.

### NCD Record Management (`NCDRecordManagementView.vue`, `NcdRecordEditor.vue`)

- Search, filter by disease/Purok, sort by table columns including Date & Time Added, refresh, loading/empty/error states, and `.xlsx` export.
- Active Nurses create/update NCD entries, which save immediately; they can also archive and restore records. Administrators can read/export but are read-only for health records.
- The editor validates positive household numbers, names, one of the four current record categories (`hypertension`, `diabetes`, `cardiovascular`, `other`), Purok 1–6, a valid birth date, and maintenance text.
- Household references are normalized to `H-` plus a zero-padded numeric value. Exact matching with a private map point adds the point link. A nonmatching positive number is still saved as an unmapped record.
- New records are saved immediately and use the database `created_at` timestamp for the Date & Time Added column. Legacy review metadata and history remain in the database to preserve existing audit records; they are no longer part of the record-management UI.
- Export is generated client-side using `fflate`; columns include household number, name, disease category, Purok, birthdate, and maintenance. The export path fetches all matching records in pages rather than silently exporting only the visible page.

### Administrator User Management (`UserManagementView.vue`)

- Administrator-only search, role/status filters, sorting, pagination, account status/role/profile display, and account statistics.
- Create staff accounts, edit profile/role/status, upload a private avatar, activate/deactivate accounts, resend invitation for an unconfirmed user, and send password-reset email.
- Initial manually-created password must be at least 12 characters and no more than 72 UTF-8 bytes. The flow sends no initial email; instructions state that a password should be shared using an approved secure channel.
- Browser client invokes the `create-staff-account` Supabase Edge Function. It never uses the service key directly.

### Activity Log, Profile, Settings, authentication

- **Activity Log** (`ActivityView.vue`): paginated, searchable, filterable, read-only audit rows with actor and affected-user names, role, action/module, timestamp, description, and sanitized previous/new values. Migration 020 authorizes the read RPC for active Administrators and Barangay Nurses and revokes direct browser table access and all browser writes.
- Successful sign-in/sign-out events use the restricted `record_auth_activity` RPC. Household/NCD changes and account management retain their existing trigger/function logging; NCD archive restoration is recorded distinctly.
- **Profile** (`ProfileView.vue`): signed-in user can update allowed personal name/phone, upload a private avatar, and update their own password; role, status, email, department, and position are not self-editable.
- **Settings** (`SettingsView.vue`): per-user email-notification and health-alert preferences stored in `user_settings`. The UI describes email as a saved preference for when delivery is configured; do not claim outbound email notification delivery is working.
- **Forgot Password / Reset Password**: Supabase Auth recovery link, then password update. The redirect must be allowlisted in Supabase Auth settings.

## 7. Data model and data flow

The authoritative schema is the ordered SQL in `supabase/migrations/`; the overview is in `docs/DATABASE_SCHEMA.md`.

### Principal tables and views

- `profiles`: Auth-linked profile, name/email/contact/department/position/avatar, active flag, and account status.
- `user_roles`: canonical role for each Auth user; triggers mirror role information into `profiles.role`.
- `geographic_areas`: locality/Purok classification.
- `user_zone_assignments` and legacy `user_area_assignments`: retained compatibility/management data; current active Nurse data access is not limited by assigned areas.
- `households`: household information and optional area/coordinates, with role policies and audit triggers.
- `household_map_points`: protected QGIS point identifiers/references/coordinates/area. The `map_household_points` view presents authorized map data and linked record summaries to authorized users.
- `ncd_records`: shared source for record management, dashboard aggregates, and map linkage. It contains household reference/link, person names, disease category, Purok, birthdate, maintenance, risk, recorded/follow-up dates, status and review metadata.
- `ncd_patient_registry`: legacy workbook-shaped person registry (Purok, name, birth date, HPN, DM, maintenance, household number). It is separate from the current `ncd_records` form and map flow; no workbook patient rows are bundled/imported automatically.
- `ncd_record_review_history`: append-only record review/status history.
- `health_information_categories`: `disease`/`topic` categories with slug, description, order, and active state.
- `health_articles`: article content, category, structured educational sections, tags, references, feature/publication/archive flags, image path, and audit metadata.
- `contact_directory_people`: Captain/Nurse/BHW profile, service area, contacts, location/schedule, image path, display order, active/published flags.
- `contact_directory_office`: single office row (`id = 1`) for barangay/city/province/address/hours/contact/directions/publication state.
- `activity_logs`: append-only account/security/health-system audit events.
- `user_settings`, `user_notifications`: private per-user preferences and notifications.
- `announcements`, `health_resources`, and `contact_inquiries` remain as legacy/retained database structures even though the old announcement and inquiry UI workflows are not active. The inquiry table is not browser-writable/readable after migration 018.

### Record creation and map linkage

1. Nurse enters household number and patient/NCD fields in the shared editor.
2. Client validates the input, formats the household reference, and queries the private point reference.
3. If an exact point reference exists, `household_point_source_id` links the record to the QGIS point. Otherwise the NCD record is still saved as an unmapped record.
4. PostgreSQL RLS and trigger/function logic validate access, archive/restore transitions, uniqueness, and audit history.
5. Dashboard RPC returns aggregate values; map queries are role-protected; Realtime causes views to refresh.

### Education and contacts

- Public/app views call shared services (`src/services/content.ts` and `src/services/contactDirectory.ts`).
- Client-side filters improve navigation, but database policies define which rows can be returned. UI filtering is not a privacy boundary.
- Photos are kept in private Storage buckets. The services request signed URLs; old images are removed after successful replacement where possible, and cleanup failures are surfaced as warnings.
- Contact data is only displayed when the matching record is active and published (or the office record is published). No fallback fake data is added.

## 8. Roles, server operations, and RLS

The detailed policy overview is in `docs/RLS_POLICIES.md`. The key current model is:

| Capability | Administrator | Barangay Nurse | Anonymous visitor |
| --- | --- | --- | --- |
| Public pages and published education | Read | Read | Read published content after migration 019 |
| Published contact directory/office | Read | Read | Read only active/published directory and published office |
| Draft education/contact management | Create/update/publish/manage | No | No |
| NCD records, households, exact map points | Read-only | Read/create/update across all areas | No |
| User/role/account management | Manage through Edge Function | No | No |
| Activity Log | Read-only | Read-only | No |
| Profile/settings | Own allowed fields | Own allowed fields | No |

`current_role()` and policies require an active profile; a valid Auth session alone is insufficient. Frontend routes and menus improve usability but are not the security boundary. Do not add broad anonymous grants or weaken RLS to “fix” empty pages.

The `create-staff-account` Edge Function:

- Accepts only allowed origins and POST requests, validates JSON and action data, verifies the caller's Auth JWT, and independently checks that the caller is an active Administrator.
- Uses a server-side service key only inside the function to list/create/update accounts, sign private avatar URLs, and call restricted RPCs.
- Supports listing, account creation, account update/deactivation/activation, invitation resend, and password reset.
- Writes audit information and surfaces partial failures, such as a deactivation succeeding while session revocation fails.
- Never returns or logs created passwords. Initial passwords are sent only to Supabase Auth's server API.

Never copy service-role secrets from local environment, Supabase function environment, or temporary Supabase files into chat, generated documentation, frontend code, or a commit.

## 9. GIS details and private point import

- Public files are the approved San Juan boundary and road GeoJSON under `public/gis/`; the map view also fetches OpenStreetMap tiles with attribution.
- The public landing map uses `src/composables/usePublicAreaMap.ts` and only public geometry.
- The QGIS2Web `House_3.js` source has exact household coordinates and must stay outside public assets/versioned public paths. GIS details are documented in `docs/GIS_INTEGRATION.md`.
- `scripts/import-qgis-households.mjs` accepts a local QGIS2Web `House_3.js` file, checks its expected format and CRS84/WGS84 point geometry, rejects duplicate references, and upserts `source_id`, `reference_no`, coordinates, and area to `household_map_points` in batches of 100.
- The one-off importer requires `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` in the trusted local process. It does not import names or health records and must not write the source file into `public/`.
- The shipped QGIS household references use forms like `H-01`. Registry rows from the legacy workbook have not been reconciled with point references.

## 10. Migration history (high-level)

Apply migrations in order and inspect the target before pushing:

1. `001_initial_schema.sql` — initial profile, geographic, household, NCD, content, inquiries, audit, and settings schema/policies; starts with legacy roles.
2. `002_private_household_map_points.sql` — protected QGIS household points and map view.
3. `003_ncd_patient_registry.sql` — workbook-matched legacy person registry.
4. `004_admin_user_management.sql` — account status, canonical role/area assignment structures, account-management RPCs and policies.
5. `005_profiles_authenticated_select.sql` — profile select grant constrained by RLS.
6. `006_account_created_audit_action.sql` — account-action audit helper.
7. `007_health_dashboard_summary.sql` — initial authorized dashboard summary.
8. `008_health_record_review_and_audit.sql` — review history, record guards, audit functions/triggers.
9. `009_personal_profile_access.sql` — restricted own-profile/avatar access.
10. `010_user_notifications.sql` — per-user notification storage and publication/review triggers.
11. `011_two_role_access_control.sql` — final two-role model, legacy-role conversion to inactive Nurse accounts for review, role/RLS/account policy replacement.
12. `012_nurse_global_household_read.sql` — active Nurses can read points/households across all areas.
13. `013_nurses_all_area_access.sql` — removes geographic assignment constraints for active Nurses.
14. `014_map_linked_ncd_records.sql` — shared NCD record/map linkage and Realtime.
15. `015_unmapped_household_ncd_records.sql` — positive household numbers do not need a matching point; unmatched records remain usable without map markers.
16. `016_dashboard_analytics_summary.sql` — richer role-protected aggregate RPC.
17. `017_ncd_information_center.sql` — categories, structured article fields, seeded categories/content migration, private article-image bucket and role policies.
18. `018_contact_directory.sql` — official contact/office tables, private photo bucket with approved published read policies, and revokes browser access to legacy inquiries without deleting records.
19. `019_public_health_education.sql` — anonymous SELECT for active categories and published/non-archived articles/images only. **This migration is in the repo but was not confirmed applied to a hosted project.**
20. `020_activity_log_access_and_queries.sql` — role-protected Activity Log access, filtered queries, and NCD restoration auditing.
21. `021_admin_managed_password_changes.sql` — administrator-managed password changes and audit support.
22. `022_count_all_non_archived_ncd_records.sql` — dashboard and map summaries count all non-archived NCD records.
23. `023_direct_ncd_record_saves.sql` — nurse-created NCD records save immediately; legacy review history is retained, and new record Activity Log entries no longer claim review.

Read `docs/SETUP_GUIDE.md` before applying hosted migrations. Do not run `supabase db reset` against a hosted project. A successful Vite build does not prove that migrations, Auth redirect URLs, Edge Function secrets, GIS import, directory content, or deployment are configured.

## 11. Deployment and external setup

- `.github/workflows/deploy.yml` runs on pushes to `main` and manual dispatch, uses Node.js 20, `npm ci`, and `npm run build`, then deploys GitHub Pages.
- Configure GitHub Pages to use GitHub Actions.
- Configure the GitHub repository secrets with the **public** Supabase URL and publishable key.
- Configure Supabase Auth Site URL and Redirect URLs for the GitHub Pages base path, plus localhost URLs for development. Include reset/invitation callback paths as documented in `docs/SETUP_GUIDE.md`.
- Apply approved migrations, configure/deploy `create-staff-account`, and set the Edge Function server secrets in Supabase. Never place the function service key in GitHub Pages.
- Bootstrap the initial Administrator using the documented one-time procedure; afterwards use User Management.
- Populate approved contact data and article content through the Administrator UI. The contact directory must use verified data.
- Import exact QGIS points only with an authorized source file and the privileged local import procedure.

## 12. Useful code map

| Area | Source |
| --- | --- |
| Root app and mount | `src/App.vue`, `src/main.ts` |
| Routes and guards | `src/router/index.ts` |
| Role allowlist | `src/roleAccess.ts` |
| Auth/session store | `src/stores/auth.ts` |
| Supabase client | `src/services/supabase.ts` |
| Public shell/footer | `src/views/PublicSiteLayout.vue` |
| Public landing | `src/views/PublicLandingView.vue` |
| Sign-in/recovery | `src/views/LoginView.vue`, `src/views/ForgotPasswordView.vue`, `src/views/ResetPasswordView.vue` |
| Authenticated shell | `src/views/AppShell.vue` |
| Shared About | `src/views/AboutView.vue`, `src/content/projectInfo.ts` |
| Shared NCD education UI | `src/views/NCDInformationView.vue`, `src/services/content.ts` |
| Shared contact UI | `src/views/ContactView.vue`, `src/services/contactDirectory.ts` |
| Dashboard and aggregates | `src/views/DashboardView.vue`, `src/services/healthDashboard.ts` |
| Map and private map queries | `src/views/HealthMapView.vue`, `src/services/mapService.ts`, `src/composables/usePublicAreaMap.ts` |
| NCD records/editor/export | `src/views/NCDRecordManagementView.vue`, `src/components/NcdRecordEditor.vue`, `src/services/healthRecords.ts`, `src/services/ncdRecordsWorkbook.ts` |
| Realtime | `src/services/healthRealtime.ts` |
| User management and server validation | `src/views/UserManagementView.vue`, `src/services/adminUsers.ts`, `supabase/functions/create-staff-account/index.ts` |
| Own profile/settings/notifications | `src/views/ProfileView.vue`, `src/views/SettingsView.vue`, `src/services/profile.ts`, `src/services/notifications.ts` |
| Database access overview | `docs/DATABASE_SCHEMA.md`, `docs/RLS_POLICIES.md`, `supabase/migrations/` |
| GIS import and handling | `scripts/import-qgis-households.mjs`, `docs/GIS_INTEGRATION.md` |
| CI deployment | `.github/workflows/deploy.yml`, `vite.config.ts` |

## 13. Guidance for the next contributor

1. Inspect the current worktree and the exact source files before editing; do not assume the prior conversation's summary matches current files.
2. Keep public and authenticated content shared where a module already has a shared component. Preserve public route access without exposing private data.
3. Verify authorization in database policies and server code; route guards alone are insufficient.
4. Treat `profiles`, `user_roles`, account status, and RLS as related but distinct parts of authorization. Do not add roles without an explicit request and a complete migration/guard update.
5. Preserve unmapped NCD records as valid records; do not fabricate household points or silently discard unmatched entries.
6. Keep the private QGIS source and all household/patient data out of public static assets and generated summaries.
7. For missing public NCD content, verify migration 019 and published data rather than weakening RLS. For empty contact results, check whether verified directory records are active/published.
8. Do not automatically execute hosted migration pushes, privileged imports, or Edge Function deployment. Confirm the target project and authorization first.
9. Keep documentation aligned with changes. The setup and security guides are `docs/SETUP_GUIDE.md`, `docs/RLS_POLICIES.md`, `docs/DATABASE_SCHEMA.md`, `docs/GIS_INTEGRATION.md`, and `docs/USER_MANAGEMENT.md`.
10. Run `npm run build` and `git diff --check` after code changes. Check the generated sibling `.js` files and the worktree status, but edit source `.ts`/`.vue`, not emitted artifacts.
