<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch, type Component } from 'vue'
import {
  Activity, Archive, ArchiveRestore, CalendarDays, ChevronLeft,
  ChevronRight, Clock3, FilePlus2, FileSearch, LogIn, LogOut, Pencil,
  RefreshCw, Search, ShieldCheck, UserCog, UserRound, Users, X,
} from 'lucide-vue-next'
import { supabase } from '../services/supabase'

type ActivityType = 'created' | 'updated' | 'archived' | 'restored' | 'login' | 'logout' | 'account_management' | 'other'

interface ActivityUser {
  id: string
  name: string
  role: string | null
}

interface ActivityRecord {
  id: number
  user_id: string | null
  affected_user_id: string | null
  action: string
  module: string
  description: string | null
  previous_value: Record<string, unknown> | null
  new_value: Record<string, unknown> | null
  created_at: string
  actor_name: string
  actor_role: string | null
  affected_name: string | null
  affected_role: string | null
  activity_type: ActivityType
}

interface ActivityLogResponse {
  rows: ActivityRecord[]
  total: number
  summary: {
    total: number
    today: number
    login: number
    modifications: number
  }
  options: {
    users: ActivityUser[]
    modules: string[]
  }
}

const records = ref<ActivityRecord[]>([])
const users = ref<ActivityUser[]>([])
const modules = ref<string[]>([])
const summary = ref({ total: 0, today: 0, login: 0, modifications: 0 })
const total = ref(0)
const loading = ref(false)
const activityLoaded = ref(false)
const summaryLoaded = ref(false)
const error = ref('')
const search = ref('')
const dateFrom = ref('')
const dateTo = ref('')
const userFilter = ref('')
const roleFilter = ref('')
const typeFilter = ref('')
const moduleFilter = ref('')
const page = ref(1)
const pageSize = ref(25)
const selectedRecord = ref<ActivityRecord | null>(null)
let searchTimer: ReturnType<typeof setTimeout> | undefined

const pageCount = computed(() => Math.max(1, Math.ceil(total.value / pageSize.value)))
const resultStart = computed(() => total.value ? (page.value - 1) * pageSize.value + 1 : 0)
const resultEnd = computed(() => Math.min(page.value * pageSize.value, total.value))
const hasFilters = computed(() => Boolean(
  search.value || dateFrom.value || dateTo.value || userFilter.value ||
  roleFilter.value || typeFilter.value || moduleFilter.value,
))

const typeOptions: { value: ActivityType; label: string }[] = [
  { value: 'created', label: 'Created' },
  { value: 'updated', label: 'Updated' },
  { value: 'archived', label: 'Archived' },
  { value: 'restored', label: 'Restored' },
  { value: 'login', label: 'Login' },
  { value: 'logout', label: 'Logout' },
  { value: 'account_management', label: 'Account Management' },
  { value: 'other', label: 'Other' },
]

const summaryCards = computed(() => [
  { label: 'Total Activities', value: summaryLoaded.value ? summary.value.total.toLocaleString() : '—', icon: Activity, tone: 'maroon' },
  { label: "Today's Activities", value: summaryLoaded.value ? summary.value.today.toLocaleString() : '—', icon: CalendarDays, tone: 'orange' },
  { label: 'Login Activities', value: summaryLoaded.value ? summary.value.login.toLocaleString() : '—', icon: ShieldCheck, tone: 'blue' },
  { label: 'Data Modification Activities', value: summaryLoaded.value ? summary.value.modifications.toLocaleString() : '—', icon: Pencil, tone: 'green' },
])

function localDayStart(value: string) {
  return value ? new Date(`${value}T00:00:00`).toISOString() : null
}

function localDayEnd(value: string) {
  if (!value) return null
  const end = new Date(`${value}T00:00:00`)
  end.setDate(end.getDate() + 1)
  return end.toISOString()
}

