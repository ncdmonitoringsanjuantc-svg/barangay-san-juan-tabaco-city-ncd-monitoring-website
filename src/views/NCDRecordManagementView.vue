<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import {
  Archive, ArchiveRestore, ArrowDown, ArrowUp, ArrowUpDown, ChevronLeft, ChevronRight, ClipboardList,
  FileSpreadsheet, Filter, Pencil, Plus, RefreshCw, RotateCcw, Search, Trash2,
} from 'lucide-vue-next'
import NcdRecordEditor from '../components/NcdRecordEditor.vue'
import { useAuthStore } from '../stores/auth'
import { createNcdRecordsWorkbook } from '../services/ncdRecordsWorkbook'
import { formatBirthdate } from '../utils/dateFormatting'
import {
  fetchAllNcdRecords,
  fetchNcdRecords,
  permanentlyDeleteArchivedNcdRecord,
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
const deleting = ref(false)
const restoring = ref(false)
const exporting = ref(false)
const error = ref('')
const notice = ref('')
const modalOpen = ref(false)
const editing = ref<NcdRecord | null>(null)
const deleteTarget = ref<NcdRecord | null>(null)
const restoreTarget = ref<NcdRecord | null>(null)
const deleteMode = ref<'archive' | 'permanent'>('archive')
const showArchived = ref(false)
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
const page = ref(1)
const pageSize = ref(25)
const addedAtFormatter = new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' })
const diseaseOptions = computed(() => Array.from(new Set(records.value.flatMap(record =>
  record.disease_category.split(',').map(category => category.trim()).filter(Boolean),
))).sort((left, right) => left.localeCompare(right)))
const purokOptions = computed(() => Array.from(new Set(records.value
  .map(record => record.purok)
  .filter((purok): purok is string => Boolean(purok))))
  .sort((left, right) => left.localeCompare(right, undefined, { numeric: true })))
const archivedCount = computed(() => records.value.filter(record => record.status === 'archived').length)
const activeFilterCount = computed(() =>
  Object.values(filters).filter(Boolean).length + Number(showArchived.value))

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
      (showArchived.value ? record.status === 'archived' : record.status !== 'archived') &&
      (!filters.disease || record.disease_category.split(',').some(category =>
        category.trim().toLocaleLowerCase() === filters.disease.toLocaleLowerCase(),
      )) &&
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
const pageCount = computed(() => Math.max(1, Math.ceil(filteredRecords.value.length / pageSize.value)))
const resultStart = computed(() => filteredRecords.value.length ? (page.value - 1) * pageSize.value + 1 : 0)
const resultEnd = computed(() => Math.min(page.value * pageSize.value, filteredRecords.value.length))
const paginatedRecords = computed(() =>
  filteredRecords.value.slice((page.value - 1) * pageSize.value, page.value * pageSize.value),
)

function changePage(nextPage: number) {
  if (nextPage < 1 || nextPage > pageCount.value) return
  page.value = nextPage
}

function changePageSize() {
  page.value = 1
}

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
  showArchived.value = false
  page.value = 1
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

function requestDelete(record: NcdRecord) {
  deleteMode.value = 'archive'
  deleteTarget.value = record
  error.value = ''
  notice.value = ''
}

function requestPermanentDelete(record: NcdRecord) {
  deleteMode.value = 'permanent'
  deleteTarget.value = record
  error.value = ''
  notice.value = ''
}

function closeDeleteConfirmation() {
  if (deleting.value) return
  deleteTarget.value = null
  error.value = ''
}

async function confirmDelete() {
  const record = deleteTarget.value
  if (!record || deleting.value) return
  error.value = ''
  notice.value = ''
  deleting.value = true
  try {
    if (deleteMode.value === 'permanent') {
      await permanentlyDeleteArchivedNcdRecord(record.id)
      notice.value = `Archived NCD record for ${record.household_reference} was permanently deleted.`
    } else {
      await updateNcdRecord(record.id, { status: 'archived' })
      showArchived.value = false
      notice.value = `NCD record for ${record.household_reference} was deleted and moved to Archived. You can restore it from Archived records.`
    }
    deleteTarget.value = null
    await loadRecords()
  } catch (deleteError) {
    error.value = deleteError instanceof Error ? deleteError.message : 'Could not delete this NCD record.'
  } finally {
    deleting.value = false
  }
}

function requestRestore(record: NcdRecord) {
  restoreTarget.value = record
  error.value = ''
  notice.value = ''
}

function closeRestoreConfirmation() {
  if (restoring.value) return
  restoreTarget.value = null
  error.value = ''
}

async function confirmRestore() {
  const record = restoreTarget.value
  if (!record || restoring.value) return
  error.value = ''
  notice.value = ''
  restoring.value = true
  try {
    await updateNcdRecord(record.id, { status: 'active' })
    restoreTarget.value = null
    showArchived.value = false
    notice.value = `NCD record for ${record.household_reference} restored.`
    await loadRecords()
  } catch (restoreError) {
    error.value = restoreError instanceof Error ? restoreError.message : 'Could not restore the NCD record.'
  } finally {
    restoring.value = false
  }
}

let searchTimer = 0
let realtimeTimer = 0
let unsubscribe: (() => void) | null = null
watch([search, () => filters.disease, () => filters.purok, showArchived], () => {
  page.value = 1
})
watch(pageCount, count => {
  if (page.value > count) page.value = count
})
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
    <p v-if="error && !modalOpen && !deleteTarget && !restoreTarget" class="error-message" role="alert">{{ error }}</p>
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
          <button
            class="filter-button ncd-archived-toggle"
            type="button"
            :aria-pressed="showArchived"
            :disabled="loading"
            @click="showArchived = !showArchived"
          >
            <ArchiveRestore v-if="showArchived" :size="15" />
            <Archive v-else :size="15" />
            {{ showArchived ? 'Active records' : 'Archived records' }}
            <span v-if="archivedCount" class="ncd-filter-count">{{ archivedCount }}</span>
          </button>
        </div>
      </div>
      <div v-if="loading" class="user-loading" role="status">Loading authorized NCD records…</div>
      <div v-if="!loading" class="ncd-results-bar">
        <span>Showing <b>{{ resultStart }}–{{ resultEnd }}</b> of <b>{{ filteredRecords.length.toLocaleString() }}</b> filtered results</span>
        <label>Rows per page
          <select v-model.number="pageSize" aria-label="NCD records rows per page" @change="changePageSize">
            <option :value="10">10</option>
            <option :value="25">25</option>
            <option :value="50">50</option>
            <option :value="100">100</option>
          </select>
        </label>
      </div>
      <div v-if="!loading && !filteredRecords.length" class="user-empty"><ClipboardList :size="28" /><strong>{{ activeFilterCount ? 'No records match these filters' : 'No NCD records found' }}</strong><span>{{ activeFilterCount ? 'Clear or adjust the selected filters to see more records.' : 'Records only appear for households you are authorized to access.' }}</span></div>
      <div v-if="!loading && filteredRecords.length" class="table-wrap">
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
            <tr v-for="record in paginatedRecords" :key="record.id">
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
                  <button
                    v-if="canCreate && record.status !== 'archived'"
                    class="row-action delete-action"
                    type="button"
                    :aria-label="`Delete record for ${record.household_reference}`"
                    :disabled="saving || deleting || restoring"
                    @click="requestDelete(record)"
                  >
                    <Trash2 :size="14" />Delete
                  </button>
                  <button
                    v-else-if="canCreate"
                    class="row-action restore-action"
                    type="button"
                    :aria-label="`Restore record for ${record.household_reference}`"
                    :disabled="saving || deleting || restoring"
                    @click="requestRestore(record)"
                  >
                    <ArchiveRestore :size="14" />Restore
                  </button>
                  <button
                    v-if="canCreate && record.status === 'archived'"
                    class="row-action delete-action"
                    type="button"
                    :aria-label="`Permanently delete record for ${record.household_reference}`"
                    :disabled="saving || deleting || restoring"
                    @click="requestPermanentDelete(record)"
                  >
                    <Trash2 :size="14" />Delete
                  </button>
                  <span v-if="!canEditRecord()">Read only</span>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <nav v-if="!loading && filteredRecords.length" class="ncd-pagination" aria-label="NCD record pages">
        <span>Page {{ page }} of {{ pageCount }}</span>
        <div>
          <button type="button" aria-label="Previous page" :disabled="page <= 1" @click="changePage(page - 1)">
            <ChevronLeft :size="15" />Previous
          </button>
          <button type="button" aria-label="Next page" :disabled="page >= pageCount" @click="changePage(page + 1)">
            Next<ChevronRight :size="15" />
          </button>
        </div>
      </nav>
    </section>

    <NcdRecordEditor
      v-if="modalOpen"
      :record="editing"
      :saving="saving"
      :error="error"
      @save="save"
      @cancel="modalOpen = false"
    />

    <div v-if="deleteTarget" class="ncd-delete-overlay" @click.self="closeDeleteConfirmation">
      <section
        class="ncd-delete-modal"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="ncd-delete-title"
        aria-describedby="ncd-delete-description"
        tabindex="-1"
        @keydown.esc.stop.prevent="closeDeleteConfirmation"
      >
        <div class="ncd-delete-icon"><Trash2 :size="21" /></div>
        <p class="eyebrow">{{ deleteMode === 'permanent' ? 'PERMANENTLY DELETE NCD RECORD' : 'REMOVE NCD RECORD' }}</p>
        <h3 id="ncd-delete-title">
          {{ deleteMode === 'permanent' ? 'Permanently delete this archived record?' : 'Are you sure you want to delete this record?' }}
        </h3>
        <p id="ncd-delete-description" class="ncd-delete-description">
          <template v-if="deleteMode === 'permanent'">
            This permanently deletes the archived record and its review history from the database. A basic deletion event will remain in the activity log. This cannot be undone.
          </template>
          <template v-else>
            This will remove the record from active records and move it to Archived. Its audit history is preserved, and you can restore it later.
          </template>
        </p>
        <div class="ncd-delete-summary">
          <strong>{{ [deleteTarget.first_name, deleteTarget.last_name].filter(Boolean).join(' ') || deleteTarget.household_head }}</strong>
          <span>{{ deleteTarget.household_reference }} · {{ deleteTarget.disease_category }}</span>
        </div>
        <p v-if="error" class="ncd-delete-error" role="alert">{{ error }}</p>
        <div class="ncd-delete-actions">
          <button class="ncd-delete-cancel" type="button" :disabled="deleting" autofocus @click="closeDeleteConfirmation">No, keep record</button>
          <button class="ncd-delete-confirm" type="button" :disabled="deleting" :aria-busy="deleting" @click="confirmDelete">
            {{ deleting ? 'Deleting…' : deleteMode === 'permanent' ? 'Yes, permanently delete' : 'Yes, delete record' }}
          </button>
        </div>
      </section>
    </div>

    <div v-if="restoreTarget" class="ncd-delete-overlay ncd-restore-overlay" @click.self="closeRestoreConfirmation">
      <section
        class="ncd-delete-modal ncd-restore-modal"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="ncd-restore-title"
        aria-describedby="ncd-restore-description"
        tabindex="-1"
        @keydown.esc.stop.prevent="closeRestoreConfirmation"
      >
        <div class="ncd-delete-icon ncd-restore-icon"><ArchiveRestore :size="21" /></div>
        <p class="eyebrow">RESTORE ARCHIVED RECORD</p>
        <h3 id="ncd-restore-title">Restore this NCD record?</h3>
        <p id="ncd-restore-description" class="ncd-delete-description">
          This record will return to your active records and appear in current monitoring views again.
        </p>
        <div class="ncd-delete-summary">
          <strong>{{ [restoreTarget.first_name, restoreTarget.last_name].filter(Boolean).join(' ') || restoreTarget.household_head }}</strong>
          <span>{{ restoreTarget.household_reference }} · {{ restoreTarget.disease_category }}</span>
        </div>
        <p v-if="error" class="ncd-delete-error" role="alert">{{ error }}</p>
        <div class="ncd-delete-actions">
          <button class="ncd-delete-cancel" type="button" :disabled="restoring" autofocus @click="closeRestoreConfirmation">No, keep archived</button>
          <button class="ncd-restore-confirm" type="button" :disabled="restoring" :aria-busy="restoring" @click="confirmRestore">
            {{ restoring ? 'Restoring…' : 'Yes, restore record' }}
          </button>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.ncd-toolbar{gap:10px}
.ncd-toolbar-controls{display:flex;align-items:center;gap:9px;width:100%;min-width:0}
.ncd-toolbar-controls .search-box{flex:1;min-width:160px}
.ncd-filter-wrap{position:relative;flex:none}
.ncd-filter-button{display:inline-flex;align-items:center;justify-content:center;gap:7px;min-height:38px}
.ncd-archived-toggle{display:inline-flex;flex:none;align-items:center;justify-content:center;gap:7px;min-height:38px}
.ncd-filter-count{display:inline-grid;min-width:18px;height:18px;place-items:center;padding:0 5px;border-radius:10px;background:#fbe8dc;color:#873b18;font-size:9px;font-weight:700}
.ncd-filter-panel{position:absolute;z-index:30;top:calc(100% + 8px);right:0;width:min(330px,calc(100vw - 40px));display:grid;gap:12px;padding:16px;background:#fff;border:1px solid var(--border);border-radius:12px;box-shadow:0 12px 32px rgba(30,40,52,.18)}
.ncd-filter-panel label{display:grid;gap:6px;color:#4b5563;font-size:10px;font-weight:600}
.ncd-filter-panel select{width:100%;min-height:38px;padding:0 10px;border:1px solid var(--border);border-radius:8px;background:#fff;color:#252525;font:inherit}
.ncd-clear-filters{display:inline-flex;align-items:center;gap:5px;justify-self:start}
.ncd-clear-filters:disabled{opacity:.5;cursor:not-allowed}
.ncd-results-bar{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-bottom:1px solid var(--border);color:#747d85;font-size:10px}
.ncd-results-bar b{color:#3a4248}
.ncd-results-bar label{display:flex;align-items:center;gap:7px;white-space:nowrap}
.ncd-results-bar select{height:30px;padding:0 8px;border:1px solid #e4ddda;border-radius:7px;background:#fff;color:#45484d;font:inherit}
.ncd-pagination{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 16px;border-top:1px solid var(--border);color:#737d85;font-size:10px}
.ncd-pagination>div{display:flex;gap:7px}
.ncd-pagination button{display:inline-flex;min-height:32px;align-items:center;justify-content:center;gap:6px;padding:0 9px;border:1px solid var(--border);border-radius:9px;background:#fff;color:#65313a;font:inherit;font-size:10px;font-weight:700;cursor:pointer}
.ncd-pagination button:not(:disabled):hover{border-color:#c99591;background:#fff8f6}
.ncd-pagination button:disabled{opacity:.45;cursor:not-allowed}
.ncd-sort-button{display:inline-flex;align-items:center;gap:5px;padding:0;border:0;background:transparent;color:inherit;font:inherit;letter-spacing:inherit;text-transform:inherit;white-space:nowrap;cursor:pointer}
.ncd-sort-button svg{flex:none;color:var(--gray)}
.ncd-sort-button:hover{color:var(--red)}
.ncd-table{min-width:1100px}
.ncd-actions .delete-action{display:inline-flex;align-items:center;gap:4px;padding:5px 7px;border-radius:6px;background:#fff3f2;color:#a52a35;font-weight:600}
.ncd-actions .delete-action svg{color:inherit}
.ncd-actions .delete-action:hover{background:#ffe5e2;color:#8f1f2c}
.ncd-actions .delete-action:disabled{opacity:.5;cursor:not-allowed}
.ncd-actions .restore-action{display:inline-flex;align-items:center;gap:4px;padding:5px 7px;border-radius:6px;background:#edf7ef;color:#287447;font-weight:600}
.ncd-actions .restore-action svg{color:inherit}
.ncd-actions .restore-action:hover{background:#dff1e4;color:#1f6039}
.ncd-actions .restore-action:disabled{opacity:.5;cursor:not-allowed}
.ncd-delete-overlay{position:fixed;z-index:1000;inset:0;display:grid;place-items:center;padding:20px;background:rgba(19,26,34,.62);backdrop-filter:blur(4px)}
.ncd-delete-modal{width:min(440px,100%);padding:25px;border:1px solid #eadbd7;border-radius:18px;background:#fff;box-shadow:0 24px 70px rgba(19,26,34,.28)}
.ncd-delete-icon{display:grid;width:44px;height:44px;place-items:center;margin-bottom:16px;border:1px solid #f1d0cc;border-radius:13px;background:#fff0ee;color:#a52a35}
.ncd-delete-modal>.eyebrow{margin:0 0 7px;color:#9a4650;font-size:9px;font-weight:700;letter-spacing:1px}
.ncd-delete-modal h3{margin:0;color:#332c30;font-size:20px;line-height:1.35}
.ncd-delete-description{margin:10px 0 16px;color:#626b73;font-size:12px;line-height:1.65}
.ncd-delete-summary{display:grid;gap:4px;padding:12px 14px;border:1px solid #eee6e2;border-radius:10px;background:#faf8f6}
.ncd-delete-summary strong{color:#3a3336;font-size:12px}
.ncd-delete-summary span{color:#69737a;font-size:10px}
.ncd-delete-error{margin:12px 0 0;color:#a52a35;font-size:11px;line-height:1.5}
.ncd-delete-actions{display:flex;justify-content:flex-end;flex-wrap:wrap;gap:9px;margin-top:20px}
.ncd-delete-actions button{min-height:39px;padding:0 13px;border:1px solid transparent;border-radius:9px;font:inherit;font-size:11px;font-weight:700;cursor:pointer}
.ncd-delete-actions button:disabled{opacity:.55;cursor:not-allowed}
.ncd-delete-cancel{border-color:#e4dedb!important;background:#fff;color:#535d64}
.ncd-delete-confirm{background:#a52a35;color:#fff}
.ncd-delete-confirm:hover:not(:disabled){background:#8f1f2c}
.ncd-restore-icon{border-color:#cfe6d5;background:#edf7ef;color:#287447}
.ncd-restore-modal>.eyebrow{color:#287447}
.ncd-restore-confirm{background:#287447;color:#fff}
.ncd-restore-confirm:hover:not(:disabled){background:#1f6039}
:global(html.dark-mode .ncd-delete-modal){border-color:#3a4651;background:#1a2530;color:#e5ebf0}
:global(html.dark-mode .ncd-delete-icon){border-color:#603b40;background:#382228;color:#f3a8ab}
:global(html.dark-mode .ncd-delete-modal>.eyebrow){color:#f3a8ab}
:global(html.dark-mode .ncd-delete-modal h3),:global(html.dark-mode .ncd-delete-summary strong){color:#e5ebf0}
:global(html.dark-mode .ncd-delete-description),:global(html.dark-mode .ncd-delete-summary span){color:#bdc8d1}
:global(html.dark-mode .ncd-delete-summary){border-color:#3a4651;background:#202b35}
:global(html.dark-mode .ncd-delete-error){color:#ffb4b9}
:global(html.dark-mode .ncd-delete-cancel){border-color:#43515e!important;background:#202b35;color:#dce4ed}
:global(html.dark-mode .ncd-actions button.delete-action){background:#42232a;color:#ffb4b9}
:global(html.dark-mode .ncd-actions button.delete-action:hover){background:#5a2e36;color:#ffd8db}
:global(html.dark-mode .ncd-restore-icon){border-color:#345745;background:#1e3528;color:#93e5ad}
:global(html.dark-mode .ncd-restore-modal>.eyebrow){color:#93e5ad}
:global(html.dark-mode .ncd-actions button.restore-action){background:#1e382b;color:#a6efbc}
:global(html.dark-mode .ncd-actions button.restore-action:hover){background:#294b36;color:#c9f8d5}
:global(html.dark-mode button.ncd-delete-confirm){background:#a52a35;color:#fff}
:global(html.dark-mode button.ncd-delete-confirm:hover:not(:disabled)){background:#8f1f2c}
:global(html.dark-mode button.ncd-restore-confirm){background:#287447;color:#fff}
:global(html.dark-mode button.ncd-restore-confirm:hover:not(:disabled)){background:#338957}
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
:global(html.dark-mode .ncd-results-bar),:global(html.dark-mode .ncd-pagination){border-color:#354350;color:#a8b5c2}
:global(html.dark-mode .ncd-results-bar b){color:#dce5ec}
:global(html.dark-mode .ncd-results-bar select),:global(html.dark-mode .ncd-pagination button){border-color:#435363;background:#202e3a;color:#e3eaf0}
@media(max-width:600px){
  .ncd-toolbar{display:grid}
  .ncd-toolbar-controls{flex-wrap:wrap}
  .ncd-toolbar-controls .search-box{width:100%;min-width:0;flex-basis:100%}
  .ncd-filter-panel{right:0}
  .ncd-results-bar{align-items:flex-start;flex-direction:column;padding:11px 14px}
  .ncd-pagination{padding:12px 14px}
  .ncd-delete-modal{padding:20px}
  .ncd-delete-actions{display:grid;grid-template-columns:1fr}
  .ncd-delete-actions button{width:100%}
}
</style>
