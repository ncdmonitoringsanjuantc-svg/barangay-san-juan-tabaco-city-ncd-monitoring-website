<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { Activity, ArrowUpRight, BarChart3, CalendarDays, HeartPulse, House, MapPinned, Users } from 'lucide-vue-next'
import { useRouter } from 'vue-router'
import { canAccessRolePath } from '../roleAccess'
import { fetchHealthDashboardSummary, type HealthDashboardSummary } from '../services/healthDashboard'
import { subscribeToHealthChanges } from '../services/healthRealtime'
import { useAuthStore } from '../stores/auth'
import './health-analytics.css'

const auth = useAuthStore()
const router = useRouter()
const date = new Intl.DateTimeFormat('en-PH', { weekday: 'long', month: 'long', day: 'numeric', year: 'numeric' }).format(new Date())
const summary = ref<HealthDashboardSummary | null>(null)
const loading = ref(true)
const error = ref('')
const roleTitles = {
  administrator: 'Health Administrator',
  barangay_nurse: 'Barangay Nurse',
}
const greeting = computed(() => roleTitles[auth.profile.role])
const countText = (value: number | null) => value === null ? 'Suppressed' : value.toLocaleString()

const categoryColors: Record<string, string> = {
  Hypertension: '#a82b3a',
  Diabetes: '#ef6a25',
  Cardiovascular: '#bd9324',
  'Other NCD': '#687385',
}
const highestCategory = computed(() => {
  const categories = summary.value?.diseaseDistribution.filter(item => (item.value ?? 0) > 0) ?? []
  if (!categories.length) return { label: 'No cases', count: 0 }
  const count = Math.max(...categories.map(item => item.value ?? 0))
  const labels = categories.filter(item => item.value === count).map(item => item.label)
  return { label: labels.join(' / '), count }
})
const stats = computed(() => {
  const data = summary.value
  if (!data) return []
  return [
    { label: 'Total authorized households', value: data.registeredHouseholds, detail: 'Map points and unique household records', icon: House, tone: 'red', textValue: false },
    { label: 'Total NCD records', value: data.totalNcdRecords, detail: 'All non-archived NCD records', icon: HeartPulse, tone: 'orange', textValue: false },
    { label: 'Households with linked NCD records', value: data.householdsWithLinkedNcdRecords, detail: 'Distinct household references', icon: Users, tone: 'green', textValue: false },
    { label: 'Highest NCD case category', value: highestCategory.value.label, detail: highestCategory.value.count ? `${countText(highestCategory.value.count)} records` : 'No NCD records recorded', icon: BarChart3, tone: 'yellow', textValue: true },
  ]
})

const visibleActions = computed(() => [
  { label: 'Explore map', path: '/app/health-map', icon: MapPinned },
  ...(auth.profile.role === 'barangay_nurse'
    ? [
      { label: 'Add NCD record', path: '/app/ncd-records', icon: HeartPulse },
    ]
    : []),
].filter(action => canAccessRolePath(auth.profile.role, action.path)))

const percentage = (value: number | null, total: number) => total > 0 ? Math.round((value ?? 0) / total * 100) : 0
const diseaseTotal = computed(() => summary.value?.diseaseDistribution.reduce((total, item) => total + (item.value ?? 0), 0) ?? 0)
const ageTotal = computed(() => summary.value?.ageDistribution.reduce((total, item) => total + (item.value ?? 0), 0) ?? 0)
const ageMaximum = computed(() => Math.max(1, ...(summary.value?.ageDistribution.map(item => item.value ?? 0) ?? [])))
const purokTotal = computed(() => summary.value?.purokDistribution.reduce((total, item) => total + (item.value ?? 0), 0) ?? 0)
const topPurok = computed(() => {
  const values = summary.value?.purokDistribution ?? []
  return values.reduce((highest, item) => (item.value ?? 0) > (highest?.value ?? 0) ? item : highest, null as (typeof values)[number] | null)
})
const highestPurokCount = computed(() => (topPurok.value?.value ?? 0) > 0 ? topPurok.value?.value ?? 0 : 0)
const pieBackground = computed(() => {
  const data = summary.value?.diseaseDistribution ?? []
  if (!diseaseTotal.value)   return 'conic-gradient(var(--health-track) 0 100%)'
  let position = 0
  const segments = data.map(item => {
    const start = position
    position += (item.value ?? 0) / diseaseTotal.value * 100
    return `${categoryColors[item.label] ?? '#687385'} ${start}% ${position}%`
  })
  if (position < 100) segments.push(`var(--health-track) ${position}% 100%`)
  return `conic-gradient(${segments.join(', ')})`
})
const maintenanceRankings = computed(() => summary.value?.maintenanceDistribution.slice(0, 5) ?? [])
const maintenanceMaximum = computed(() => Math.max(1, ...maintenanceRankings.value.map(item => item.value ?? 0)))

