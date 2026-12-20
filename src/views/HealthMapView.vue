<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import './map.css'
import {
  ArrowRight, CalendarDays, HeartPulse, House, Layers, LocateFixed, MapPin, Maximize,
  Pencil, Pill, Plus, RotateCcw, Ruler, Search, Trash2, X,
} from 'lucide-vue-next'
import { useRouter } from 'vue-router'
import { formatBirthdate } from '../utils/dateFormatting'
import { isSupabaseConfigured } from '../services/supabase'
import { fetchAuthorizedHouseholdMapPoints, type HouseholdMapPoint } from '../services/mapService'
import NcdRecordEditor from '../components/NcdRecordEditor.vue'
import {
  fetchNcdRecords,
  fetchNcdRecordsForMapPoint,
  saveNcdRecord,
  type NcdRecord,
  type NcdRecordInput,
} from '../services/healthRecords'
import { subscribeToHealthChanges } from '../services/healthRealtime'
import { useAuthStore } from '../stores/auth'

type DiseaseFilter = { value: string; label: string }

const diseaseFilters: DiseaseFilter[] = [
  { value: 'hypertension', label: 'Hypertension' },
  { value: 'diabetes', label: 'Diabetes' },
  { value: 'cardiovascular', label: 'Cardiovascular' },
  { value: 'other', label: 'Other NCD' },
]
const mapElement = ref<HTMLElement | null>(null)
const mapCanvasElement = ref<HTMLElement | null>(null)
const auth = useAuthStore()
const router = useRouter()
const canManageNcd = computed(() => auth.profile.role === 'barangay_nurse' && !auth.demoMode)
const search = ref('')
const errorMessage = ref('')
const mapRecordsError = ref('')
const mapStatus = ref('Loading QGIS layers...')
const selectedPurok = ref('all')
const selectedDisease = ref('all')
const visibleLayers = ref({ boundary: true, roads: true, households: true })
const points = ref<HouseholdMapPoint[]>([])
const mapRecords = ref<NcdRecord[]>([])
const mapRecordsLoading = ref(true)
const filteredPointCount = ref(0)
const measuring = ref(false)
const measuredDistance = ref('')
const gisLoaded = ref(false)
const selectedPoint = ref<HouseholdMapPoint | null>(null)
const householdRecords = ref<NcdRecord[]>([])
const householdLoading = ref(false)
const householdError = ref('')
const editorOpen = ref(false)
const editingRecord = ref<NcdRecord | null>(null)
const recordSaving = ref(false)
const recordError = ref('')
const recordNotice = ref('')

let map: L.Map | null = null
let boundaryUnderlay: L.GeoJSON | null = null
let boundaryOutline: L.GeoJSON | null = null
let roadUnderlay: L.GeoJSON | null = null
let roadCenterline: L.GeoJSON | null = null
let householdMarkers: L.LayerGroup | null = null
let selectedMarker: L.Marker | null = null
let measurementLine: L.Polyline | null = null
let measurePoints: L.LatLng[] = []
let boundaryBounds: L.LatLngBounds | null = null
const measurementPointsLayer = L.featureGroup()
let realtimeTimer = 0
let unsubscribe: (() => void) | null = null

const mappedCount = computed(() => points.value.length)
const purokFilters = ['Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6']
const purokColors: Record<string, string> = {
  'Purok 1': '#762c3b',
  'Purok 2': '#c46739',
  'Purok 3': '#4c7c59',
  'Purok 4': '#6f5a87',
  'Purok 5': '#a83c47',
  'Purok 6': '#c99a2e',
}

const recordIndexes = computed(() => {
  const bySource = new Map<string, NcdRecord[]>()
  const byReference = new Map<string, NcdRecord[]>()
  const byHousehold = new Map<number, NcdRecord[]>()
  const add = <K,>(index: Map<K, NcdRecord[]>, key: K | null, record: NcdRecord) => {
    if (key === null) return
    const records = index.get(key) ?? []
    records.push(record)
    index.set(key, records)
  }
  for (const record of mapRecords.value) {
    add(bySource, record.household_point_source_id, record)
    if (record.household_reference !== 'Unavailable') add(byReference, record.household_reference, record)
    add(byHousehold, record.household_id, record)
  }
  return { bySource, byReference, byHousehold }
})