async function loadActivity() {
  if (!supabase) {
    error.value = 'Supabase is not configured. Activity records are unavailable.'
    return
  }
  if (dateFrom.value && dateTo.value && dateFrom.value > dateTo.value) {
    error.value = 'The start date must be on or before the end date.'
    records.value = []
    total.value = 0
    return
  }

  loading.value = true
  error.value = ''
  try {
    const today = new Date()
    today.setHours(0, 0, 0, 0)
    const tomorrow = new Date(today)
    tomorrow.setDate(tomorrow.getDate() + 1)
    const { data, error: queryError } = await supabase.rpc('read_activity_log_page', {
      p_search: search.value.trim() || null,
      p_from: localDayStart(dateFrom.value),
      p_to: localDayEnd(dateTo.value),
      p_user_id: userFilter.value || null,
      p_role: roleFilter.value || null,
      p_activity_type: typeFilter.value || null,
      p_module: moduleFilter.value || null,
      p_limit: pageSize.value,
      p_offset: (page.value - 1) * pageSize.value,
      p_today_start: today.toISOString(),
      p_today_end: tomorrow.toISOString(),
    })
    if (queryError) throw queryError
    if (!data || typeof data !== 'object') throw new Error('The activity log returned an invalid response.')

    const result = data as ActivityLogResponse
    const counts = result.summary && Object.values(result.summary)
    if (
      !Array.isArray(result.rows) ||
      !Number.isFinite(result.total) ||
      !counts ||
      counts.some(count => !Number.isFinite(count) || count < 0) ||
      !Array.isArray(result.options?.users) ||
      !Array.isArray(result.options?.modules)
    ) {
      throw new Error('The activity log returned an invalid response.')
    }
    records.value = result.rows
    total.value = result.total
    summary.value = result.summary
    users.value = result.options.users
    modules.value = result.options.modules
    activityLoaded.value = true
    summaryLoaded.value = true
  } catch (cause) {
    error.value = cause instanceof Error ? cause.message : 'Could not load the activity log.'
  } finally {
    loading.value = false
  }
}

function applyFilters() {
  page.value = 1
  void loadActivity()
}

function clearFilters() {
  search.value = ''
  dateFrom.value = ''
  dateTo.value = ''
  userFilter.value = ''
  roleFilter.value = ''
  typeFilter.value = ''
  moduleFilter.value = ''
  page.value = 1
  void loadActivity()
}

function changePage(nextPage: number) {
  if (nextPage < 1 || nextPage > pageCount.value || loading.value) return
  page.value = nextPage
  void loadActivity()
}

function changePageSize() {
  page.value = 1
  void loadActivity()
}

function formatDate(value: string) {
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return 'Unknown date'
  return new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' }).format(date)
}

function titleCase(value: string | null | undefined) {
  if (!value) return '—'
  return value.replaceAll('_', ' ').replace(/\b\w/g, character => character.toUpperCase())
}

function actionLabel(action: string) {
  const knownLabels: Record<string, string> = {
    account_created: 'Account created',
    account_invited: 'Account invited',
    account_status_changed: 'Account status changed',
    household_registered: 'Household created',
    household_updated: 'Household updated',
    ncd_record_submitted: 'NCD record created',
    ncd_record_updated: 'NCD record updated',
    ncd_record_archived: 'NCD record archived',
    ncd_record_restored: 'NCD record restored',
    ncd_record_deleted: 'NCD record permanently deleted',
    ncd_record_verified: 'NCD record verified',
    ncd_record_returned: 'NCD record returned',
    role_assigned: 'Role assigned',
    role_changed: 'Role changed',
    profile_updated: 'Profile updated',
    zone_assignments_changed: 'Service areas changed',
    invitation_resent: 'Invitation resent',
    password_reset_requested: 'Password reset requested',
    password_changed_by_admin: 'Password changed by Administrator',
    login: 'Signed in',
    logout: 'Signed out',
  }
  return knownLabels[action] ?? titleCase(action)
}

function typeLabel(type: ActivityType) {
  return typeOptions.find(option => option.value === type)?.label ?? 'Other'
}

function typeIcon(type: ActivityType): Component {
  switch (type) {
    case 'created': return FilePlus2
    case 'updated': return Pencil
    case 'archived': return Archive
    case 'restored': return ArchiveRestore
    case 'login': return LogIn
    case 'logout': return LogOut
    case 'account_management': return UserCog
    default: return Activity
  }
}

function displayValue(value: Record<string, unknown> | null) {
  return value ? JSON.stringify(value, null, 2) : ''
}

onMounted(() => { void loadActivity() })
onBeforeUnmount(() => {
  if (searchTimer) clearTimeout(searchTimer)
})

watch(search, () => {
  page.value = 1
  if (searchTimer) clearTimeout(searchTimer)
  searchTimer = setTimeout(() => { void loadActivity() }, 300)
})
</script>