async function loadSummary() {
  loading.value = true
  error.value = ''
  try {
    summary.value = await fetchHealthDashboardSummary()
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load authorized health statistics.'
  } finally {
    loading.value = false
  }
}

let realtimeTimer = 0
let unsubscribe: (() => void) | null = null
onMounted(() => {
  void loadSummary()
  unsubscribe = subscribeToHealthChanges(() => {
    window.clearTimeout(realtimeTimer)
    realtimeTimer = window.setTimeout(loadSummary, 200)
  })
})
onBeforeUnmount(() => {
  window.clearTimeout(realtimeTimer)
  unsubscribe?.()
})
</script>

<template>
  <div class="dashboard health-analytics">
    <section class="welcome-panel">
      <div class="dashboard-welcome-copy">
        <p class="eyebrow">AUTHORIZED HEALTH OVERVIEW</p>
        <h2>Welcome, {{ greeting }}</h2>
        <p class="dashboard-welcome-meta">
          <span><CalendarDays :size="15" />{{ date }}</span>
          <span><MapPinned :size="15" />Barangay San Juan, Tabaco City</span>
        </p>
      </div>
      <div v-if="visibleActions.length" class="dashboard-quick-area">
        <span class="dashboard-quick-label">Quick access</span>
        <div class="quick-actions">
          <button v-for="action in visibleActions" :key="action.path" :class="{ bright: action.path === '/app/ncd-records' }" @click="router.push(action.path)">
            <component :is="action.icon" :size="17" />{{ action.label }}
          </button>
        </div>
      </div>
    </section>

    <p v-if="error" class="error-message dashboard-message" role="alert">{{ error }}</p>
    <div v-else-if="loading" class="health-loading" role="status"><span></span>Loading authorized health insights…</div>
    <template v-else-if="summary">
      <section class="health-summary-grid" aria-label="Health overview statistics">
        <article v-for="stat in stats" :key="stat.label" class="health-summary-card" :class="stat.tone">
          <div class="health-summary-icon"><component :is="stat.icon" :size="20" /></div>
          <div class="health-summary-content">
            <span>{{ stat.label }}</span>
            <strong :class="{ 'text-stat': stat.textValue }">
              {{ stat.textValue ? stat.value : countText(typeof stat.value === 'number' ? stat.value : null) }}
            </strong>
            <small>{{ stat.detail }}</small>
          </div>
        </article>
      </section>

      <section class="health-panel geographic-panel">
        <header class="health-panel-heading">
          <div>
            <p class="eyebrow">AUTHORIZED GEOGRAPHIC SUMMARY</p>
            <h3>NCD records by Purok</h3>
            <p>Case counts and share among records with a Purok value.</p>
          </div>
          <div v-if="highestPurokCount" class="health-highlight">
            <span>Highest</span><strong>{{ topPurok?.label }}</strong><b>{{ countText(highestPurokCount) }} records</b>
          </div>
        </header>
        <div class="health-bar-list" role="list" aria-label="NCD records per Purok">
          <div
            v-for="purok in summary.purokDistribution"
            :key="purok.label"
            class="health-bar-row"
            :class="{ leader: highestPurokCount > 0 && purok.value === highestPurokCount }"
            :title="`${purok.label}: ${countText(purok.value)} NCD records (${percentage(purok.value, purokTotal)}%)`"
          >
            <span class="health-bar-label">{{ purok.label }}</span>
            <div class="health-bar-track"><span :style="{ width: `${percentage(purok.value, purokTotal)}%` }"></span></div>
            <strong>{{ countText(purok.value) }}</strong>
            <small>{{ percentage(purok.value, purokTotal) }}%</small>
          </div>
        </div>
        <p v-if="!purokTotal" class="health-empty compact">No NCD records are available for this period.</p>
      </section>

      <section class="health-chart-grid">
        <article class="health-panel">
          <header class="health-panel-heading">
            <div><p class="eyebrow">AGE PROFILE</p><h3>NCD records by age group</h3><p>Age is calculated from each patient's birthdate.</p></div>
          </header>
          <div v-if="ageTotal" class="age-column-chart" role="list" aria-label="NCD records by age group">
            <div
              v-for="group in summary.ageDistribution"
              :key="group.label"
              class="age-column"
              role="listitem"
              :aria-label="`${group.label}: ${countText(group.value)} NCD records, ${group.value === null ? 'share suppressed' : `${percentage(group.value, ageTotal)}% of records`}`"
              :title="`${group.label}: ${countText(group.value)} records`"
            >
              <span class="age-column-value">{{ group.value === null ? '—' : countText(group.value) }}</span>
              <div class="age-column-track" aria-hidden="true">
                <span :class="{ unknown: group.label === 'Unknown', empty: !group.value }" :style="{ height: `${percentage(group.value, ageMaximum)}%` }"></span>
              </div>
              <span class="age-column-label">{{ group.label }}</span>
              <span class="age-column-share">{{ group.value === null ? '—' : `${percentage(group.value, ageTotal)}%` }}</span>
            </div>
          </div>
          <p v-else class="health-empty">No NCD records are available for age analysis.</p>
        </article>

        <article class="health-panel">
          <header class="health-panel-heading">
            <div><p class="eyebrow">CASE DISTRIBUTION</p><h3>NCD records by category</h3><p>Distribution of non-archived NCD records.</p></div>
          </header>
          <div v-if="diseaseTotal" class="health-donut-layout">
            <div class="health-donut" :style="{ background: pieBackground }" role="img" :aria-label="`${countText(diseaseTotal)} NCD records by category`">
              <div><strong>{{ countText(diseaseTotal) }}</strong><span>NCD records</span></div>
            </div>
            <div class="health-chart-legend">
              <div v-for="category in summary.diseaseDistribution" :key="category.label" :title="`${category.label}: ${countText(category.value)} cases`">
                <i :style="{ background: categoryColors[category.label] ?? '#687385' }"></i>
                <span>{{ category.label }}</span>
                <b>{{ countText(category.value) }}</b>
                <small>{{ percentage(category.value, diseaseTotal) }}%</small>
              </div>
            </div>
          </div>
          <p v-else class="health-empty">No NCD records to display.</p>
        </article>

        <article class="health-panel">
          <header class="health-panel-heading">
            <div><p class="eyebrow">TREATMENT OVERVIEW</p><h3>Top 5 maintenance medications</h3><p>Ranked by active records; strengths and combination order are normalized.</p></div>
          </header>
          <ol v-if="maintenanceRankings.length" class="health-ranked-list">
            <li
              v-for="(entry, index) in maintenanceRankings"
              :key="entry.label"
              :class="`rank-${index + 1}`"
              :title="`${entry.label}: ${countText(entry.value)} records`"
            >
              <span class="health-rank">{{ String(index + 1).padStart(2, '0') }}</span>
              <div class="health-rank-content">
                <div class="health-rank-heading">
                  <b>{{ entry.label }}</b>
                  <span v-if="index === 0" class="health-rank-leader">Most common</span>
                </div>
                <span class="health-rank-track"><i :style="{ width: `${(entry.value ?? 0) / maintenanceMaximum * 100}%` }"></i></span>
              </div>
              <div class="health-rank-count"><strong>{{ countText(entry.value) }}</strong><small>records</small></div>
            </li>
          </ol>
          <p v-else class="health-empty">No maintenance entries are available.</p>
        </article>
      </section>
    </template>
    <p v-else class="health-empty">Health statistics are currently unavailable.</p>
  </div>
