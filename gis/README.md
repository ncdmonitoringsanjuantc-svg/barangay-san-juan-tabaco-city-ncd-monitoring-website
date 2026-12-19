# GIS Source and Processing

The supplied QGIS2Web `Map 1/OSM` export is the map source. Its boundary and road layers are WGS84 (`urn:ogc:def:crs:OGC:1.3:CRS84`) and have been processed into:

- `public/gis/boundaries/san-juan-boundary.geojson`
- `public/gis/roads/san-juan-roads.geojson`

The original QGIS exports remain unchanged in the supplied Desktop folder. Their 373 exact household points are intentionally excluded from GitHub Pages assets. Import those points into the RLS-protected Supabase table with the local script documented in `docs/GIS_INTEGRATION.md`.