const pointIndexes = computed(() => {
  const bySource = new Map(points.value.map(point => [point.source_id, point]))
  const byReference = new Map(points.value.map(point => [point.reference_no, point]))
  const byHousehold = new Map<number, HouseholdMapPoint>()
  for (const point of points.value) {
    if (point.household_id !== null) byHousehold.set(point.household_id, point)
  }
  return { bySource, byReference, byHousehold }
})

function linkedRecordsForPoint(point: HouseholdMapPoint) {
  const { bySource, byReference, byHousehold } = recordIndexes.value
  const matching = new Map<number, NcdRecord>()
  for (const record of [
    ...(bySource.get(point.source_id) ?? []),
    ...(byReference.get(point.reference_no) ?? []),
    ...(point.household_id ? byHousehold.get(point.household_id) ?? [] : []),
  ]) matching.set(record.id, record)
  return [...matching.values()]
}

function pointForRecord(record: NcdRecord) {
  const { bySource, byReference, byHousehold } = pointIndexes.value
  return (record.household_point_source_id ? bySource.get(record.household_point_source_id) : undefined)
    ?? byReference.get(record.household_reference)
    ?? (record.household_id ? byHousehold.get(record.household_id) : undefined)
}

const geographicSummary = computed(() => {
  const counts = new Map(purokFilters.map(purok => [purok, 0]))
  for (const record of mapRecords.value) {
    if (record.status === 'archived' || !pointForRecord(record)) continue
    if (record.purok && counts.has(record.purok)) counts.set(record.purok, (counts.get(record.purok) ?? 0) + 1)
  }
  const total = [...counts.values()].reduce((sum, count) => sum + count, 0)
  return {
    total,
    entries: purokFilters.map(label => ({
      label,
      count: counts.get(label) ?? 0,
      percentage: total ? Math.round((counts.get(label) ?? 0) / total * 100) : 0,
      color: purokColors[label],
    })),
  }
})

watch([search, selectedPurok, selectedDisease], updateMarkerVisibility)
watch(mapRecords, updateMarkerVisibility)

function clearMapFilters() {
  search.value = ''
  selectedPurok.value = 'all'
  selectedDisease.value = 'all'
}

function matchesDisease(record: NcdRecord, selected: string) {
  const category = record.disease_category.toLowerCase()
  if (selected === 'hypertension') return category.includes('hypertension')
  if (selected === 'diabetes') return category.includes('diabetes')
  if (selected === 'cardiovascular') return /cardiac|cardiovascular|heart/.test(category)
  return !/hypertension|diabetes|cardiac|cardiovascular|heart/.test(category)
}

function diseaseColor(point: HouseholdMapPoint) {
  const categories = point.disease_categories.map(value => value.toLowerCase())
  if (categories.some(value => value.includes('hypertension'))) return '#a82b3a'
  if (categories.some(value => value.includes('diabetes'))) return '#c76028'
  if (categories.some(value => value.includes('cardiovascular') || value.includes('cardiac') || value.includes('heart'))) return '#d6a839'
  if (categories.length) return '#737373'
  return '#252525'
}

