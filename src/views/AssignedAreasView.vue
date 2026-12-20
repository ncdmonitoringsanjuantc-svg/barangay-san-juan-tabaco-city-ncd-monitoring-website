<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { MapPin, RefreshCw } from 'lucide-vue-next'
import { supabase } from '../services/supabase'
import { useAuthStore } from '../stores/auth'

interface AreaSummary {
  id: number
  name: string
  code: string
  householdCount: number
  ncdRecordCount: number
}

const auth = useAuthStore()
const areas = ref<AreaSummary[]>([])
const loading = ref(true)
const error = ref('')

async function loadAreas() {
  error.value = ''
  loading.value = true
  try {
    const client = supabase
    if (!client || !auth.userId) {
      areas.value = []
      return
    }

    const result = await client
      .from('user_zone_assignments')
      .select('area_id, geographic_areas(id, name, code)')
      .eq('user_id', auth.userId)
    if (result.error) throw result.error

    const assignments = (result.data ?? []).flatMap((assignment) => {
      const area = assignment.geographic_areas?.[0]
      return area ? [{ id: area.id, name: area.name, code: area.code }] : []
    })
    const summaries = await Promise.all(assignments.map(async area => {
      const householdResult = await client
        .from('households')
        .select('id', { count: 'exact', head: true })
        .eq('area_id', area.id)
      if (householdResult.error) throw householdResult.error

      const recordsResult = await client
          .from('ncd_records')
          .select('id, households!inner(area_id)', { count: 'exact', head: true })
          .eq('households.area_id', area.id)
      if (recordsResult.error) throw recordsResult.error

      return {
        ...area,
        householdCount: householdResult.count ?? 0,
        ncdRecordCount: recordsResult.count ?? 0,
      }
    }))
    areas.value = summaries
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load your assigned areas.'
  } finally {
    loading.value = false
  }
}

onMounted(loadAreas)
</script>

<template>
  <div class="assigned-areas-page">
    <div class="page-heading">
      <div>
        <p class="eyebrow">FIELDWORK</p>
        <h2>My assigned areas</h2>
        <p class="muted">Area access and counts are loaded from your Supabase assignments.</p>
      </div>
      <button class="secondary-button" :disabled="loading" @click="loadAreas"><RefreshCw :size="16" />Refresh</button>
    </div>

    <p v-if="error" class="error-message" role="alert">{{ error }}</p>
    <div v-else-if="loading" class="user-loading" role="status">Loading assigned areas…</div>
    <div v-else-if="!areas.length" class="user-empty">
      <MapPin :size="28" />
      <strong>No areas assigned</strong>
      <span>Ask an administrator to assign your geographic work areas.</span>
    </div>
    <div v-else class="assigned-area-grid">
      <article v-for="area in areas" :key="area.id" class="settings-card assigned-area-card">
        <div class="assigned-area-heading"><MapPin :size="18" /><div><h3>{{ area.name }}</h3><span>{{ area.code }}</span></div></div>
        <dl>
          <div><dt>Households accessible</dt><dd>{{ area.householdCount }}</dd></div>
          <div><dt>NCD records accessible</dt><dd>{{ area.ncdRecordCount }}</dd></div>
        </dl>
      </article>
    </div>
  </div>
</template>

<style scoped>
.assigned-area-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:14px;margin-top:18px}
.assigned-area-card{margin:0}
.assigned-area-heading{display:flex;align-items:center;gap:10px;color:var(--red)}
.assigned-area-heading h3{margin:0;color:#252525}
.assigned-area-heading span{font-size:10px;color:var(--gray)}
.assigned-area-card dl{margin:16px 0 0}
.assigned-area-card dl div{display:flex;justify-content:space-between;gap:8px;padding:8px 0;border-top:1px solid var(--border);font-size:11px}
.assigned-area-card dt{color:var(--gray)}
.assigned-area-card dd{margin:0;font-weight:600}
@media(max-width:600px){.page-heading{align-items:flex-start}}
</style>