<template>
  <div class="activity-page">
    <header class="activity-heading">
      <div>
        <p class="activity-eyebrow">SECURITY &amp; ACCOUNTABILITY</p>
        <h2>Activity Log</h2>
        <p class="activity-subtitle">Monitor and review activities performed across the system.</p>
      </div>
      <button class="activity-refresh" type="button" :disabled="loading" @click="loadActivity">
        <RefreshCw :size="16" :class="{ spinning: loading }" />
        {{ loading ? 'Refreshing…' : 'Refresh' }}
      </button>
    </header>

    <p v-if="error" class="activity-error" role="alert">
      <FileSearch :size="17" />
      <span>{{ error }}</span>
      <button type="button" @click="loadActivity">Try again</button>
    </p>

    <section class="activity-summary" aria-label="Activity summary">
      <article v-for="card in summaryCards" :key="card.label" class="activity-stat">
        <span class="activity-stat-icon" :class="card.tone"><component :is="card.icon" :size="19" /></span>
        <span class="activity-stat-copy"><small>{{ card.label }}</small><strong>{{ card.value }}</strong></span>
      </article>
    </section>

    <section class="activity-workspace">
      <div class="activity-toolbar">
        <div>
          <h3>System activity</h3>
          <p>Audit entries are read-only and cannot be changed here.</p>
        </div>
        <span class="activity-total">{{ activityLoaded ? total.toLocaleString() : '—' }} {{ total === 1 ? 'record' : 'records' }}</span>
      </div>

      <div class="activity-filters">
        <label class="activity-search">
          <Search :size="17" />
          <input v-model="search" type="search" placeholder="Search user, activity, module, description" aria-label="Search activity log">
        </label>
        <label class="activity-filter">
          <span>Date from</span>
          <input v-model="dateFrom" type="date" @change="applyFilters">
        </label>
        <label class="activity-filter">
          <span>Date to</span>
          <input v-model="dateTo" type="date" @change="applyFilters">
        </label>
        <label class="activity-filter">
          <span>User</span>
          <select v-model="userFilter" @change="applyFilters">
            <option value="">All users</option>
            <option v-for="user in users" :key="user.id" :value="user.id">{{ user.name }}</option>
          </select>
        </label>
        <label class="activity-filter">
          <span>Role</span>
          <select v-model="roleFilter" @change="applyFilters">
            <option value="">All roles</option>
            <option value="administrator">Administrator</option>
            <option value="barangay_nurse">Barangay Nurse</option>
          </select>
        </label>
        <label class="activity-filter">
          <span>Activity type</span>
          <select v-model="typeFilter" @change="applyFilters">
            <option value="">All activity types</option>
            <option v-for="type in typeOptions" :key="type.value" :value="type.value">{{ type.label }}</option>
          </select>
        </label>
        <label class="activity-filter">
          <span>Module</span>
          <select v-model="moduleFilter" @change="applyFilters">
            <option value="">All modules</option>
            <option v-for="module in modules" :key="module" :value="module">{{ titleCase(module) }}</option>
          </select>
        </label>
        <button v-if="hasFilters" class="activity-clear" type="button" @click="clearFilters"><X :size="15" />Clear filters</button>
      </div>

      <div class="activity-results-bar">
        <span v-if="!activityLoaded && loading">Loading activity records…</span>
        <span v-else-if="!activityLoaded">Activity result count unavailable</span>
        <span v-else-if="loading && records.length">Updating results…</span>
        <span v-else>Showing <b>{{ resultStart }}–{{ resultEnd }}</b> of <b>{{ total.toLocaleString() }}</b> filtered results</span>
        <label>Rows per page
          <select v-model.number="pageSize" @change="changePageSize">
            <option :value="10">10</option>
            <option :value="25">25</option>
            <option :value="50">50</option>
            <option :value="100">100</option>
          </select>
        </label>
      </div>

      <div v-if="loading && !records.length" class="activity-state" role="status">
        <span class="activity-loader"></span><strong>Loading activity log…</strong>
      </div>
      <div v-else-if="!records.length && !error" class="activity-state">
        <span class="activity-empty-icon"><FileSearch :size="24" /></span>
        <strong>{{ hasFilters ? 'No matching activity' : 'No activity recorded yet' }}</strong>
        <span>{{ hasFilters ? 'Try adjusting the search or filters.' : 'System activity will appear here as it is recorded.' }}</span>
        <button v-if="hasFilters" type="button" @click="clearFilters">Clear filters</button>
      </div>
      <template v-else-if="records.length">
        <div class="activity-table-scroll">
          <table class="activity-table">
            <thead>
              <tr>
                <th>Date &amp; Time</th><th>User</th><th>Role</th><th>Activity</th><th>Module</th><th>Description</th><th>Actions</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="record in records" :key="record.id">
                <td><time :datetime="record.created_at">{{ formatDate(record.created_at) }}</time></td>
                <td><span class="activity-user"><UserRound :size="15" />{{ record.actor_name }}</span></td>
                <td><span class="activity-role">{{ titleCase(record.actor_role) }}</span></td>
                <td>
                  <span class="activity-badge" :class="record.activity_type">
                    <component :is="typeIcon(record.activity_type)" :size="13" />{{ actionLabel(record.action) }}
                  </span>
                </td>
                <td>{{ titleCase(record.module) }}</td>
                <td class="activity-description">{{ record.description || '—' }}</td>
                <td><button class="activity-view-button" type="button" @click="selectedRecord = record"><Eye :size="14" />View details</button></td>
              </tr>
            </tbody>
          </table>
        </div>
        <div class="activity-mobile-list">
          <article v-for="record in records" :key="record.id" class="activity-mobile-card">
            <header><span class="activity-badge" :class="record.activity_type"><component :is="typeIcon(record.activity_type)" :size="13" />{{ actionLabel(record.action) }}</span><time>{{ formatDate(record.created_at) }}</time></header>
            <div class="activity-mobile-user"><Users :size="16" /><b>{{ record.actor_name }}</b><span class="activity-role">{{ titleCase(record.actor_role) }}</span></div>
            <p>{{ record.description || 'No description provided.' }}</p>
            <footer><span>{{ titleCase(record.module) }}</span><button class="activity-view-button" type="button" @click="selectedRecord = record"><Eye :size="14" />View details</button></footer>
          </article>
        </div>
        <nav class="activity-pagination" aria-label="Activity log pages">
          <span>Page {{ page }} of {{ pageCount }}</span>
          <div>
            <button type="button" aria-label="Previous page" :disabled="page <= 1 || loading" @click="changePage(page - 1)"><ChevronLeft :size="16" />Previous</button>
            <button type="button" aria-label="Next page" :disabled="page >= pageCount || loading" @click="changePage(page + 1)">Next<ChevronRight :size="16" /></button>
          </div>
        </nav>
      </template>
    </section>

    <div v-if="selectedRecord" class="activity-modal-backdrop" @click.self="selectedRecord = null">
      <section class="activity-detail-panel" role="dialog" aria-modal="true" aria-labelledby="activity-detail-title">
        <header class="activity-detail-header">
          <div><p class="activity-eyebrow">AUDIT ENTRY #{{ selectedRecord.id }}</p><h3 id="activity-detail-title">Activity details</h3></div>
          <button type="button" aria-label="Close activity details" @click="selectedRecord = null"><X :size="19" /></button>
        </header>
        <div class="activity-detail-grid">
          <div><small>Actor</small><strong>{{ selectedRecord.actor_name }}</strong></div>
          <div><small>Role</small><strong>{{ titleCase(selectedRecord.actor_role) }}</strong></div>
          <div><small>Date &amp; time</small><strong><Clock3 :size="14" />{{ formatDate(selectedRecord.created_at) }}</strong></div>
          <div><small>Module</small><strong>{{ titleCase(selectedRecord.module) }}</strong></div>
          <div class="wide"><small>Activity</small><span class="activity-badge" :class="selectedRecord.activity_type"><component :is="typeIcon(selectedRecord.activity_type)" :size="13" />{{ actionLabel(selectedRecord.action) }}</span></div>
          <div v-if="selectedRecord.affected_name" class="wide"><small>Affected user</small><strong>{{ selectedRecord.affected_name }}<span v-if="selectedRecord.affected_role" class="activity-role">{{ titleCase(selectedRecord.affected_role) }}</span></strong></div>
          <div class="wide"><small>Description</small><p>{{ selectedRecord.description || 'No description provided.' }}</p></div>
        </div>
        <section v-if="selectedRecord.previous_value" class="activity-change">
          <h4>Previous values</h4><pre>{{ displayValue(selectedRecord.previous_value) }}</pre>
        </section>
        <section v-if="selectedRecord.new_value" class="activity-change">
          <h4>New values</h4><pre>{{ displayValue(selectedRecord.new_value) }}</pre>
        </section>
        <p v-if="!selectedRecord.previous_value && !selectedRecord.new_value" class="activity-no-change">No previous or new values were recorded for this entry.</p>
      </section>
    </div>
  </div>