function updateMarkerVisibility() {
  if (!householdMarkers) return
  householdMarkers.clearLayers()
  selectedMarker = null
  const query = search.value.trim().toLowerCase()
  const visible = points.value.filter(point => {
    if (!visibleLayers.value.households) return false
    if (query && !point.reference_no.toLowerCase().includes(query)) return false
    const filtersActive = selectedPurok.value !== 'all' || selectedDisease.value !== 'all'
    if (!filtersActive) return true
    return linkedRecordsForPoint(point).some(record =>
      (selectedPurok.value === 'all' || record.purok === selectedPurok.value)
      && (selectedDisease.value === 'all' || matchesDisease(record, selectedDisease.value)))
  })

  for (const point of visible) {
    if (!Number.isFinite(point.latitude) || !Number.isFinite(point.longitude)) continue
    const marker = L.marker([point.latitude, point.longitude], {
      icon: L.divIcon({
        className: `map-house-marker${selectedPoint.value?.source_id === point.source_id ? ' map-house-marker-selected' : ''}`,
        html: `<span style="--marker-color:${diseaseColor(point)}" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 21v-6h6v6z"/></svg></span>`,
        iconSize: [18, 18],
        iconAnchor: [9, 9],
      }),
      title: point.reference_no,
    })
    marker.bindTooltip(point.reference_no, { direction: 'top', offset: [0, -8] })
    if (selectedPoint.value?.source_id === point.source_id) {
      selectedMarker = marker
      marker.setZIndexOffset(1000)
    }
    marker.on('mouseover', () => {
      marker.setZIndexOffset(selectedPoint.value?.source_id === point.source_id ? 1000 : 500)
    })
    marker.on('mouseout', () => {
      marker.setZIndexOffset(selectedPoint.value?.source_id === point.source_id ? 1000 : 0)
    })
    marker.on('click', () => {
      selectedMarker?.setZIndexOffset(0)
      selectedMarker?.getElement()?.classList.remove('map-house-marker-selected')
      selectedMarker = marker
      marker.setZIndexOffset(1000)
      marker.getElement()?.classList.add('map-house-marker-selected')
      void loadHouseholdRecords(point)
    })
    householdMarkers.addLayer(marker)
  }
  filteredPointCount.value = visible.length
}

async function loadHouseholdRecords(point: HouseholdMapPoint) {
  selectedPoint.value = point
  householdRecords.value = []
  householdLoading.value = true
  householdError.value = ''
  try {
    const records = (await fetchNcdRecordsForMapPoint(point)).filter(record => record.status !== 'archived')
    if (selectedPoint.value?.source_id === point.source_id) householdRecords.value = records
  } catch (error) {
    if (selectedPoint.value?.source_id === point.source_id) {
      householdError.value = error instanceof Error ? error.message : 'Could not load linked NCD records.'
    }
  } finally {
    if (selectedPoint.value?.source_id === point.source_id) householdLoading.value = false
  }
}

function clearSelectedHousehold() {
  selectedMarker?.setZIndexOffset(0)
  selectedMarker?.getElement()?.classList.remove('map-house-marker-selected')
  selectedMarker = null
  selectedPoint.value = null
  householdRecords.value = []
  householdError.value = ''
}

function updateLayerVisibility() {
  if (!map || !boundaryUnderlay || !boundaryOutline || !roadUnderlay || !roadCenterline || !householdMarkers) return
  const toggle = (layer: L.Layer, visible: boolean) => {
    if (visible && !map!.hasLayer(layer)) map!.addLayer(layer)
    if (!visible && map!.hasLayer(layer)) map!.removeLayer(layer)
  }
  toggle(boundaryUnderlay, visibleLayers.value.boundary)
  toggle(boundaryOutline, visibleLayers.value.boundary)
  toggle(roadUnderlay, visibleLayers.value.roads)
  toggle(roadCenterline, visibleLayers.value.roads)
  updateMarkerVisibility()
}

async function loadGeoJson(path: string): Promise<GeoJSON.FeatureCollection> {
  const response = await fetch(`${import.meta.env.BASE_URL}${path}`)
  if (!response.ok) throw new Error(`Could not load GIS layer ${path} (${response.status}).`)
  return response.json() as Promise<GeoJSON.FeatureCollection>
}

async function loadPrivatePoints() {
  if (!isSupabaseConfigured) {
    mapStatus.value = 'QGIS reference layers ready · Connect Supabase for private household markers'
    return
  }
  errorMessage.value = ''
  try {
    points.value = await fetchAuthorizedHouseholdMapPoints()
    updateMarkerVisibility()
    mapStatus.value = points.value.length
      ? `${points.value.length} authorized household points loaded`
      : 'No household map points are available'
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load authorized household points.'
    mapStatus.value = 'Household layer unavailable'
  }
}