</template>

<style scoped>
.dashboard-message{margin:16px 0}
.dashboard .welcome-panel{position:relative;display:flex;align-items:center;justify-content:space-between;gap:24px;min-height:148px;margin-bottom:20px;padding:25px 28px;overflow:hidden;border:1px solid #efdfd4;border-radius:18px;background:linear-gradient(115deg,#fff 0%,#fff8f3 58%,#fbf1e9 100%);box-shadow:0 10px 28px rgba(97,50,24,.07)}
.dashboard .welcome-panel:before{position:absolute;inset:0 auto 0 0;width:5px;background:linear-gradient(180deg,#762c3b,#c46739);content:""}
.dashboard-welcome-copy,.dashboard-quick-area{position:relative;z-index:1}
.dashboard .welcome-panel .eyebrow{margin:0 0 7px;color:#a7441c;font-size:9px;font-weight:700;letter-spacing:1.2px}
.dashboard .welcome-panel h2{margin:0;color:#1f3444;font-size:25px;font-weight:700;line-height:1.25}
.dashboard-welcome-meta{display:flex;flex-wrap:wrap;gap:8px 18px;margin:12px 0 0!important;color:#647485!important;font-size:11px!important;line-height:1.5}
.dashboard-welcome-meta span{display:inline-flex;align-items:center;gap:6px}
.dashboard-welcome-meta svg{color:#a43b43}
.dashboard-quick-area{display:grid;justify-items:end;gap:8px;max-width:48%}
.dashboard-quick-label{color:#718191;font-size:9px;font-weight:700;letter-spacing:.8px;text-transform:uppercase}
.dashboard .quick-actions{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:8px}
.dashboard .quick-actions button{height:39px;padding:0 12px;border:1px solid #e8dad0;border-radius:9px;background:#fff;color:#4f3d34;font-size:10px;font-weight:600;box-shadow:0 2px 6px rgba(75,41,24,.05);transition:transform .15s ease,background-color .15s ease,border-color .15s ease}
.dashboard .quick-actions button:hover{transform:translateY(-1px);border-color:#dec8b8;background:#fdf7f3}
.dashboard .quick-actions button.bright{border-color:#762c3b;background:#762c3b;color:#fff;box-shadow:0 4px 11px rgba(118,44,59,.2)}
.dashboard .quick-actions button.bright:hover{border-color:#5e202e;background:#5e202e}
.dashboard .health-summary-grid{grid-template-columns:repeat(4,minmax(0,1fr));gap:14px;margin:20px 0}
.dashboard .health-summary-card{position:relative;min-height:148px;padding:18px 16px 16px;border-top:3px solid var(--dashboard-tone,#4b8d91);border-radius:18px;background:#fff;box-shadow:0 6px 20px rgba(31,53,70,.045);transition:transform .16s ease,box-shadow .16s ease}
.dashboard .health-summary-card:hover{transform:translateY(-2px);box-shadow:0 10px 24px rgba(31,53,70,.09)}
.dashboard .health-summary-card.red{--dashboard-tone:#b84b52;--dashboard-soft:#fbecee}
.dashboard .health-summary-card.orange{--dashboard-tone:#c76a37;--dashboard-soft:#fff0e7}
.dashboard .health-summary-card.blue{--dashboard-tone:#467fa7;--dashboard-soft:#eaf2fa}
.dashboard .health-summary-card.green{--dashboard-tone:#348174;--dashboard-soft:#e8f4f1}
.dashboard .health-summary-card.yellow{--dashboard-tone:#a88121;--dashboard-soft:#faf3df}
.dashboard .health-summary-icon{background:var(--dashboard-soft);color:var(--dashboard-tone)}
.dashboard .health-summary-content>span{color:#596b7b;font-size:10px}
.dashboard .health-summary-content strong{color:#1f3444;font-size:25px;font-variant-numeric:tabular-nums}
.dashboard .health-summary-content strong.text-stat{font-size:16px}
.dashboard .health-summary-content small{color:#7b8996;font-size:9px}
.dashboard .health-panel{padding:21px;border-color:#e1e9ed;border-radius:16px;background:#fff;box-shadow:0 7px 22px rgba(31,53,70,.045)}
.dashboard .health-panel-heading{margin-bottom:18px}
.dashboard .health-panel-heading .eyebrow{color:#718291}
.dashboard .health-panel-heading h3{color:#203748;font-size:15px}
.dashboard .health-panel-heading p:not(.eyebrow){color:#71808d}
.dashboard .geographic-panel .health-bar-track>span{background:linear-gradient(90deg,#d07b55,#762c3b)}
.dashboard .geographic-panel .health-bar-row.leader .health-bar-track>span{background:linear-gradient(90deg,#b85632,#5e202e)}
.dashboard .health-highlight{border-color:#eddfd1;background:#fbf3eb;text-align:right}
.dashboard .health-highlight span{color:#98613d}
.dashboard .health-highlight strong{color:#7d3e1e}
.dashboard .health-highlight b{color:#806957}
.dashboard .health-ranked-list{gap:4px}
.dashboard .health-ranked-list li{grid-template-columns:34px minmax(0,1fr) 64px;gap:12px;min-height:62px;padding:8px 9px;border:0;border-bottom:1px solid #e8edf0;border-radius:9px;transition:background .15s ease}
.dashboard .health-ranked-list li:hover{background:#f8fafb}
.dashboard .health-ranked-list li.rank-1{background:linear-gradient(100deg,#fff9e9 0%,#fffdfa 72%)}
.dashboard .health-rank{display:grid;width:29px;height:29px;place-items:center;border:1px solid #e4e9ec;border-radius:9px;background:#f4f6f7;color:#788693;font-size:10px;font-weight:700;font-variant-numeric:tabular-nums}
.dashboard .health-ranked-list li.rank-1 .health-rank{border-color:#ead59b;background:#fff0c2;color:#8b6817}
.dashboard .health-ranked-list li.rank-2 .health-rank{border-color:#dbe0e4;background:#edf0f2;color:#596a77}
.dashboard .health-ranked-list li.rank-3 .health-rank{border-color:#ead4c6;background:#f7e8dc;color:#966044}
.dashboard .health-rank-content{gap:8px}
.dashboard .health-rank-heading{display:flex;min-width:0;align-items:center;justify-content:space-between;gap:8px}
.dashboard .health-rank-content .health-rank-heading>b{overflow:hidden;color:#263c4b;font-size:11px;font-weight:650;text-overflow:ellipsis;white-space:nowrap}
.dashboard .health-rank-leader{flex:none;padding:3px 6px;border-radius:20px;background:#fff0c2;color:#866313;font-size:8px;font-weight:700;letter-spacing:.25px;text-transform:uppercase}
.dashboard .health-rank-content .health-rank-track{height:6px;overflow:hidden;border-radius:9px;background:#eaf0f3}
.dashboard .health-rank-content i{background:linear-gradient(90deg,#9cbfd1,#467b9e);transition:width .35s ease}
.dashboard .health-ranked-list li.rank-1 .health-rank-content i{background:linear-gradient(90deg,#c2943c,#8b6817)}
.dashboard .health-rank-count{display:grid;justify-items:end;gap:2px}
.dashboard .health-rank-count>strong{color:#263c4b;font-size:14px;font-variant-numeric:tabular-nums}
.dashboard .health-rank-count>small{color:#83909b;font-size:8px}
.dashboard .health-bar-track{background:#edf2f4}
.dashboard .health-empty{color:#758492}
@media(max-width:900px){.dashboard .welcome-panel{align-items:flex-start;flex-direction:column}.dashboard-quick-area{justify-items:start;max-width:none;width:100%}.dashboard .quick-actions{justify-content:flex-start}.dashboard .quick-actions button:not(.bright){display:inline-flex}}
@media(max-width:1100px){.dashboard .health-summary-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:600px){.dashboard .welcome-panel{gap:18px;padding:22px 18px}.dashboard .welcome-panel h2{font-size:21px}.dashboard .health-panel{padding:16px}.dashboard .health-summary-grid{gap:10px}}
@media(max-width:390px){.dashboard .health-summary-grid{grid-template-columns:1fr}}
:global(.app-shell.dark-mode .dashboard .welcome-panel){border-color:#4a3b36;background:linear-gradient(115deg,#182533 0%,#262732 58%,#38272a 100%);box-shadow:0 10px 28px rgba(0,0,0,.18)}
:global(.app-shell.dark-mode .dashboard .welcome-panel .eyebrow){color:#ffb875}
:global(.app-shell.dark-mode .dashboard .welcome-panel h2){color:#eef4f8}
:global(.app-shell.dark-mode .dashboard-welcome-meta){color:#b3c2cf!important}
:global(.app-shell.dark-mode .dashboard-welcome-meta svg){color:#f1a06e}
:global(.app-shell.dark-mode .dashboard-quick-label){color:#a7bac8}
:global(.app-shell.dark-mode .dashboard .quick-actions button){border-color:#3a5265;background:#24384a;color:#dce7ef;box-shadow:none}
:global(.app-shell.dark-mode .dashboard .quick-actions button:hover){border-color:#557286;background:#2c455a}
:global(.app-shell.dark-mode .dashboard .quick-actions button.bright){border-color:#a53a45;background:#96323e;color:#fff}
:global(.app-shell.dark-mode .dashboard .quick-actions button.bright:hover){border-color:#b84552;background:#ab3c49}
:global(.app-shell.dark-mode .dashboard .health-summary-card){border-color:#2c3948;border-top-color:var(--dashboard-tone);background:#151e28;box-shadow:0 6px 20px rgba(0,0,0,.15)}
:global(.app-shell.dark-mode .dashboard .health-summary-card.red){--dashboard-tone:#ff9698;--dashboard-soft:#3a2226}
:global(.app-shell.dark-mode .dashboard .health-summary-card.orange){--dashboard-tone:#ffb879;--dashboard-soft:#3a2a20}
:global(.app-shell.dark-mode .dashboard .health-summary-card.blue){--dashboard-tone:#a9ceff;--dashboard-soft:#1f3145}
:global(.app-shell.dark-mode .dashboard .health-summary-card.green){--dashboard-tone:#93e5ad;--dashboard-soft:#1e3528}
:global(.app-shell.dark-mode .dashboard .health-summary-card.yellow){--dashboard-tone:#f1ce6b;--dashboard-soft:#3e351c}
:global(.app-shell.dark-mode .dashboard .health-summary-content>span){color:#b7c5d2}
:global(.app-shell.dark-mode .dashboard .health-summary-content strong){color:#eef3f8}
:global(.app-shell.dark-mode .dashboard .health-summary-content small){color:#a4b0bf}
:global(.app-shell.dark-mode .dashboard .health-panel){border-color:#2c3948;background:#151e28;box-shadow:0 7px 22px rgba(0,0,0,.16)}
:global(.app-shell.dark-mode .dashboard .health-panel-heading .eyebrow){color:#9cafc4}
:global(.app-shell.dark-mode .dashboard .health-panel-heading h3){color:#e5ebf2}
:global(.app-shell.dark-mode .dashboard .health-panel-heading p:not(.eyebrow)){color:#a4b0bf}
:global(.app-shell.dark-mode .dashboard .health-highlight){border-color:#674a37;background:#34281f}
:global(.app-shell.dark-mode .dashboard .health-highlight span){color:#ffc17b}
:global(.app-shell.dark-mode .dashboard .health-highlight strong){color:#ffe0bb}
:global(.app-shell.dark-mode .dashboard .health-highlight b){color:#e5c4a4}
:global(.app-shell.dark-mode .dashboard .health-bar-label),
:global(.app-shell.dark-mode .dashboard .health-bar-row>strong),
:global(.app-shell.dark-mode .dashboard .health-chart-legend span),
:global(.app-shell.dark-mode .dashboard .health-chart-legend b),
:global(.app-shell.dark-mode .dashboard .health-rank-heading>b),
:global(.app-shell.dark-mode .dashboard .health-rank-count>strong){color:#dce4ed}
:global(.app-shell.dark-mode .dashboard .health-bar-track),
:global(.app-shell.dark-mode .dashboard .health-rank-content .health-rank-track){background:#293746}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li){border-color:#2c3948}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li:hover){background:#1b2835}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li.rank-1){background:linear-gradient(100deg,#342e1c 0%,#1d2833 82%)}
:global(.app-shell.dark-mode .dashboard .health-rank){border-color:#435363;background:#202e3a;color:#c4cfda}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li.rank-1 .health-rank){border-color:#786236;background:#493b20;color:#f1ce6b}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li.rank-2 .health-rank){border-color:#46515c;background:#303b46;color:#d4dde5}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li.rank-3 .health-rank){border-color:#62483a;background:#3c2d27;color:#e3b18d}
:global(.app-shell.dark-mode .dashboard .health-rank-leader){background:#493b20;color:#f1ce6b}
:global(.app-shell.dark-mode .dashboard .health-rank-count>small){color:#a4b0bf}
:global(.app-shell.dark-mode .dashboard .health-ranked-list li.rank-1 .health-rank-content i){background:linear-gradient(90deg,#d2b45e,#967a31)}
:global(.app-shell.dark-mode .dashboard .health-empty){color:#a4b0bf}
:global(.app-shell.dark-mode .dashboard .health-donut>div){background:#151e28}
</style>