</template>

<style scoped>
.activity-page{display:grid;gap:20px;min-width:0;color:#342b2d}
.activity-heading{display:flex;align-items:flex-start;justify-content:space-between;gap:16px}
.activity-eyebrow{margin:0 0 6px;color:#963846;font-size:10px;font-weight:800;letter-spacing:1.15px}
.activity-heading h2{margin:0;color:#38262b;font-size:26px;letter-spacing:-.6px}
.activity-subtitle{margin:7px 0 0;color:#66717c;font-size:13px;line-height:1.6}
.activity-refresh,.activity-view-button,.activity-clear,.activity-pagination button{display:inline-flex;align-items:center;justify-content:center;gap:7px;border:1px solid #e6dcda;border-radius:9px;background:#fff;color:#65313a;font:inherit;font-size:11px;font-weight:700;cursor:pointer}
.activity-refresh{min-height:40px;padding:0 13px}
.activity-refresh:hover,.activity-view-button:hover,.activity-pagination button:not(:disabled):hover{border-color:#c99591;background:#fff8f6}
.activity-refresh:disabled{opacity:.6;cursor:wait}
.spinning{animation:activity-spin .8s linear infinite}
.activity-summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:13px}
.activity-stat{display:flex;min-width:0;align-items:center;gap:12px;padding:17px;border:1px solid #e9e2df;border-radius:13px;background:#fff;box-shadow:0 5px 16px rgba(45,42,41,.035)}
.activity-stat-icon{display:grid;width:42px;height:42px;flex:none;place-items:center;border-radius:12px}
.activity-stat-icon.maroon{background:#f7e9eb;color:#913643}.activity-stat-icon.orange{background:#fff0e4;color:#bb662c}.activity-stat-icon.blue{background:#eaf1f8;color:#55799e}.activity-stat-icon.green{background:#eaf4ed;color:#508166}
.activity-stat-copy{display:grid;gap:5px;min-width:0}.activity-stat-copy small{color:#76808a;font-size:10px}.activity-stat-copy strong{color:#342b2d;font-size:22px;line-height:1}
.activity-workspace{overflow:hidden;border:1px solid #e8e1de;border-radius:15px;background:#fff;box-shadow:0 8px 26px rgba(48,38,39,.04)}
.activity-toolbar{display:flex;align-items:center;justify-content:space-between;gap:14px;padding:19px 21px 15px}
.activity-toolbar h3{margin:0;color:#38262b;font-size:16px}.activity-toolbar p{margin:4px 0 0;color:#7a838b;font-size:11px}.activity-total{padding:6px 10px;border-radius:20px;background:#f7eff0;color:#803340;font-size:10px;font-weight:700;white-space:nowrap}
.activity-filters{display:grid;grid-template-columns:minmax(210px,1.5fr) repeat(3,minmax(120px,1fr));gap:10px;padding:0 21px 16px;border-bottom:1px solid #eee8e5}
.activity-search,.activity-filter{display:flex;min-width:0;align-items:center;gap:8px;padding:0 10px;border:1px solid #e5dfdc;border-radius:8px;background:#fff;color:#8a7777}
.activity-search{min-height:38px}.activity-search input{width:100%;min-width:0;border:0;outline:0;background:transparent;color:#37343a;font:inherit;font-size:10px}.activity-search input::placeholder{color:#9aa0a5}
.activity-filter{display:grid;gap:3px;padding:5px 9px}.activity-filter span{color:#7d8388;font-size:8px;font-weight:700}.activity-filter input,.activity-filter select{width:100%;min-width:0;border:0;outline:0;background:transparent;color:#3e4449;font:inherit;font-size:10px}
.activity-clear{min-height:35px;justify-self:start;padding:0 10px;color:#923844}
.activity-results-bar{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 21px;color:#747d85;font-size:10px}
.activity-results-bar b{color:#3a4248}.activity-results-bar label{display:flex;align-items:center;gap:7px;white-space:nowrap}.activity-results-bar select{height:30px;padding:0 8px;border:1px solid #e4ddda;border-radius:7px;background:#fff;color:#45484d;font:inherit}
.activity-table-scroll{overflow:auto}.activity-table{width:100%;min-width:1090px;border-collapse:collapse;text-align:left}.activity-table th{padding:11px 12px;background:#fbf8f7;color:#746e70;font-size:9px;font-weight:800;white-space:nowrap}.activity-table th:first-child,.activity-table td:first-child{padding-left:21px}.activity-table th:last-child,.activity-table td:last-child{padding-right:21px}.activity-table td{padding:13px 12px;border-top:1px solid #f0ecea;color:#48515a;font-size:10px;vertical-align:middle}.activity-table tr:hover td{background:#fffdfc}
.activity-table time{color:#59646e;font-size:9px;white-space:nowrap}.activity-user{display:inline-flex;align-items:center;gap:6px;color:#3e3538;font-weight:700;white-space:nowrap}.activity-user svg{color:#9b6368}
.activity-role{display:inline-flex;align-items:center;padding:4px 7px;border-radius:20px;background:#f1f3f5;color:#68727b;font-size:8px;font-weight:700;white-space:nowrap}
.activity-badge{display:inline-flex;align-items:center;gap:5px;padding:5px 8px;border-radius:20px;background:#f1f3f5;color:#65717a;font-size:9px;font-weight:700;white-space:nowrap}
.activity-badge.created{background:#eaf4ed;color:#39734e}.activity-badge.updated{background:#eaf1f8;color:#456f98}.activity-badge.archived{background:#f4eeee;color:#84554c}.activity-badge.restored{background:#edf5ee;color:#4f805e}.activity-badge.login{background:#eaf1f8;color:#456f98}.activity-badge.logout{background:#f2eff4;color:#6c5a7b}.activity-badge.account_management{background:#fff1e2;color:#995b22}
.activity-description{max-width:230px;line-height:1.5}.activity-view-button{min-height:30px;padding:0 8px;font-size:9px;white-space:nowrap}
.activity-mobile-list{display:none}
.activity-pagination{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 21px;border-top:1px solid #eee8e5;color:#737d85;font-size:10px}
.activity-pagination>div{display:flex;gap:7px}.activity-pagination button{min-height:32px;padding:0 9px;font-size:10px}.activity-pagination button:disabled{opacity:.45;cursor:not-allowed}
.activity-state{display:grid;min-height:220px;justify-items:center;align-content:center;gap:9px;padding:25px;color:#75808a;text-align:center}.activity-state strong{color:#39434b;font-size:13px}.activity-state>span:not(.activity-loader):not(.activity-empty-icon){font-size:11px}.activity-empty-icon{display:grid;width:46px;height:46px;place-items:center;border-radius:50%;background:#f7edef;color:#963846}.activity-state button{margin-top:5px;border:0;background:transparent;color:#8f3543;font:inherit;font-size:10px;font-weight:700;cursor:pointer}
.activity-loader{width:24px;height:24px;border:2px solid #eadbdd;border-top-color:#963846;border-radius:50%;animation:activity-spin .8s linear infinite}
.activity-error{display:flex;align-items:center;gap:9px;padding:11px 13px;border:1px solid #efcfcd;border-radius:9px;background:#fff4f2;color:#943b42;font-size:11px}.activity-error span{flex:1}.activity-error button{border:0;background:transparent;color:inherit;font:inherit;font-weight:700;cursor:pointer}
.activity-modal-backdrop{position:fixed;z-index:1000;inset:0;display:grid;place-items:center;padding:20px;background:rgba(18,23,29,.58)}
.activity-detail-panel{width:min(620px,100%);max-height:min(86vh,800px);overflow:auto;padding:21px;border:1px solid #e4dcda;border-radius:16px;background:#fff;box-shadow:0 24px 70px rgba(0,0,0,.24)}
.activity-detail-header{display:flex;align-items:flex-start;justify-content:space-between;gap:14px;padding-bottom:15px;border-bottom:1px solid #eee8e5}.activity-detail-header h3{margin:0;color:#38262b;font-size:20px}.activity-detail-header>button{display:grid;width:34px;height:34px;place-items:center;border:1px solid #e5dfdc;border-radius:8px;background:#fff;color:#616b73;cursor:pointer}
.activity-detail-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:15px;padding:17px 0}.activity-detail-grid>div{display:grid;align-content:start;gap:6px;min-width:0}.activity-detail-grid .wide{grid-column:1/-1}.activity-detail-grid small{color:#7d858b;font-size:9px;font-weight:700;text-transform:uppercase;letter-spacing:.5px}.activity-detail-grid strong{display:flex;align-items:center;gap:7px;color:#3a4148;font-size:11px}.activity-detail-grid p{margin:0;color:#515b63;font-size:11px;line-height:1.6}
.activity-change{margin-top:12px;padding:12px;border:1px solid #e9e2df;border-radius:10px;background:#faf8f7}.activity-change h4{margin:0 0 8px;color:#4c3b3e;font-size:11px}.activity-change pre{max-height:210px;overflow:auto;margin:0;color:#56616a;font:10px/1.6 ui-monospace,SFMono-Regular,Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere}.activity-no-change{margin:6px 0 0;color:#7e878e;font-size:10px}
@keyframes activity-spin{to{transform:rotate(360deg)}}

:global(.app-shell.dark-mode .activity-page){color:#e5ebf2}
:global(.app-shell.dark-mode .activity-eyebrow){color:#f1a4a5}
:global(.app-shell.dark-mode .activity-heading h2),:global(.app-shell.dark-mode .activity-toolbar h3){color:#eef2f7}
:global(.app-shell.dark-mode .activity-subtitle),:global(.app-shell.dark-mode .activity-toolbar p){color:#a8b5c2}
:global(.app-shell.dark-mode .activity-stat),:global(.app-shell.dark-mode .activity-workspace){border-color:#354350;background:#18232d;box-shadow:0 8px 26px rgba(0,0,0,.12)}
:global(.app-shell.dark-mode .activity-stat-copy strong){color:#e7edf3}
:global(.app-shell.dark-mode .activity-stat-copy small),:global(.app-shell.dark-mode .activity-results-bar){color:#a8b5c2}
:global(.app-shell.dark-mode .activity-stat-icon.maroon){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .activity-stat-icon.orange){background:#382a20;color:#ffc18c}
:global(.app-shell.dark-mode .activity-stat-icon.blue){background:#202f40;color:#9ec3e8}
:global(.app-shell.dark-mode .activity-stat-icon.green){background:#20372d;color:#93d0a6}
:global(.app-shell.dark-mode .activity-total){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .activity-search),:global(.app-shell.dark-mode .activity-filter),:global(.app-shell.dark-mode .activity-refresh),:global(.app-shell.dark-mode .activity-view-button),:global(.app-shell.dark-mode .activity-clear),:global(.app-shell.dark-mode .activity-pagination button){border-color:#435363;background:#202e3a;color:#e3eaf0}
:global(.app-shell.dark-mode .activity-search input),:global(.app-shell.dark-mode .activity-filter input),:global(.app-shell.dark-mode .activity-filter select),:global(.app-shell.dark-mode .activity-results-bar select){color:#e3eaf0}
:global(.app-shell.dark-mode .activity-filter span),:global(.app-shell.dark-mode .activity-results-bar b){color:#b8c4cf}
:global(.app-shell.dark-mode .activity-results-bar select){border-color:#435363;background:#202e3a}
:global(.app-shell.dark-mode .activity-filters),:global(.app-shell.dark-mode .activity-pagination),:global(.app-shell.dark-mode .activity-detail-header){border-color:#354350}
:global(.app-shell.dark-mode .activity-table th){background:#202c37;color:#b8c4cf}
:global(.app-shell.dark-mode .activity-table td){border-color:#303e4b;color:#c2ced8}
:global(.app-shell.dark-mode .activity-table tr:hover td){background:#1d2934}
:global(.app-shell.dark-mode .activity-table time),:global(.app-shell.dark-mode .activity-user){color:#e0e7ed}
:global(.app-shell.dark-mode .activity-role){background:#2b3742;color:#c2ced8}
:global(.app-shell.dark-mode .activity-badge.created),:global(.app-shell.dark-mode .activity-badge.restored){background:#203d33;color:#93d4a7}
:global(.app-shell.dark-mode .activity-badge.updated),:global(.app-shell.dark-mode .activity-badge.login){background:#202f40;color:#9ec3e8}
:global(.app-shell.dark-mode .activity-badge.archived){background:#3a2b2b;color:#e0b3a9}
:global(.app-shell.dark-mode .activity-badge.logout){background:#332d3d;color:#c6b2df}
:global(.app-shell.dark-mode .activity-badge.account_management){background:#3a3023;color:#f2c27e}
:global(.app-shell.dark-mode .activity-state){color:#acb8c2}
:global(.app-shell.dark-mode .activity-state strong){color:#e5ebf2}
:global(.app-shell.dark-mode .activity-empty-icon){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .activity-error){border-color:#6e3239;background:#351c22;color:#ffb4b9}
:global(.app-shell.dark-mode .activity-detail-panel){border-color:#354350;background:#18232d}
:global(.app-shell.dark-mode .activity-detail-header h3){color:#eef2f7}
:global(.app-shell.dark-mode .activity-detail-header>button){border-color:#435363;background:#202e3a;color:#dbe5f0}
:global(.app-shell.dark-mode .activity-detail-grid small){color:#a8b5c2}
:global(.app-shell.dark-mode .activity-detail-grid strong),:global(.app-shell.dark-mode .activity-detail-grid p){color:#dce5ec}
:global(.app-shell.dark-mode .activity-change){border-color:#354350;background:#202c37}
:global(.app-shell.dark-mode .activity-change h4){color:#e3eaf0}
:global(.app-shell.dark-mode .activity-change pre),:global(.app-shell.dark-mode .activity-no-change){color:#b8c4cf}

@media(max-width:1100px){
  .activity-summary{grid-template-columns:repeat(2,minmax(0,1fr))}
  .activity-filters{grid-template-columns:repeat(3,minmax(0,1fr))}
  .activity-search{grid-column:1/-1}
}
@media(max-width:700px){
  .activity-page{gap:15px}
  .activity-heading{align-items:center}.activity-heading h2{font-size:23px}.activity-subtitle{max-width:420px;font-size:11px}
  .activity-refresh{min-height:36px;padding:0 10px;font-size:10px}
  .activity-summary{gap:9px}.activity-stat{gap:9px;padding:12px}.activity-stat-icon{width:36px;height:36px;border-radius:10px}.activity-stat-copy small{font-size:9px}.activity-stat-copy strong{font-size:19px}
  .activity-toolbar{padding:15px 14px 12px}.activity-toolbar h3{font-size:14px}.activity-toolbar p{font-size:10px}.activity-total{font-size:9px}
  .activity-filters{grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;padding:0 14px 13px}.activity-search{grid-column:1/-1}
  .activity-filter{min-height:45px}.activity-results-bar{padding:11px 14px;font-size:9px}
  .activity-table-scroll{display:none}.activity-mobile-list{display:grid;gap:9px;padding:0 10px 10px}
  .activity-mobile-card{display:grid;gap:10px;padding:13px;border:1px solid #eee7e4;border-radius:11px;background:#fff}
  .activity-mobile-card>header,.activity-mobile-card>footer{display:flex;align-items:center;justify-content:space-between;gap:8px}
  .activity-mobile-card>header time{color:#7a858e;font-size:9px;text-align:right}
  .activity-mobile-user{display:flex;align-items:center;gap:7px;color:#8d5960;font-size:10px}.activity-mobile-user b{color:#3e3538}
  .activity-mobile-card>p{margin:0;color:#65717a;font-size:10px;line-height:1.55}
  .activity-mobile-card>footer{padding-top:8px;border-top:1px solid #f0ecea;color:#7c858c;font-size:9px}
  :global(.app-shell.dark-mode .activity-mobile-card){border-color:#354350;background:#1c2934}
  :global(.app-shell.dark-mode .activity-mobile-user b){color:#e0e7ed}
  :global(.app-shell.dark-mode .activity-mobile-card>p),:global(.app-shell.dark-mode .activity-mobile-card>header time),:global(.app-shell.dark-mode .activity-mobile-card>footer){color:#b3c0ca}
  :global(.app-shell.dark-mode .activity-mobile-card>footer){border-color:#354350}
  .activity-pagination{padding:12px 14px}
}
@media(max-width:420px){
  .activity-heading{align-items:flex-start}.activity-heading h2{font-size:21px}.activity-subtitle{font-size:10px}
  .activity-summary{gap:7px}.activity-stat{padding:10px}.activity-stat-icon{width:32px;height:32px}.activity-stat-copy small{font-size:8px}.activity-stat-copy strong{font-size:17px}
  .activity-toolbar{align-items:flex-start}.activity-total{padding:5px 8px}
  .activity-filters{grid-template-columns:1fr}
  .activity-search{grid-column:auto}
  .activity-results-bar{align-items:flex-start;flex-direction:column}
  .activity-mobile-card>header{align-items:flex-start;flex-direction:column}
  .activity-mobile-user{flex-wrap:wrap}
  .activity-detail-panel{padding:16px}.activity-detail-grid{grid-template-columns:1fr}.activity-detail-grid .wide{grid-column:auto}
}
@media(prefers-reduced-motion:reduce){.spinning,.activity-loader{animation:none}}
</style>
