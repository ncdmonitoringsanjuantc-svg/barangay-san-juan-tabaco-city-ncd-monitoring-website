<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import {
  ArrowDown, ArrowUp, ArrowUpDown, ClipboardList, FileSpreadsheet, Filter,
  Pencil, Plus, RefreshCw, RotateCcw, Search,
} from 'lucide-vue-next'
import NcdRecordEditor from '../components/NcdRecordEditor.vue'
import { useAuthStore } from '../stores/auth'
import { createNcdRecordsWorkbook } from '../services/ncdRecordsWorkbook'
import { formatBirthdate } from '../utils/dateFormatting'
import {
  fetchAllNcdRecords,
  fetchNcdRecords,
  saveNcdRecord,
  updateNcdRecord,
  type NcdRecord,
  type NcdRecordInput,
} from '../services/healthRecords'
import { subscribeToHealthChanges } from '../services/healthRealtime'

const auth = useAuthStore()
const records = ref<NcdRecord[]>([])
const search = ref('')
const loading = ref(true)
const saving = ref(false)
const exporting = ref(false)
const error = ref('')
const notice = ref('')
const modalOpen = ref(false)
const editing = ref<NcdRecord | null>(null)
const canCreate = computed(() => auth.profile.role === 'barangay_nurse')
const sortableColumns = [
  { key: 'household_reference', label: 'Household No.' },
  { key: 'name', label: 'Name' },
  { key: 'disease_category', label: 'Disease Category' },
  { key: 'purok', label: 'Purok' },
  { key: 'birth_date', label: 'Birthdate' },
  { key: 'maintenance', label: 'Maintenance' },
  { key: 'created_at', label: 'Date & Time Added' },
] as const
type SortKey = typeof sortableColumns[number]['key']
const filters = reactive({ disease: '', purok: '' })
const filtersOpen = ref(false)
const sortKey = ref<SortKey>('created_at')
const sortDirection = ref<'asc' | 'desc'>('desc')
const addedAtFormatter = new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' })
const diseaseOptions = computed(() => Array.from(new Set(records.value.map(record => record.disease_category)))
  .sort((left, right) => left.localeCompare(right)))
const purokOptions = computed(() => Array.from(new Set(records.value
  .map(record => record.purok)
  .filter((purok): purok is string => Boolean(purok))))
  .sort((left, right) => left.localeCompare(right, undefined, { numeric: true })))
const activeFilterCount = computed(() => Object.values(filters).filter(Boolean).length)

function canEditRecord() {
  return auth.profile.role === 'barangay_nurse'
}

function getSortValue(record: NcdRecord, key: SortKey): string | null {
  switch (key) {
    case 'household_reference':
      return record.household_reference
    case 'name':
      return [record.first_name, record.last_name].filter(Boolean).join(' ') || record.household_head
    case 'disease_category':
      return record.disease_category
    case 'purok':
      return record.purok
    case 'birth_date':
      return record.birth_date
    case 'maintenance':
      return record.maintenance
    case 'created_at':
      return record.created_at
  }
}

function filterAndSortRecords(source: NcdRecord[]) {
  return source
    .filter(record =>
      (!filters.disease || record.disease_category === filters.disease) &&
      (!filters.purok || record.purok === filters.purok))
    .sort((left, right) => {
      const leftValue = getSortValue(left, sortKey.value)
      const rightValue = getSortValue(right, sortKey.value)
      if (!leftValue && rightValue) return 1
      if (leftValue && !rightValue) return -1
      const comparison = (leftValue ?? '').localeCompare(rightValue ?? '', undefined, {
        numeric: true,
        sensitivity: 'base',
      })
      return sortDirection.value === 'asc' ? comparison : -comparison
    })
}

const filteredRecords = computed(() => filterAndSortRecords(records.value))

function formatAddedAt(value: string) {
  const date = new Date(value)
  return Number.isNaN(date.getTime()) ? '—' : addedAtFormatter.format(date)
}

function localDateStamp(date: Date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}

