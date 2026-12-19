<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import 'leaflet.markercluster'
import 'leaflet.markercluster/dist/MarkerCluster.css'
import 'leaflet.markercluster/dist/MarkerCluster.Default.css'
import './map.css'
import { Maximize, LocateFixed, Ruler, Trash2 } from 'lucide-vue-next'
import { isSupabaseConfigured } from '../services/supabase'
import { fetchAuthorizedHouseholdMapPoints, type HouseholdMapPoint } from '../services/mapService'

type DiseaseFilter = { value: string; label: string }

const diseaseFilters: DiseaseFilter[] = [
  { value: 'hypertension', label: 'Hypertension' },
  { value: 'diabetes', label: 'Diabetes' },
  { value: 'cardiovascular', label: 'Cardiovascular' },
  { value: 'other', label: 'Other NCD' },
]
const mapElement = ref<HTMLElement | null>(null)
const search = ref('')
const errorMessage = ref('')
const mapStatus = ref('Loading QGIS layers...')
const selectedDiseases = ref<string[]>([])
const visibleLayers = ref({ boundary: true, roads: true, households: true })
const points = ref<HouseholdMapPoint[]>([])
const filteredPointCount = ref(0)
const measuring = ref(false)
const measuredDistance = ref('')
const gisLoaded = ref(false)

let map: L.Map | null = null
let boundaryUnderlay: L.GeoJSON | null = null
let boundaryOutline: L.GeoJSON | null = null
let roadUnderlay: L.GeoJSON | null = null
let roadCenterline: L.GeoJSON | null = null
let householdMarkers: L.MarkerClusterGroup | null = null
let measurementLine: L.Polyline | null = null
let measurePoints: L.LatLng[] = []
let boundaryBounds: L.LatLngBounds | null = null
const measurementPointsLayer = L.featureGroup()

const mappedCount = computed(() => points.value.length)

watch([search, selectedDiseases], updateMarkerVisibility, { deep: true })

function isDiseaseMatch(point: HouseholdMapPoint, selected: string) {
  const categories = point.disease_categories.map(value => value.toLowerCase())
  if (selected === 'hypertension') return categories.some(value => value.includes('hypertension'))
  if (selected === 'diabetes') return categories.some(value => value.includes('diabetes'))
  if (selected === 'cardiovascular') return categories.some(value => /cardiac|cardiovascular|heart/.test(value))
  return categories.some(value => !/hypertension|diabetes|cardiac|cardiovascular|heart/.test(value))
}

