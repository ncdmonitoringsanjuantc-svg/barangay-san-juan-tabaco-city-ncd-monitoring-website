import { readFile } from 'node:fs/promises'
import { createClient } from '@supabase/supabase-js'

const sourcePath = process.argv[2]
const supabaseUrl = process.env.SUPABASE_URL
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY

if (!sourcePath || !supabaseUrl || !serviceRoleKey) {
  console.error('Usage: set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY, then run node scripts/import-qgis-households.mjs <House_3.js>')
  process.exit(1)
}

const source = await readFile(sourcePath, 'utf8')
const assignment = source.indexOf('=')
if (!source.startsWith('var json_House_3 ') || assignment < 0) {
  throw new Error('The input file is not the expected QGIS2Web House_3 layer.')
}

const geojson = JSON.parse(source.slice(assignment + 1).trim().replace(/;\s*$/, ''))
if (geojson.type !== 'FeatureCollection' || geojson.crs?.properties?.name !== 'urn:ogc:def:crs:OGC:1.3:CRS84') {
  throw new Error('Expected the QGIS House_3 feature collection in WGS84/CRS84 coordinates.')
}

const supabase = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
})
const { data: area, error: areaError } = await supabase
  .from('geographic_areas')
  .select('id')
  .eq('code', 'san-juan')
  .single()
if (areaError) throw areaError

const rows = geojson.features.map((feature, index) => {
  const [longitude, latitude] = feature.geometry?.coordinates ?? []
  const sourceId = String(feature.properties?.id ?? '')
  if (feature.geometry?.type !== 'Point' || !sourceId || !Number.isFinite(longitude) || !Number.isFinite(latitude)) {
    throw new Error(`Invalid point geometry at feature ${index + 1}.`)
  }
  const sourceNumber = /^\d+$/.test(sourceId) ? sourceId : null
  const referenceNo = sourceNumber
    ? `H-${sourceNumber.padStart(2, '0')}`
    : String(feature.properties?.house_no ?? sourceId)
  return {
    source_id: sourceId,
    reference_no: referenceNo,
    house_no: referenceNo,
    longitude,
    latitude,
    area_id: area.id,
  }
})

if (new Set(rows.map(row => row.reference_no)).size !== rows.length) {
  throw new Error('The QGIS source contains duplicate household references; import cancelled.')
}

for (let offset = 0; offset < rows.length; offset += 100) {
  const { error } = await supabase
    .from('household_map_points')
    .upsert(rows.slice(offset, offset + 100), { onConflict: 'source_id' })
  if (error) throw error
}

console.log(`Imported ${rows.length} protected QGIS household map points to the San Juan area.`)
console.log('No household names, health records, or map coordinates were written to public GIS files.')