async function exportToExcel() {
  if (exporting.value) return
  exporting.value = true
  error.value = ''
  notice.value = ''
  try {
    const allRecords = await fetchAllNcdRecords(search.value)
    const exportRecords = filterAndSortRecords(allRecords)
    const buffer = createNcdRecordsWorkbook(exportRecords.map(record => ({
      householdNo: record.household_reference,
      name: [record.first_name, record.last_name].filter(Boolean).join(' ') || record.household_head,
      diseaseCategory: record.disease_category,
      purok: record.purok ?? '',
      birthdate: record.birth_date ?? '',
      maintenance: record.maintenance ?? '',
    })))
    const blob = new Blob([buffer], {
      type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    })
    const url = URL.createObjectURL(blob)
    const download = document.createElement('a')
    download.href = url
    download.download = `NCD_Records_${localDateStamp(new Date())}.xlsx`
    document.body.append(download)
    try {
      download.click()
    } finally {
      download.remove()
      window.setTimeout(() => URL.revokeObjectURL(url), 1000)
    }
    notice.value = `Excel export downloaded (${exportRecords.length} records).`
  } catch (exportError) {
    error.value = exportError instanceof Error
      ? `Could not export NCD records: ${exportError.message}`
      : 'Could not export NCD records.'
  } finally {
    exporting.value = false
  }
}

function toggleSort(key: SortKey) {
  if (sortKey.value === key) {
    sortDirection.value = sortDirection.value === 'asc' ? 'desc' : 'asc'
    return
  }
  sortKey.value = key
  sortDirection.value = 'asc'
}

function clearFilters() {
  filters.disease = ''
  filters.purok = ''
}

