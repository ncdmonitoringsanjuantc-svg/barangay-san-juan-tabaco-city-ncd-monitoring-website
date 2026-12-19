# Supabase Setup Guide

This guide walks through connecting the website to a new Supabase project, configuring the first administrator, loading the private QGIS household points, and deploying the site to GitHub Pages. Follow the sections in order. The hosted Supabase project has not been configured by this repository, so the steps below are instructions—not confirmation that a live database or login is already working.

## What you need

- Access to this GitHub repository and permission to change its settings.
- A Supabase account.
- Node.js 20 or newer and npm.
- The project files on your Windows computer.
- The original QGIS export, if you intend to import private household locations.

Use test accounts and non-sensitive test data while setting up. Household locations and NCD information are sensitive. Only import or enter real information after the appropriate authorization, privacy safeguards, and access controls are in place.

## 1. Create a Supabase project

1. Open [Supabase](https://supabase.com/dashboard) and sign in.
2. On the dashboard, click **New project**.
3. Select the organization that should own this project. If you do not have one, create an organization and continue.
4. Enter a project name, such as `Barangay San Juan NCD Monitoring`.
5. Create a strong **Database Password**. Save it in an approved password manager. It is not your Supabase account password or an application user's password.
6. Choose the region closest to your users from the available regions.
7. Leave the plan at the approved level for your organization.
8. Click **Create new project** and wait for provisioning to finish.

Keep the database password private. The CLI may ask for it when you link the project. Do not put it in the website's `.env.local` file or in GitHub Actions secrets.

## 2. Find the project URL, project reference, and keys

1. In the new project, click **Connect** near the top of the project dashboard. Copy the **Project URL**; it looks like `https://your-project-ref.supabase.co`.
2. In the same dialog, copy the **publishable key** for a web application. It begins with `sb_publishable_`.
3. If the dialog does not show a publishable key, open **Project Settings** (the gear icon in the left sidebar), then click **API Keys**. Select the **Publishable and secret API keys** tab. If you see **Create new API keys**, click it and confirm; then copy the publishable key.
4. Find the **Project Reference** in **Project Settings > General**, or in the project dashboard URL after `/project/`.

The website's `VITE_SUPABASE_ANON_KEY` setting accepts the publishable key. Publishable keys are intended to be visible in browser code; they do not replace Row Level Security (RLS). Do not use a secret key or `service_role` key in a browser.

## 3. Add the public app settings locally

1. Open this repository folder in VS Code.
2. In VS Code, choose **Terminal > New Terminal**.
3. Confirm that the terminal is at the repository root—the folder containing `package.json`.
4. Create your local settings file. The command below is for **PowerShell**. If your terminal prompt shows `MINGW64` or `bash`, use the Git Bash command instead:

   ```powershell
   Copy-Item .env.example .env.local
   notepad .env.local
   ```

   ```bash
   cp .env.example .env.local
   ```

   Later commands marked PowerShell should also be run in a PowerShell terminal. In VS Code, use the terminal dropdown next to the plus button and choose **PowerShell** to open one.

5. Replace the example values with your project URL and publishable key:

   ```dotenv
   VITE_SUPABASE_URL=https://your-project-ref.supabase.co
   VITE_SUPABASE_ANON_KEY=sb_publishable_your_key_here
   ```

6. Save and close Notepad. `.env.local` is ignored by Git. Never change these values to a server-only key.

The development server reads environment variables when it starts. If it is already running, stop it with **Ctrl+C** in the terminal and start it again:

```powershell
npm install
npm run dev
```

Open the local address printed in the terminal. The preview-mode notice should disappear once both settings are correct. That only confirms the app found its settings; it does not yet prove that sign-in, database permissions, or every screen is connected.

## 4. Apply the database migrations

The repository migrations create the application tables, access policies, private map-point view, and administrator user-management schema. Run these commands from the repository root in the VS Code terminal.

1. Check that the CLI is available:

   ```powershell
   npx supabase --version
   ```

   If prompted to install the CLI, approve it. The Supabase CLI requires Node.js 20 or newer when run through npm/npx. See the [official CLI installation guide](https://supabase.com/docs/guides/local-development/cli/getting-started) if it does not start.

2. Sign in to the CLI:

   ```powershell
   npx supabase login
   ```

   Follow the browser prompt to authorize the CLI. This signs the CLI in; it does not put a database password or server key into the website.

3. Link this checkout to your project, replacing the example reference:

   ```powershell
   npx supabase link --project-ref your-project-ref
   ```

   If prompted, enter the **Database Password** you saved when creating the project. Check the displayed project reference before continuing.

4. Push the repository migrations to the linked project:

   ```powershell
   npx supabase db push --remote
   ```

   This includes the grant allowing authenticated users to read profiles permitted by the existing row-level security policies. Do not grant profile access to `anon` or disable row-level security.

   `--remote` tells the CLI to use the linked hosted Supabase project instead of a local database. Review the target project and pending migration names, then confirm only if they target the intended project. The expected files are `001_initial_schema.sql` through `005_profiles_authenticated_select.sql`. Do **not** run `supabase db reset` against a hosted project; a reset can delete data.

5. In the Supabase Dashboard, open **Table Editor** and confirm that tables such as `profiles`, `user_roles`, `user_zone_assignments`, `activity_logs`, `households`, `ncd_records`, `ncd_patient_registry`, `geographic_areas`, and `household_map_points` exist.

The new `ncd_patient_registry` table matches the workbook's person-level fields. No patient rows from the workbook are included in this migration:

| Workbook column | Registry field | Meaning |
| --- | --- | --- |
| PUROK | `purok` | Purok name or number |
| NAME | `patient_name` | Patient's name |
| BIRTHDATE | `birth_date` | Date of birth |
| HPN | `has_hypertension` | Yes/no hypertension indicator |
| DM | `has_diabetes` | Yes/no diabetes indicator |
| MAINTENANCE | `maintenance` | Free-text maintenance medication |
| Unlabeled column G | `household_no` | Household/house number; stored as text and may repeat for people in the same household |

Each registry row represents one person. HPN and DM are stored independently, so a person may have either or both. The household number is not unique. The matching form is present in the NCD registry screen but is not yet connected to database reads or writes.

These migration files are designed for this project's schema. If you are linking a project that already contains application tables or important data, stop and have a database administrator review the migration plan before pushing.

## 5. Configure sign-in redirects

The project is deployed under a GitHub Pages repository path, not at the domain root.

1. In Supabase, open **Authentication** in the left sidebar.
2. Open **URL Configuration**.
3. Set **Site URL** to:

   ```text
   https://ncdmonitoringsanjuantc-svg.github.io/barangay-san-juan-tabaco-city-ncd-monitoring-website/
   ```

4. Under **Redirect URLs**, add these entries:

   ```text
   http://localhost:5173/barangay-san-juan-tabaco-city-ncd-monitoring-website/**
   https://ncdmonitoringsanjuantc-svg.github.io/barangay-san-juan-tabaco-city-ncd-monitoring-website/**
   http://localhost:5173/barangay-san-juan-tabaco-city-ncd-monitoring-website/reset-password
   https://ncdmonitoringsanjuantc-svg.github.io/barangay-san-juan-tabaco-city-ncd-monitoring-website/reset-password
   ```

5. Click **Save changes**.

The local address is for development. The GitHub Pages address is for the deployed application. If the repository owner or repository name changes, update the production URLs to match the new Pages address. Supabase documents this page and redirect matching in [Redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls).

GitHub Pages serves this single-page app through the built `index.html` fallback for routes such as `/reset-password`. Keep the `Deploy to GitHub Pages` workflow as the only Pages deployment workflow; publishing the source repository directly will produce a blank page.

## 6. Create the first administrator

Do this only after the migrations have succeeded. Public self-registration is not the intended staff onboarding process; invite accounts individually.

### Turn off public sign-up

1. In Supabase, open **Authentication > Sign In / Providers**.
2. Open the **Email** provider settings.
3. Turn off **Allow new users to sign up** and save the change.

Inviting users from the Dashboard still works. This prevents an uninvited person from creating an account through a public sign-up flow.

### Invite the account

1. In the Supabase Dashboard, open **Authentication > Users**.
2. Click **Add user**.
3. Select **Send invitation**.
4. Enter the administrator's email address and click **Invite user**.
5. Ask the administrator to open the invitation and complete account setup.

Email delivery on a new project may be rate-limited. If invitations do not arrive, check the project's Auth logs and configure an approved SMTP provider in the Authentication settings before inviting real users.

### Bootstrap the first administrator

The first administrator must be bootstrapped once in SQL because the administrator-only management screen cannot promote its own first account. First accept the invitation and finish password setup. Then, in Supabase **SQL Editor > New query**, replace the email below with the exact invited email and run:

```sql
insert into public.user_roles (user_id, role, assigned_by)
select id, 'administrator', id
from public.profiles
where lower(email) = lower('ncd.monitoring.sanjuantc@gmail.com')
on conflict (user_id) do update
set role = excluded.role, assigned_by = excluded.assigned_by, assigned_at = now();

update public.profiles
set account_status = 'active', is_active = true
where lower(email) = lower('ncd.monitoring.sanjuantc@gmail.com')
returning id, full_name, email, role, account_status, is_active;
```

Confirm exactly one row is returned with `role = administrator`, `account_status = active`, and `is_active = true`. The first statement assigns the role in the canonical `user_roles` table; the database mirrors that role to `profiles.role`. Never update `profiles.role` directly.

If an invitation opens the dashboard instead of account setup, use this checklist:

1. The orange **Preview mode** banner appears at the top of the website, not in GitHub. If you do not see it, skip the banner check and still verify the repository secrets below. To open them, first go to the repository page on GitHub, click its **Settings** tab (on a narrow window it may be under **More**), then use the left menu **Secrets and variables > Actions**. The direct link is [Repository Actions secrets](https://github.com/ncdmonitoringsanjuantc-svg/barangay-san-juan-tabaco-city-ncd-monitoring-website/settings/secrets/actions). If the repository **Settings** tab or **Actions** secrets page is missing, your GitHub account likely lacks repository administration permission; ask a repository administrator to add or verify the secrets. Confirm these exact repository secrets exist and contain values for this Supabase project:
   - `VITE_SUPABASE_URL` — the project URL, such as `https://your-project-ref.supabase.co`
   - `VITE_SUPABASE_ANON_KEY` — the project's **publishable** key (not a secret or service-role key)
2. Push the latest website code to `main`, or in GitHub open **Actions > Deploy to GitHub Pages > Run workflow**, select `main`, and start the workflow. Wait for both build and deploy to succeed, then hard-refresh the Pages site. The Preview mode banner should be gone. The banner in the screenshot means the deployed build is not connected to Supabase.
3. In Supabase, verify **Authentication > URL Configuration** contains the Pages URL and the `/reset-password` URL from section 5. Save the settings.
4. Open the invitation link again if it is still valid. The updated app routes Supabase invitation/recovery callbacks to the password form even when the link returns to the app's root. If the page reports `otp_expired`, that one-time link expired or was already used; do not keep reopening it. In **Authentication > Users**, check whether the user's email is confirmed. If confirmed, use **Forgot password?** on the app's sign-in page to set a password. If it is not confirmed, ask an active administrator to resend the invitation. Do not delete the user or attempt to set a password in SQL.

Invitations sent by the administrator interface also need the latest `create-staff-account` Edge Function deployed (section 7); that function explicitly redirects to `/reset-password`. Dashboard-created invitations use the Supabase Site URL, so the app callback fix and allowed redirect URL are important. Do not enter a password in SQL or share it with an administrator.

Now sign in as the active administrator. Administrators do not need a geographic assignment to manage users or access the map.

## 7. Deploy administrator user management

From the repository root, deploy the administrator-only Edge Function:

```powershell
npx supabase functions deploy create-staff-account
```

The Edge Function uses Supabase's server-side `SUPABASE_SERVICE_ROLE_KEY`; Supabase provides this to the deployed function. Do not add a service-role or secret key to `.env.local`, GitHub Actions, browser code, or a command line. The function verifies the caller's signed-in session and active administrator role before listing users, sending invitations, editing accounts, or handling access changes.

Open the deployed or locally configured app and sign in as the active administrator. Use **Management > User Management > Add new user** to invite staff, assign one of the approved roles, and select geographic areas from the actual `geographic_areas` records in Supabase. The migration seeds the approved barangay area `san-juan`; no Purok zones are invented. A Barangay Health Worker must have at least one valid area assignment.

New staff accounts remain **Pending** until the invitation is accepted and an administrator activates them. Pending and inactive users cannot access protected modules. When an administrator deactivates an account, the database immediately blocks RLS access and the function revokes Auth sessions. All changes are recorded in **Management > Activity History**.

The Supabase default email provider may be rate-limited. If invitations or password resets do not arrive, inspect **Authentication > Logs** and configure an approved SMTP provider before inviting real users. The resend-invitation action reports Auth errors instead of claiming success when Supabase does not send the email.

See Supabase's [Edge Function deployment guide](https://supabase.com/docs/guides/functions/deploy).

## 8. Import the private QGIS household points (optional)

The public map already includes the barangay boundary and roads. This optional step imports exact household point coordinates to the protected `household_map_points` table; it does not publish them as static website files.

### Find the source file

Use the original QGIS2Web `House_3.js` file. In File Explorer, browse to the `Map 1\OSM\...\layers` folder and copy the full path to `House_3.js`. The source used while preparing this repository was:

```text
C:\Users\LENOVO\OneDrive\Desktop\barangay-san-juan-tabaco-city-ncd-monitoring-website\San Juan, Tabaco City Commission\Map 1\OSM\qgis2web_2026_12_02-11_09_14_890578\layers\House_3.js
```

Your copy may be in a different folder. Use its actual path. Do not copy `House_3.js` into `public`, commit it to Git, or upload it to a public hosting service.

### Run the importer with a temporary server key

1. In **Project Settings > API Keys**, open the **Publishable and secret API keys** tab and find a server-only **secret** key. If your project only has legacy keys, use its `service_role` key instead. Both bypass RLS and have elevated access. The importer expects the environment variable name `SUPABASE_SERVICE_ROLE_KEY`; that is only a local variable name and does not make the key safe to publish.
2. In the VS Code PowerShell terminal, set the project URL and enter the key through a hidden prompt:

   ```powershell
   $env:SUPABASE_URL = Read-Host "Paste the Supabase project URL"
   $secureKey = Read-Host "Paste the server-only key" -AsSecureString
   $env:SUPABASE_SERVICE_ROLE_KEY = [System.Net.NetworkCredential]::new("", $secureKey).Password
   ```

3. Run the importer, replacing the example path with the actual `House_3.js` path:

   ```powershell
   try {
     npm run import:qgis-households -- "C:\path\to\layers\House_3.js"
   }
   finally {
     Remove-Item Env:\SUPABASE_SERVICE_ROLE_KEY -ErrorAction SilentlyContinue
     Remove-Item Env:\SUPABASE_URL -ErrorAction SilentlyContinue
     Remove-Variable secureKey -ErrorAction SilentlyContinue
   }
   ```

   `finally` removes the temporary environment variables even if the import fails. Do not put the key in a command argument, `.env.local`, a `VITE_` variable, source code, or a GitHub Actions secret.

4. A successful import reports the number of protected points written. The supplied source contained 373 points; if your source is the same export, expect that count. The importer validates the source format, CRS, and duplicate references, and upserts in batches.
5. In the Supabase Dashboard, use **Table Editor > household_map_points** to verify that rows were imported. Keep this table private.
6. Sign in to the website as an active administrator and open the map. The map reads authorized points through `map_household_points`. Staff need the `san-juan` area assignment described above. Viewers do not receive exact point access.

Map points link to registered households only when `households.reference_no` matches the importer's generated reference, such as `H-01`. The map displays linked disease categories only after authorized household and NCD records exist. The imported layer contains locations—not patient names or health records.

For more on the public and private map layers, see [GIS Integration](./GIS_INTEGRATION.md).

## 9. Deploy the site to GitHub Pages

The repository workflow builds on pushes to the `main` branch and deploys to GitHub Pages.

### Add the two browser-safe Actions secrets

1. Open this repository on GitHub.
2. Click **Settings**. If the tab is hidden, open the repository's **More** menu and choose **Settings**.
3. In the left sidebar, open **Secrets and variables > Actions**.
4. Click **New repository secret**.
5. Add `VITE_SUPABASE_URL` with the Project URL value.
6. Click **Add secret**, then repeat to add `VITE_SUPABASE_ANON_KEY` with the **publishable** key value.

Although GitHub stores these values as Actions secrets, `VITE_` values are inserted into the public website during its build. Only use the publishable key here. Never add a secret key, `service_role` key, database password, or personal credentials to these repository secrets.

### Enable Pages

1. In repository **Settings**, open **Pages** in the left sidebar.
2. Under **Build and deployment**, set **Source** to **GitHub Actions**.
3. Save if GitHub presents a **Save** button.
4. Open the repository's **Actions** tab.
5. Select **Deploy to GitHub Pages**. If needed, click **Run workflow** and select the `main` branch.
6. Wait for both the build and deploy jobs to complete successfully. Open the published URL:

   `https://ncdmonitoringsanjuantc-svg.github.io/barangay-san-juan-tabaco-city-ncd-monitoring-website/`

If the repository's default branch is not `main`, update the branch in `.github/workflows/deploy.yml` before expecting automatic deployment. See GitHub's [Pages publishing source guide](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site).

## 10. Verify the setup

- In **Supabase > Table Editor**, confirm the migration-created tables exist.
- In **Authentication > Users**, confirm the invited administrator exists.
- In **SQL Editor**, confirm the administrator's profile has `role = administrator`, `account_status = active`, and `is_active = true`.
- Sign in as administrator and confirm **User Management** shows live account counts and a real user list (not preview users).
- Invite a test account, accept its invitation, set its password, activate it, and confirm the role and geographic assignments are visible in Supabase.
- Deactivate the test account and verify it cannot read protected records; reactivate it only when appropriate.
- Sign in locally. A configured URL and key should remove preview mode; a successful sign-in verifies Auth, not every data screen.
- If you imported QGIS points, confirm they are in `household_map_points`, then open the map while signed in as an authorized user.
- In GitHub **Actions**, confirm the latest deployment succeeded and the Pages site loads.
- On the public map, confirm the boundary, roads, and attributed OpenStreetMap basemap appear. Do not expect exact household points to appear for a signed-out user or a viewer.

## What is and is not connected yet

The Supabase client, authentication foundation, database migrations, protected map-point query, QGIS import path, and administrator account-management module are present. The public map boundary and roads are static public GeoJSON; private household points are designed to come from Supabase.

Setting up a project does **not** by itself connect every page. The new NCD patient registry schema and matching form are present, but the form is not yet connected to database reads or writes. Dashboard statistics, household CRUD, analytics, and content-management modules still include preview or static behavior and need their own Supabase service integration. Do not use preview values as real health statistics, and do not assume that a successful deployment means those modules are live.

The workbook's household number has not been reconciled with the QGIS map point references. The new registry therefore does not currently feed NCD categories to the map. Do not assume a household number identifies a particular map point until that mapping is reviewed.

## Common problems

| What you see | What to check |
| --- | --- |
| Preview mode remains visible | Check spelling and values in `.env.local`, then restart `npm run dev`. The URL must begin with `https://` and the browser key must be publishable. |
| CLI says it cannot find or link the project | Confirm the project reference, run `npx supabase login`, and make sure you are in the repository root. Re-enter the database password only when the CLI prompts. |
| Migration is missing or fails | Confirm the linked project is the intended new project and inspect the CLI's pending migration list. Do not reset a hosted database. Ask an administrator to review if the target already contains data. |
| Login says permission denied for table `profiles` | Apply migration `005_profiles_authenticated_select.sql` with `npx supabase db push --remote`. It grants `SELECT` to authenticated users while keeping row-level security enabled. |
| Invitation or password reset link fails | Check **Authentication > URL Configuration** for the exact local or Pages path, then resend the invitation/reset email. Check Auth logs and email/SMTP settings if no email arrives. |
| Map has no private points | Check the import command result and `household_map_points` table. Sign in with an active staff/admin profile; assign staff to area code `san-juan`. Viewers cannot see private points. |
| No disease category appears on a point | The QGIS reference must match `households.reference_no`, and the household must have authorized, active/monitoring NCD records. |
| GitHub Actions fails | Confirm the two secret names match exactly, the publishable key is used, Pages source is **GitHub Actions**, and the workflow branch matches the repository's default branch. |

## Security checklist

- Use only the publishable key in `VITE_SUPABASE_ANON_KEY` and GitHub Actions.
- Keep server-only keys and database passwords out of browser code, Git, screenshots, chat, and GitHub Pages settings.
- Never publish `House_3.js` or exact household coordinates in `public/`.
- Do not commit the workbook or import its patient rows until authorized and the private import path is explicitly implemented and reviewed.
- Invite only authorized staff; assign the least-privileged role and geographic area needed.
- Do not load real health information until the organization has approved the use and privacy controls.
- Review RLS and access behavior before opening the application to users.

## Official references

- [Supabase CLI installation and use](https://supabase.com/docs/guides/local-development/cli/getting-started)
- [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys)
- [Supabase Auth users and invitations](https://supabase.com/docs/guides/auth/users)
- [Supabase Auth redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)
- [Supabase Edge Function deployment](https://supabase.com/docs/guides/functions/deploy)
- [GitHub Pages publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)