async function loadMapRecords() {
  if (!isSupabaseConfigured) {
    mapRecords.value = []
    mapRecordsLoading.value = false
    return
  }
  mapRecordsLoading.value = true
  mapRecordsError.value = ''
  try {
    mapRecords.value = (await fetchNcdRecords()).filter(record => record.status !== 'archived')
  } catch (error) {
    mapRecordsError.value = error instanceof Error ? error.message : 'Could not load NCD records for map filters.'
  } finally {
    mapRecordsLoading.value = false
  }
}

async function refreshLiveMapData() {
  const selectedSourceId = selectedPoint.value?.source_id
  await Promise.all([loadPrivatePoints(), loadMapRecords()])
  if (!selectedSourceId) return
  const selectedHousehold = points.value.find(point => point.source_id === selectedSourceId)
  if (selectedHousehold) await loadHouseholdRecords(selectedHousehold)
}

function openNcdEditor(record: NcdRecord | null = null) {
  editingRecord.value = record
  recordError.value = ''
  recordNotice.value = ''
  editorOpen.value = true
}

function cancelNcdEditor() {
  editorOpen.value = false
}

async function saveMapNcdRecord(input: NcdRecordInput) {
  if (!selectedPoint.value) return
  const previousPoint = selectedPoint.value
  recordSaving.value = true
  recordError.value = ''
  recordNotice.value = ''
  try {
    const savedPoint = await saveNcdRecord(input, editingRecord.value?.id)
    editorOpen.value = false
    const action = editingRecord.value ? 'NCD record updated.' : 'NCD record added.'
    recordNotice.value = savedPoint.source_id
      ? action
      : `${action} This household number is not on the map, so the record will not appear there.`
    await Promise.all([loadPrivatePoints(), loadMapRecords()])
    const savedHousehold = points.value.find(point => point.source_id === savedPoint.source_id)
      ?? points.value.find(point => point.reference_no === savedPoint.reference_no)
      ?? points.value.find(point => point.source_id === previousPoint.source_id)
    if (savedHousehold) await loadHouseholdRecords(savedHousehold)
  } catch (error) {
    recordError.value = error instanceof Error ? error.message : 'Could not save this NCD record.'
  } finally {
    recordSaving.value = false
  }
}

function resetExtent() {
  if (map && boundaryBounds) map.fitBounds(boundaryBounds, { padding: [24, 24] })
}

async function toggleFullscreen() {
  if (!mapCanvasElement.value) return
  try {
    if (document.fullscreenElement === mapCanvasElement.value) await document.exitFullscreen()
    else await mapCanvasElement.value.requestFullscreen()
    window.setTimeout(() => map?.invalidateSize(), 100)
  } catch {
    errorMessage.value = 'Fullscreen is unavailable in this browser.'
  }
}

function toggleMeasure() {
  measuring.value = !measuring.value
  measuredDistance.value = ''
  measurePoints = []
  measurementPointsLayer.clearLayers()
  measurementLine?.remove()
  measurementLine = null
  if (mapElement.value) mapElement.value.style.cursor = measuring.value ? 'crosshair' : ''
}

function addMeasurementPoint(latlng: L.LatLng) {
  if (!measuring.value || !map) return
  measurePoints.push(latlng)
  L.circleMarker(latlng, { radius: 4, color: '#a82b3a', fillColor: '#fff', fillOpacity: 1, weight: 2 })
    .addTo(measurementPointsLayer)
  if (measurementLine) measurementLine.setLatLngs(measurePoints)
  else measurementLine = L.polyline(measurePoints, { color: '#a82b3a', weight: 3, dashArray: '6 5' }).addTo(map)
  if (measurePoints.length > 1) {
    let meters = 0
    for (let index = 1; index < measurePoints.length; index += 1) {
      meters += measurePoints[index - 1].distanceTo(measurePoints[index])
    }
    measuredDistance.value = meters >= 1000 ? `${(meters / 1000).toFixed(2)} km` : `${Math.round(meters)} m`
  }
}

function handleMapMeasurementClick(event: MouseEvent) {
  if (event.target instanceof Element && event.target.closest('.leaflet-control')) return
  if (!map) return
  addMeasurementPoint(map.mouseEventToLatLng(event))
}