async function loadRecords() {
  loading.value = true
  error.value = ''
  try {
    records.value = await fetchNcdRecords(search.value)
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load authorized NCD records.'
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editing.value = null
  error.value = ''
  modalOpen.value = true
}

function openEdit(record: NcdRecord) {
  editing.value = record
  error.value = ''
  modalOpen.value = true
}

async function save(input: NcdRecordInput) {
  error.value = ''
  notice.value = ''
  saving.value = true
  try {
    const saved = await saveNcdRecord(input, editing.value?.id)
    const action = editing.value
      ? editing.value.status === 'archived' ? 'Archived NCD record updated.' : 'NCD record updated.'
      : 'NCD record added.'
    notice.value = saved.source_id
      ? action
      : `${action} This household number is not on the map, so the record will not appear there.`
    modalOpen.value = false
    await loadRecords()
  } catch (saveError) {
    error.value = saveError instanceof Error ? saveError.message : 'Could not save this NCD record.'
  } finally {
    saving.value = false
  }
}

async function setArchived(record: NcdRecord, archived: boolean) {
  const action = archived ? 'archive' : 'restore'
  if (!window.confirm(`Confirm you want to ${action} the NCD record for ${record.household_reference}?`)) return
  error.value = ''
  notice.value = ''
  saving.value = true
  try {
    await updateNcdRecord(record.id, {
      status: archived ? 'archived' : 'active',
    })
    notice.value = `NCD record ${archived ? 'archived' : 'restored'}.`
    await loadRecords()
  } catch (archiveError) {
    error.value = archiveError instanceof Error ? archiveError.message : `Could not ${action} the NCD record.`
  } finally {
    saving.value = false
  }
}

let searchTimer = 0
let realtimeTimer = 0
let unsubscribe: (() => void) | null = null
watch(search, () => {
  window.clearTimeout(searchTimer)
  searchTimer = window.setTimeout(loadRecords, 250)
})
onMounted(() => {
  void loadRecords()
  unsubscribe = subscribeToHealthChanges(() => {
    window.clearTimeout(realtimeTimer)
    realtimeTimer = window.setTimeout(loadRecords, 200)
  })
})
onBeforeUnmount(() => {
  window.clearTimeout(searchTimer)
  window.clearTimeout(realtimeTimer)
  unsubscribe?.()
})
</script>

<template>
  <div class="crud-page">
    <div class="page-heading">
      <div><p class="eyebrow">AUTHORIZED CLINICAL MONITORING</p><h2>NCD record management</h2></div>
      <div class="heading-actions">
        <button class="secondary-button" type="button" :disabled="exporting" :aria-busy="exporting" @click="exportToExcel">
          <FileSpreadsheet :size="16" />{{ exporting ? 'Exporting…' : 'Export Excel' }}
        </button>
        <button class="secondary-button" :disabled="loading" @click="loadRecords"><RefreshCw :size="16" />Refresh</button>
        <button v-if="canCreate" class="primary-button" @click="openCreate"><Plus :size="18" />Submit NCD record</button>
      </div>
    </div>
    <p v-if="notice" class="success-message" role="status">{{ notice }}</p>
    <p v-if="error && !modalOpen" class="error-message" role="alert">{{ error }}</p>
    <section class="table-card">
      <div class="table-toolbar ncd-toolbar">
        <div class="ncd-toolbar-controls">
          <div class="search-box"><Search :size="17" /><input v-model="search" placeholder="Search household number or name" aria-label="Search NCD records"></div>
          <div class="ncd-filter-wrap">
            <button
              class="filter-button ncd-filter-button"
              type="button"
              aria-controls="ncd-record-filters"
              :aria-expanded="filtersOpen"
              @click="filtersOpen = !filtersOpen"
            >
              <Filter :size="15" />
              Filter
              <span v-if="activeFilterCount" class="ncd-filter-count">{{ activeFilterCount }}</span>
            </button>
            <div v-if="filtersOpen" id="ncd-record-filters" class="ncd-filter-panel" role="region" aria-label="Filter NCD records">
              <label>
                Disease category
                <select v-model="filters.disease">
                  <option value="">All categories</option>
                  <option v-for="disease in diseaseOptions" :key="disease" :value="disease">{{ disease }}</option>
                </select>
              </label>
              <label>
                Purok
                <select v-model="filters.purok">
                  <option value="">All puroks</option>
                  <option v-for="purok in purokOptions" :key="purok" :value="purok">{{ purok }}</option>
                </select>
              </label>
              <button class="text-button ncd-clear-filters" type="button" :disabled="!activeFilterCount" @click="clearFilters">
                <RotateCcw :size="13" />Clear filters
              </button>
            </div>
          </div>
        </div>
      </div>
      <div v-if="loading" class="user-loading" role="status">Loading authorized NCD records…</div>
      <div v-else-if="!filteredRecords.length" class="user-empty"><ClipboardList :size="28" /><strong>{{ activeFilterCount ? 'No records match these filters' : 'No NCD records found' }}</strong><span>{{ activeFilterCount ? 'Clear or adjust the selected filters to see more records.' : 'Records only appear for households you are authorized to access.' }}</span></div>
      <div v-else class="table-wrap">
        <table class="ncd-table">
          <thead>
            <tr>
              <th v-for="column in sortableColumns" :key="column.key" :aria-sort="sortKey === column.key ? sortDirection === 'asc' ? 'ascending' : 'descending' : 'none'">
                <button class="ncd-sort-button" type="button" :aria-label="`Sort by ${column.label}`" @click="toggleSort(column.key)">
                  {{ column.label }}
                  <ArrowUp v-if="sortKey === column.key && sortDirection === 'asc'" :size="12" />
                  <ArrowDown v-else-if="sortKey === column.key && sortDirection === 'desc'" :size="12" />
                  <ArrowUpDown v-else :size="12" />
                </button>
              </th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="record in filteredRecords" :key="record.id">
              <td><b>{{ record.household_reference }}</b></td>
              <td>{{ [record.first_name, record.last_name].filter(Boolean).join(' ') || record.household_head }}</td>
              <td>{{ record.disease_category }}</td>
              <td>{{ record.purok ?? '—' }}</td>
              <td>{{ formatBirthdate(record.birth_date) }}</td>
              <td>{{ record.maintenance ?? '—' }}</td>
              <td>{{ formatAddedAt(record.created_at) }}</td>
              <td>
                <div class="ncd-actions">
                  <button v-if="canEditRecord()" class="row-action" :aria-label="`Edit record ${record.id}`" @click="openEdit(record)"><Pencil :size="15" /></button>
                  <button v-if="canCreate && record.status !== 'archived'" class="row-action" :disabled="saving" @click="setArchived(record, true)">Archive</button>
                  <button v-else-if="canCreate" class="row-action" :disabled="saving" @click="setArchived(record, false)">Restore</button>
                  <span v-if="!canEditRecord()">Read only</span>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <NcdRecordEditor
      v-if="modalOpen"
      :record="editing"
      :saving="saving"
      :error="error"
      @save="save"
      @cancel="modalOpen = false"
    />

  </div>
</template>

<style scoped>
.ncd-toolbar{gap:10px}
.ncd-toolbar-controls{display:flex;align-items:center;gap:9px;width:100%;min-width:0}
.ncd-toolbar-controls .search-box{flex:1;min-width:160px}
.ncd-filter-wrap{position:relative;flex:none}
.ncd-filter-button{display:inline-flex;align-items:center;justify-content:center;gap:7px;min-height:38px}
.ncd-filter-count{display:inline-grid;min-width:18px;height:18px;place-items:center;padding:0 5px;border-radius:10px;background:#fbe8dc;color:#873b18;font-size:9px;font-weight:700}
.ncd-filter-panel{position:absolute;z-index:30;top:calc(100% + 8px);right:0;width:min(330px,calc(100vw - 40px));display:grid;gap:12px;padding:16px;background:#fff;border:1px solid var(--border);border-radius:12px;box-shadow:0 12px 32px rgba(30,40,52,.18)}
.ncd-filter-panel label{display:grid;gap:6px;color:#4b5563;font-size:10px;font-weight:600}
.ncd-filter-panel select{width:100%;min-height:38px;padding:0 10px;border:1px solid var(--border);border-radius:8px;background:#fff;color:#252525;font:inherit}
.ncd-clear-filters{display:inline-flex;align-items:center;gap:5px;justify-self:start}
.ncd-clear-filters:disabled{opacity:.5;cursor:not-allowed}
.ncd-sort-button{display:inline-flex;align-items:center;gap:5px;padding:0;border:0;background:transparent;color:inherit;font:inherit;letter-spacing:inherit;text-transform:inherit;white-space:nowrap;cursor:pointer}
.ncd-sort-button svg{flex:none;color:var(--gray)}
.ncd-sort-button:hover{color:var(--red)}
.ncd-table{min-width:1100px}
.review-status{display:inline-block;padding:5px 8px;border-radius:20px;background:#fff5df;color:#9b6b06;font-size:9px;white-space:nowrap}
.review-status.verified{background:#edf7ef;color:var(--green)}
.review-status.returned_for_correction{background:#f9ecec;color:#8f2d3a}
.review-status.archived{background:#f0f0f0;color:#666}
.ncd-actions{display:flex;align-items:center;gap:4px;white-space:nowrap;font-size:9px;color:var(--gray)}
.approve-action{color:var(--green)}
.return-action{color:#a07109}
.review-history-modal{max-height:88vh;overflow:auto}
.review-history-list{list-style:none;padding:0;margin:16px 0}
.review-history-list li{padding:12px 0;border-top:1px solid var(--border)}
.review-history-list li>div{display:flex;justify-content:space-between;gap:12px;font-size:11px}
.review-history-list time{color:var(--gray);font-size:9px}
.review-history-list p{font-size:10px;color:var(--gray)}
.review-history-list blockquote{margin:8px 0 0;padding-left:10px;border-left:2px solid var(--orange);font-size:10px}
@media(max-width:600px){.ncd-toolbar{display:grid}.ncd-toolbar-controls .search-box{width:100%;min-width:0}.ncd-filter-panel{right:0}}
</style>
