# Barangay San Juan NCD Monitoring and Health Mapping

Vue 3, Pinia, Leaflet, Chart.js, and Supabase foundation for the NCD monitoring system.

## Run locally

```powershell
npm install
Copy-Item .env.example .env.local
npm run dev
```

When Supabase variables are absent, the application opens in a clearly labeled preview mode. Preview data is synthetic and is never presented as real community statistics.

## Supabase setup

Follow the [detailed Supabase setup guide](./docs/SETUP_GUIDE.md) for dashboard clicks, local environment setup, migrations, authentication, first-admin creation, private GIS import, GitHub Pages deployment, and troubleshooting.

Use only a Supabase publishable key in `VITE_SUPABASE_ANON_KEY`. Never expose a secret or `service_role` key in frontend code or GitHub Pages secrets.

## Database

The migrations create profiles, roles, geographic assignments, households, NCD records, the workbook-matched patient registry (Purok, Name, Birthdate, HPN, DM, Maintenance, and Household number), announcements, educational content, inquiries, settings, and activity logs. RLS protects authenticated application tables. Patient rows from the workbook are not imported.

## GIS

The supplied QGIS2Web OSM boundary and road layers are integrated into Leaflet from `public/gis/`. Household points stay private and require the protected Supabase import described in [GIS_INTEGRATION.md](./docs/GIS_INTEGRATION.md). Never publish the `House_3` layer.

## GitHub Pages

GitHub Actions builds the Vite application and deploys `dist` to Pages. The repository Pages source must be set to **GitHub Actions**.