function escapeHtml(value: string) {
  return value.replace(/[&<>"']/g, character => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[character]!)
}

function updateMarkerVisibility() {
  if (!householdMarkers) return
  householdMarkers.clearLayers()
  const query = search.value.trim().toLowerCase()
  const selected = selectedDiseases.value
  const visible = points.value.filter(point => {
    if (!visibleLayers.value.households) return false
    if (query && !point.reference_no.toLowerCase().includes(query)) return false
    return selected.length === 0 || selected.some(category => isDiseaseMatch(point, category))
  })

  for (const point of visible) {
    if (!Number.isFinite(point.latitude) || !Number.isFinite(point.longitude)) continue
    const marker = L.marker([point.latitude, point.longitude], {
      icon: L.divIcon({
        className: 'san-juan-house-marker',
        html: '<span aria-hidden="true"></span>',
        iconSize: [18, 24],
        iconAnchor: [9, 22],
      }),
      title: point.reference_no,
    })
    const categories = point.disease_categories.length
      ? `<span class="map-popup-meta">${point.disease_categories.map(escapeHtml).join(', ')}</span>`
      : '<span class="map-popup-meta">No linked NCD record</span>'
    const risk = point.high_risk ? '<span class="map-popup-risk">High-risk monitoring</span>' : ''
    marker.bindPopup(`<strong>${escapeHtml(point.reference_no)}</strong>${categories}${risk}`)
    householdMarkers.addLayer(marker)
  }
  filteredPointCount.value = visible.length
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
  try {
    points.value = await fetchAuthorizedHouseholdMapPoints()
    updateMarkerVisibility()
    mapStatus.value = points.value.length
      ? `${points.value.length} authorized household points loaded`
      : 'No household map points in your assigned areas'
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load authorized household points.'
    mapStatus.value = 'Household layer unavailable'
  }
}

function resetExtent() {
  if (map && boundaryBounds) map.fitBounds(boundaryBounds, { padding: [24, 24] })
}

async function toggleFullscreen() {
  if (!mapElement.value) return
  try {
    if (document.fullscreenElement === mapElement.value) await document.exitFullscreen()
    else await mapElement.value.requestFullscreen()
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
  L.circleMarker(latlng, { radius: 4, color: '#c40c0c', fillColor: '#fff', fillOpacity: 1, weight: 2 })
    .addTo(measurementPointsLayer)
  if (measurementLine) measurementLine.setLatLngs(measurePoints)
  else measurementLine = L.polyline(measurePoints, { color: '#c40c0c', weight: 3, dashArray: '6 5' }).addTo(map)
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
  L.control.zoom({ position: 'bottomright' }).addTo(map)
  householdMarkers = L.markerClusterGroup({ chunkedLoading: true, maxClusterRadius: 38 })
  map.addLayer(householdMarkers)
  map.addLayer(measurementPointsLayer)
  mapElement.value.addEventListener('click', handleMapMeasurementClick, true)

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
    await loadPrivatePoints()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Could not load the supplied QGIS layers.'
    mapStatus.value = 'QGIS layers unavailable'
  }
  window.setTimeout(() => map?.invalidateSize(), 0)
})

onBeforeUnmount(() => {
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
      <div><p class="eyebrow">GEOGRAPHIC MONITORING</p><h2>Community Health Map</h2></div>
      <div class="map-status"><span :class="{ 'status-error': errorMessage }"></span>{{ mapStatus }}</div>
    </div>
    <div class="map-layout">
      <aside class="map-panel">
        <div class="search-box"><input v-model="search" placeholder="Find household reference" aria-label="Search household reference" /></div>
        <p v-if="search && !filteredPointCount" class="map-search-empty">No matching authorized map point.</p>
        <p class="map-label">NCD FILTER <small>(optional)</small></p>
        <label v-for="disease in diseaseFilters" :key="disease.value" class="check-row">
          <input v-model="selectedDiseases" type="checkbox" :value="disease.value" />
          <span class="dot" :class="disease.value"></span>{{ disease.label }}
        </label>
        <p class="map-filter-hint">{{ selectedDiseases.length ? 'Showing locations with selected NCD records.' : 'Showing all authorized mapped locations.' }}</p>
        <p class="map-label">QGIS LAYERS</p>
        <label class="check-row"><input v-model="visibleLayers.boundary" type="checkbox" @change="updateLayerVisibility" /> Barangay boundary</label>
        <label class="check-row"><input v-model="visibleLayers.roads" type="checkbox" @change="updateLayerVisibility" /> Barangay roads</label>
        <label class="check-row"><input v-model="visibleLayers.households" type="checkbox" @change="updateLayerVisibility" /> Household locations</label>
        <div class="map-counts">
          <div><span>QGIS reference layers</span><b>{{ gisLoaded ? '2' : '—' }}</b></div>
          <div><span>Authorized household points</span><b>{{ filteredPointCount }} / {{ mappedCount }}</b></div>
        </div>
        <div v-if="!isSupabaseConfigured" class="gis-notice"><b>Private markers need Supabase</b><p>Configure Supabase, run the map-points migration, then import the QGIS household layer using the local-only import script.</p></div>
        <div v-if="errorMessage" class="gis-error"><b>Map data issue</b><p>{{ errorMessage }}</p></div>
      </aside>
      <div class="map-canvas">
        <div ref="mapElement" class="leaflet-map" aria-label="Interactive Barangay San Juan health map"></div>
        <div class="map-controls">
          <button :class="{ selected: measuring }" title="Measure distance (click points on map)" aria-label="Measure distance" @click="toggleMeasure"><Ruler :size="17" /></button>
          <button title="Reset to QGIS boundary extent" aria-label="Reset map extent" @click="resetExtent"><LocateFixed :size="17" /></button>
          <button title="Fullscreen" aria-label="Toggle fullscreen" @click="toggleFullscreen"><Maximize :size="17" /></button>
        </div>
        <div v-if="measuring" class="measure-hint"><b>Distance measurement</b><span>Click points on the map to measure a route.</span><strong>{{ measuredDistance || '0 m' }}</strong><button title="Clear measurement" aria-label="Clear measurement" @click="toggleMeasure"><Trash2 :size="15" /> Clear</button></div>
      </div>
    </div>
  </div>
</template>
