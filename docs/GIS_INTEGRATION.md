# GIS Integration

The website's Leaflet map uses the supplied `Map 1/OSM` QGIS2Web export:

- The barangay boundary and 15 road features were verified as WGS84/CRS84 and processed into public GeoJSON under `public/gis/`.
- Leaflet styles the vectors, fits the initial view to the barangay boundary, and displays an attributed OpenStreetMap tile layer as the live basemap.
- The old QGIS exports also contain a static OSM raster. It is not used as the live map canvas.

## Public and private layers

The boundary and roads are intended for public display. The source `House_3` layer contains 373 exact household point coordinates and is not copied into public frontend files. Those points are intended to be imported into the protected Supabase table `household_map_points` and read through the `map_household_points` view.

The view joins points to registered households by `reference_no` and includes active or monitoring NCD categories for authorized users. Administrators can access the points globally; active staff need access to the `san-juan` geographic area. Viewers and signed-out users must not receive exact household points or NCD details. Enable Realtime separately only if live point updates are required.

The workbook-matched `ncd_patient_registry` is a separate, person-level table. Its household number has not been reconciled with QGIS point references, and its HPN/DM fields are not currently used by `map_household_points`. Do not assume the workbook records will appear on the map until the identifiers are reviewed and the map query is deliberately updated.

## Import the private household points

Complete the [Supabase setup guide](./SETUP_GUIDE.md) first, including applying migrations `001_initial_schema.sql` and `002_private_household_map_points.sql`. Then, from the repository root in a trusted local PowerShell session:

1. Locate the original QGIS2Web `House_3.js` file. Do not copy it into `public/` or commit it.
2. Set `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` in the local PowerShell process. Use a legacy `service_role` or Supabase secret key only for this trusted import operation.
3. Run:

   ```powershell
   npm run import:qgis-households -- "C:\path\to\qgis2web-export\layers\House_3.js"
   ```

4. Remove the temporary environment variables when the import completes. The click-by-click commands using a hidden key prompt, along with verification and troubleshooting, are in the [Supabase setup guide](./SETUP_GUIDE.md#8-import-the-private-qgis-household-points-optional).

The importer reads the source locally and upserts only reference IDs and coordinates to `household_map_points`. It reconstructs labels from numeric source IDs because 11 source labels were duplicated, validates the CRS and point shapes, rejects duplicate references, and does not print coordinates. It does not import names or health records.

The importer uses references such as `H-01`. To show a disease category at a point, create a household with the matching `reference_no` and authorized NCD records. The public QGIS assets remain limited to the validated boundary and road vectors.