onMounted(async () => {
  if (!mapElement.value) return
  map = L.map(mapElement.value, { zoomControl: false, preferCanvas: true }).setView([0, 0], 2)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    maxZoom: 20,
    attribution: '&copy; OpenStreetMap contributors',
  }).addTo(map)
  L.control.zoom({ position: 'topleft' }).addTo(map)
  householdMarkers = L.layerGroup()
  map.addLayer(householdMarkers)
  map.addLayer(measurementPointsLayer)
  mapElement.value.addEventListener('click', handleMapMeasurementClick, true)
  unsubscribe = subscribeToHealthChanges(() => {
    window.clearTimeout(realtimeTimer)
    realtimeTimer = window.setTimeout(() => { void refreshLiveMapData() }, 250)
  })

  try {
    const [boundaryData, roadData] = await Promise.all([
      loadGeoJson('gis/boundaries/san-juan-boundary.geojson'),
      loadGeoJson('gis/roads/san-juan-roads.geojson'),
    ])
    boundaryUnderlay = L.geoJSON(boundaryData, {
      style: { color: '#242424', weight: 6, lineCap: 'butt', lineJoin: 'miter', fillColor: '#e77148', fillOpacity: 0.035 },
      interactive: false,
    })
    boundaryOutline = L.geoJSON(boundaryData, {
      style: { color: '#fff', weight: 3, lineCap: 'butt', lineJoin: 'miter', fillColor: '#fff', fillOpacity: 0.01 },
      interactive: true,
    }).bindPopup('<strong>Barangay San Juan</strong><br>QGIS barangay boundary')
    roadUnderlay = L.geoJSON(roadData, {
      style: { color: '#252525', weight: 5, lineCap: 'square', lineJoin: 'bevel' },
      interactive: false,
    })
    roadCenterline = L.geoJSON(roadData, {
      style: { color: '#fff', weight: 3, lineCap: 'square', lineJoin: 'bevel' },
    })
    boundaryUnderlay.addTo(map)
    boundaryOutline.addTo(map)
    roadUnderlay.addTo(map)
    roadCenterline.addTo(map)
    boundaryBounds = boundaryOutline.getBounds()
    if (boundaryBounds.isValid()) map.fitBounds(boundaryBounds, { padding: [24, 24] })
    gisLoaded.value = true
    mapStatus.value = 'QGIS boundary and road layers loaded'
    await Promise.all([loadPrivatePoints(), loadMapRecords()])
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load the supplied QGIS layers.'
    mapStatus.value = 'QGIS layers unavailable'
  }
  window.setTimeout(() => map?.invalidateSize(), 0)
})

onBeforeUnmount(() => {
  window.clearTimeout(realtimeTimer)
  unsubscribe?.()
  if (map) {
    mapElement.value?.removeEventListener('click', handleMapMeasurementClick, true)
    map.remove()
    map = null
  }
})
</script>

