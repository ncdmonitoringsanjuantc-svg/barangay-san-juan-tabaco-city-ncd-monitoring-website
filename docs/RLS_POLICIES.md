# RLS Policies

RLS is enabled on all application tables exposed through Supabase.

- Public content is restricted to published rows.
- Staff read permitted household and record rows only inside assigned areas.
- Administrators have authorized management access.
- Staff cannot assign administrator roles through the frontend.
- Privileged Auth Admin operations require `create-staff-account`.
- `SUPABASE_SERVICE_ROLE_KEY` must remain outside the browser and GitHub Pages.