<template>
  <div class="map-page">
    <div class="map-header">
      <div class="map-heading-copy"><p class="eyebrow">GEOGRAPHIC MONITORING</p><h2>Community Health Map</h2><p class="map-subtitle">Explore household locations and linked NCD records across Barangay San Juan.</p></div>
      <div class="map-status"><span :class="{ 'status-error': errorMessage || mapRecordsError }"></span>{{ mapStatus }}</div>
    </div>
    <p v-if="recordNotice" class="success-message map-record-notice" role="status">{{ recordNotice }}</p>
    <section class="map-filter-bar" aria-label="Map filters">
      <label class="map-search-box">
        <Search :size="17" aria-hidden="true" />
        <input v-model.trim="search" placeholder="Search by household number..." aria-label="Search by household number" />
        <button v-if="search" type="button" aria-label="Clear household search" title="Clear search" @click="search = ''"><X :size="15" /></button>
      </label>
      <label class="map-filter-select"><span>Purok</span><select v-model="selectedPurok" aria-label="Filter by Purok"><option value="all">All</option><option v-for="purok in purokFilters" :key="purok" :value="purok">{{ purok }}</option></select></label>
      <label class="map-filter-select"><span>Disease</span><select v-model="selectedDisease" aria-label="Filter by disease"><option value="all">All</option><option v-for="disease in diseaseFilters" :key="disease.value" :value="disease.value">{{ disease.label }}</option></select></label>
      <button class="map-reset-button" type="button" :disabled="!search && selectedPurok === 'all' && selectedDisease === 'all'" @click="clearMapFilters"><RotateCcw :size="15" />Reset Filters</button>
      <button class="map-fullscreen-button" type="button" @click="toggleFullscreen"><Maximize :size="15" />Full Screen</button>
    </section>
    <p class="map-results" aria-live="polite"><strong>{{ filteredPointCount.toLocaleString() }}</strong> of {{ mappedCount.toLocaleString() }} authorized household points shown</p>
    <p v-if="search && !filteredPointCount" class="map-search-empty" role="status">No matching household points. Try adjusting or resetting your filters.</p>
    <div v-if="!isSupabaseConfigured" class="gis-notice map-inline-notice" role="note"><b>Private household markers need Supabase</b><p>Configure Supabase and import the QGIS household points to display authorized household locations.</p></div>
    <div v-if="errorMessage || mapRecordsError" class="gis-error map-inline-error" role="alert"><b>Map data issue</b><p>{{ errorMessage || mapRecordsError }}</p></div>
    <div class="map-workspace">
      <div ref="mapCanvasElement" class="map-canvas" :class="{ 'is-measuring': measuring }">
        <div ref="mapElement" class="leaflet-map" aria-label="Interactive Barangay San Juan health map"></div>
        <section class="map-legend map-overlay-panel" aria-label="Household marker legend">
          <header><b>Legend</b><span>HOUSEHOLD MARKERS</span></header>
          <div class="map-legend-list">
            <div><i class="legend-marker default-marker"><House :size="16" /></i><span>No NCD record</span></div>
            <div><i class="legend-marker hypertension-marker"><House :size="16" /></i><span>Hypertension</span></div>
            <div><i class="legend-marker diabetes-marker"><House :size="16" /></i><span>Diabetes</span></div>
            <div><i class="legend-marker cardiovascular-marker"><House :size="16" /></i><span>Cardiovascular</span></div>
            <div><i class="legend-marker other-marker"><House :size="16" /></i><span>Other NCD</span></div>
          </div>
          <small>Multiple conditions use the highest-priority marker color.</small>
        </section>
        <section class="geographic-summary map-overlay-panel" aria-label="Geographic summary of NCD records">
          <header><div><b>Geographic Summary</b><span>NCD records by Purok</span></div><strong>{{ geographicSummary.total.toLocaleString() }}<small>records</small></strong></header>
          <div v-if="geographicSummary.total" class="purok-summary-grid">
            <div v-for="entry in geographicSummary.entries" :key="entry.label" class="purok-summary-item" :title="`${entry.label}: ${entry.count} NCD records (${entry.percentage}%)`">
              <i :style="{ background: entry.color }"></i><span>{{ entry.label }}</span><b>{{ entry.count }}</b><small>{{ entry.percentage }}%</small>
            </div>
          </div>
          <p v-else class="purok-summary-empty">{{ mapRecordsLoading ? 'Loading linked NCD statistics…' : 'No mapped NCD records to summarize.' }}</p>
        </section>
        <section class="map-layer-panel map-overlay-panel" aria-label="Map layers">
          <div class="map-overlay-heading"><Layers :size="15" /><span>Map layers</span></div>
          <label class="map-layer-toggle"><input v-model="visibleLayers.boundary" type="checkbox" @change="updateLayerVisibility" /><span>Barangay boundary</span></label>
          <label class="map-layer-toggle"><input v-model="visibleLayers.roads" type="checkbox" @change="updateLayerVisibility" /><span>Roads</span></label>
          <label class="map-layer-toggle"><input v-model="visibleLayers.households" type="checkbox" @change="updateLayerVisibility" /><span>Household points</span></label>
        </section>
        <div class="map-controls">
          <button :class="{ selected: measuring }" title="Measure distance (click points on map)" aria-label="Measure distance" @click="toggleMeasure"><Ruler :size="17" /></button>
          <button title="Reset to QGIS boundary extent" aria-label="Reset map extent" @click="resetExtent"><LocateFixed :size="17" /></button>
        </div>
        <div v-if="measuring" class="measure-hint"><b>Distance measurement</b><span>Click points on the map to measure a route.</span><strong>{{ measuredDistance || '0 m' }}</strong><button title="Clear measurement" aria-label="Clear measurement" @click="toggleMeasure"><Trash2 :size="15" /> Clear</button></div>
      </div>
      <aside class="household-info-panel" aria-label="Selected household information">
        <header class="household-panel-header">
          <div><span>SELECTED LOCATION</span><h3>Household Information</h3></div>
          <button v-if="selectedPoint" type="button" aria-label="Clear selected household" title="Clear selection" @click="clearSelectedHousehold"><X :size="19" /></button>
        </header>
        <template v-if="selectedPoint">
          <section class="household-summary-card">
            <div class="household-summary-icon"><House :size="25" /></div>
            <div class="household-summary-copy">
              <strong>{{ selectedPoint.reference_no }}</strong>
              <span>{{ householdRecords.find(record => record.purok)?.purok ?? 'Purok not recorded' }}</span>
              <p><MapPin :size="13" />{{ selectedPoint.address || selectedPoint.area_name || 'San Juan, Tabaco City' }}</p>
            </div>
          </section>
          <div class="linked-record-heading">
            <h4>Linked NCD Records <span>{{ householdRecords.length }}</span></h4>
            <button type="button" @click="router.push('/app/ncd-records')">View All <ArrowRight :size="14" /></button>
          </div>
          <p v-if="householdLoading" class="household-panel-state" role="status">Loading linked NCD records…</p>
          <p v-else-if="householdError" class="household-panel-error" role="alert">{{ householdError }}</p>
          <template v-else-if="householdRecords.length">
            <article v-for="record in householdRecords" :key="record.id" class="household-ncd-card">
              <header>
                <div class="household-patient-name"><HeartPulse :size="16" /><strong>{{ [record.first_name, record.last_name].filter(Boolean).join(' ') || record.household_head }}</strong></div>
                <button v-if="canManageNcd" type="button" class="household-edit-button" :aria-label="`Edit ${record.first_name ?? 'NCD'} record`" @click="openNcdEditor(record)"><Pencil :size="14" />Edit</button>
              </header>
              <span class="household-disease-tag" :class="record.disease_category">{{ record.disease_category.replace(/\b\w/g, character => character.toUpperCase()) }}</span>
              <div class="household-record-detail"><CalendarDays :size="14" /><span>Born: {{ record.birth_date ? formatBirthdate(record.birth_date) : 'Not recorded' }}</span></div>
              <div class="household-record-detail"><Pill :size="14" /><span>Maintenance: {{ record.maintenance || 'Not recorded' }}</span></div>
            </article>
          </template>
          <div v-else class="no-linked-record">
            <HeartPulse :size="20" />
            <div><strong>No linked NCD record</strong><span>This household has no NCD record yet.</span></div>
          </div>
          <button v-if="canManageNcd && !householdLoading && !householdError" class="household-add-button" type="button" @click="openNcdEditor()"><Plus :size="17" />Add NCD Record</button>
          <div v-if="householdRecords.length" class="household-linked-callout">
            <HeartPulse :size="19" /><span>This household has <b>{{ householdRecords.length }} linked NCD {{ householdRecords.length === 1 ? 'record' : 'records' }}</b>.</span>
          </div>
        </template>
        <div v-else class="household-selection-empty">
          <div><MapPin :size="24" /></div>
          <strong>Select a household on the map</strong>
          <p>Click a household marker to see its information and linked NCD records.</p>
        </div>
      </aside>
    </div>

    <NcdRecordEditor
      v-if="editorOpen"
      :record="editingRecord"
      :initial-household-reference="selectedPoint?.reference_no"
      :saving="recordSaving"
      :error="recordError"
      @save="saveMapNcdRecord"
      @cancel="cancelNcdEditor"
    />
  </div>
</template>

<style scoped>
.map-record-notice{margin:0 0 12px}
</style>
