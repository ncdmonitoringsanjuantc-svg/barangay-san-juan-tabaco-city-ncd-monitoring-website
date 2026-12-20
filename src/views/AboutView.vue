<script setup lang="ts">
import { computed, ref } from 'vue'
import type { Component } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import {
  Activity, ArrowRight, BookOpen, Check, ClipboardList,
  HeartPulse, House, Layers, MapPin, MapPinned, ShieldCheck,
  Stethoscope, Users,
} from 'lucide-vue-next'
import { usePublicAreaMap } from '../composables/usePublicAreaMap'
import {
  projectDevelopers,
  projectGeneralObjective,
  projectMission,
  projectProponent,
  projectSpecificObjectives,
  projectVision,
} from '../content/projectInfo'

interface AboutCard {
  title: string
  description: string
  icon: Component
  accent: string
}

const purposeCards: AboutCard[] = [
  {
    title: 'Centralized health records',
    description: 'Organize household references and NCD information in one permission-protected system.',
    icon: ClipboardList,
    accent: 'maroon',
  },
  {
    title: 'Geographic health mapping',
    description: 'Understand how recorded cases are distributed across authorized household locations and Puroks.',
    icon: MapPinned,
    accent: 'orange',
  },
  {
    title: 'Community health monitoring',
    description: 'Support ongoing record review and follow-up with information available to authorized personnel.',
    icon: HeartPulse,
    accent: 'red',
  },
  {
    title: 'Useful health summaries',
    description: 'See community-level totals and distributions that can inform local health planning.',
    icon: Activity,
    accent: 'gold',
  },
  {
    title: 'More organized workflows',
    description: 'Keep digital records structured and easier to review than scattered manual information.',
    icon: Layers,
    accent: 'green',
  },
]

const systemFeatures: AboutCard[] = [
  {
    title: 'Dashboard & analytics',
    description: 'Provides household totals and NCD summaries for disease, age-group, Purok, and maintenance distributions.',
    icon: Activity,
    accent: 'maroon',
  },
  {
    title: 'Community health map',
    description: 'Displays the QGIS barangay boundary and roads with authorized household markers when configured.',
    icon: MapPinned,
    accent: 'orange',
  },
  {
    title: 'Household management',
    description: 'Keeps household references available to authorized workflows and links them with geographic context.',
    icon: House,
    accent: 'green',
  },
  {
    title: 'NCD records',
    description: 'Supports authorized record entry, review, filtering, follow-up, and spreadsheet export.',
    icon: ClipboardList,
    accent: 'red',
  },
  {
    title: 'NCD Information Center',
    description: 'Offers searchable disease and health-topic articles with prevention and care information.',
    icon: BookOpen,
    accent: 'gold',
  },
  {
    title: 'Account administration',
    description: 'Allows administrators to manage authorized accounts and system roles.',
    icon: Users,
    accent: 'green',
  },
]

const puroks = ['Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6']
const route = useRoute()
const isAppView = computed(() => route.path.startsWith('/app/'))
const healthMapPath = '/app/health-map'
const ncdInformationPath = computed(() => isAppView.value ? '/app/ncd-information' : '/ncd-information')
const accessPath = computed(() => isAppView.value ? '/app' : '/login')
const mapElement = ref<HTMLElement | null>(null)
const { loading: mapLoading, error: mapError } = usePublicAreaMap(mapElement)
</script>

<template>
  <main class="about-page" :class="{ 'about-page-public': !isAppView }">
    <section class="about-hero">
      <div class="about-hero-copy">
        <p class="about-eyebrow"><span></span>BARANGAY SAN JUAN · TABACO CITY</p>
        <h1>Health data,<br><em>mapped for community care.</em></h1>
        <p class="about-hero-subtitle">The Barangay San Juan NCD Monitoring and Health Mapping System brings health records and geographic context together for authorized community health work.</p>
        <p class="about-hero-description">A focused digital platform for organizing non-communicable disease information, seeing local patterns, and supporting more informed health planning.</p>
        <div class="about-hero-actions">
          <RouterLink class="about-primary-link" :to="ncdInformationPath">Explore health information <ArrowRight :size="16" /></RouterLink>
          <RouterLink class="about-secondary-link" :to="healthMapPath">View community map <MapPin :size="16" /></RouterLink>
        </div>
        <div class="about-hero-trust"><ShieldCheck :size="16" /><span>Purpose-built for authorized community health personnel</span></div>
      </div>
      <div class="about-hero-art" aria-hidden="true">
        <div class="about-art-grid"></div>
        <div class="about-art-ring ring-large"></div>
        <div class="about-art-ring ring-small"></div>
        <div class="about-art-map"><MapPinned :size="70" stroke-width="1.25" /></div>
        <div class="about-art-pulse"><HeartPulse :size="40" stroke-width="1.5" /></div>
        <div class="about-art-node node-one"><House :size="18" /></div>
        <div class="about-art-node node-two"><Activity :size="18" /></div>
        <div class="about-art-label"><span class="about-label-dot"></span><span><b>Community health, in context</b><small>Records · Geography · Insight</small></span></div>
        <span class="about-art-pin"><MapPin :size="23" fill="currentColor" /></span>
        <div class="about-art-orbit"><span></span><span></span><span></span></div>
      </div>
      <div class="about-hero-bottom" aria-hidden="true">
        <span>HEALTH INFORMATION</span><i></i><span>GEOGRAPHIC CONTEXT</span><i></i><span>COMMUNITY PLANNING</span>
      </div>
    </section>

    <section class="about-intro about-section" id="about-system">
      <div class="about-overview-heading">
        <p class="about-eyebrow"><span></span>01 / THE PLATFORM</p>
        <span class="about-overview-stamp">BARANGAY SAN JUAN<br>HEALTH &amp; GIS</span>
      </div>
      <div class="about-intro-layout">
        <div class="about-intro-copy">
          <h2>One view of community health.<br><em>Grounded in place.</em></h2>
          <p>The Barangay San Juan NCD Monitoring and Health Mapping System is a web-based platform designed to support the monitoring, management, and geographic visualization of Non-Communicable Diseases (NCDs) within Barangay San Juan, Tabaco City, Albay.</p>
          <p>The system integrates household information, NCD records, geographic mapping, and data analytics into a centralized platform. It enables authorized barangay health personnel to maintain health records, visualize household locations, monitor disease distribution, and generate meaningful information that supports community health monitoring.</p>
          <p>By connecting GIS with digital health records, the platform helps organize and interpret community-level NCD information while keeping sensitive household details within protected, role-based access.</p>
          <RouterLink class="about-inline-link" :to="ncdInformationPath">Discover the health information center <ArrowRight :size="15" /></RouterLink>
        </div>
        <aside class="about-intro-visual" aria-label="How the system connects health information and geography">
          <div class="about-preview-toolbar">
            <span class="about-window-dots"><i></i><i></i><i></i></span>
            <span>COMMUNITY HEALTH WORKFLOW</span>
            <span class="about-preview-lock"><ShieldCheck :size="13" /> PROTECTED</span>
          </div>
          <div class="about-preview-title"><small>FROM RECORDS TO LOCAL CONTEXT</small><b>Information with a place in the picture.</b></div>
          <div class="about-visual-flow">
            <div class="about-flow-node"><span class="about-flow-icon maroon"><House :size="21" /></span><b>Households</b><small>Organized references</small></div>
            <span class="about-flow-line"><ArrowRight :size="17" /></span>
            <div class="about-flow-node"><span class="about-flow-icon orange"><HeartPulse :size="21" /></span><b>NCD records</b><small>Authorized monitoring</small></div>
            <span class="about-flow-line"><ArrowRight :size="17" /></span>
            <div class="about-flow-node"><span class="about-flow-icon green"><MapPinned :size="21" /></span><b>GIS context</b><small>Patterns by place</small></div>
          </div>
          <div class="about-preview-track"><span></span><span></span><span></span></div>
          <div class="about-visual-foot"><ShieldCheck :size="16" /><span>Role-based access keeps sensitive health details protected.</span></div>
        </aside>
      </div>
    </section>

    <section class="about-purpose about-section" id="purpose">
      <div class="about-purpose-statement">
        <p class="about-eyebrow"><span></span>02 / WHY IT MATTERS</p>
        <h2>Good community care starts with <em>clearer information.</em></h2>
        <p>Non-Communicable Diseases call for continuous monitoring and thoughtful follow-up. This system brings records, place, and useful summaries into one organized view for authorized local health personnel.</p>
        <div class="about-purpose-quote"><span>“</span><p>Make health information easier to organize, understand, and put to work for the community.</p></div>
        <div class="about-purpose-coordinate"><MapPinned :size="17" /><span>BARANGAY SAN JUAN<br>TABACO CITY, ALBAY</span></div>
      </div>
      <div class="about-purpose-list">
        <article v-for="(card, index) in purposeCards" :key="card.title" class="about-purpose-item">
          <span class="about-purpose-index">{{ String(index + 1).padStart(2, '0') }}</span>
          <span class="about-purpose-icon" :class="card.accent"><component :is="card.icon" :size="22" /></span>
          <div><h3>{{ card.title }}</h3><p>{{ card.description }}</p></div>
          <ArrowRight :size="16" class="about-purpose-arrow" />
        </article>
      </div>
    </section>

    <section class="about-objectives about-section" id="objectives">
      <div class="about-objectives-intro">
        <p class="about-eyebrow"><span></span>03 / OUR DIRECTION</p>
        <h2>Objectives of the system</h2>
        <p class="about-section-lead">A practical set of goals shapes how the platform supports community-level NCD monitoring.</p>
        <div class="about-general-objective">
          <span class="about-general-index">00</span>
          <div><small>GENERAL OBJECTIVE</small><p>{{ projectGeneralObjective }}</p></div>
        </div>
      </div>
      <div class="about-specific-objectives">
        <div class="about-objectives-heading"><h3>Specific objectives</h3><span>{{ String(projectSpecificObjectives.length).padStart(2, '0') }} STEPS</span></div>
        <article v-for="(objective, index) in projectSpecificObjectives" :key="objective.title" class="about-objective-row">
          <span>{{ String(index + 1).padStart(2, '0') }}</span>
          <div><b>{{ objective.title }}</b><p>{{ objective.description }}</p></div>
          <i></i>
        </article>
      </div>
    </section>

    <section class="about-values about-section" id="mission-vision">
      <article class="about-value-card mission-card">
        <div class="about-value-topline"><span>04 / OUR MISSION</span><HeartPulse :size="19" /></div>
        <p class="about-eyebrow">CARE, ORGANIZED</p>
        <h2>{{ projectMission.heading }}</h2>
        <p>{{ projectMission.description }}</p>
        <span class="about-value-orbit" aria-hidden="true"></span>
      </article>
      <article class="about-value-card vision-card">
        <div class="about-value-topline"><span>05 / OUR VISION</span><MapPinned :size="19" /></div>
        <p class="about-eyebrow">A HEALTHIER COMMUNITY</p>
        <h2>{{ projectVision.heading }}</h2>
        <p>{{ projectVision.description }}</p>
        <span class="about-value-orbit" aria-hidden="true"></span>
      </article>
    </section>

    <section class="about-features about-section" id="features">
      <header class="about-feature-heading">
        <div><p class="about-eyebrow"><span></span>06 / TOOLS FOR COMMUNITY HEALTH</p><h2>One platform.<br><em>Connected capabilities.</em></h2></div>
        <p class="about-section-lead">Purpose-built modules help authorized teams move from organized records to useful community-level insight.</p>
      </header>
      <div class="about-feature-showcase">
        <article v-for="(feature, index) in systemFeatures" :key="feature.title" class="about-feature-card" :class="`feature-${index + 1}`">
          <div class="about-feature-card-head"><span class="about-feature-icon" :class="feature.accent"><component :is="feature.icon" :size="22" /></span><small>MODULE {{ String(index + 1).padStart(2, '0') }}</small></div>
          <div><h3>{{ feature.title }}</h3><p>{{ feature.description }}</p></div>
          <div v-if="index === 0" class="about-feature-visual" aria-hidden="true">
            <span class="about-feature-visual-label">ILLUSTRATIVE DASHBOARD VIEWS</span>
            <div class="about-feature-visual-columns"><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div>
            <div class="about-feature-visual-legend"><span>DISEASE</span><span>AGE GROUP</span><span>PUROK</span></div>
          </div>
          <ArrowRight :size="17" class="about-feature-arrow" />
        </article>
      </div>
      <p class="about-feature-note"><ShieldCheck :size="16" />Sensitive household and health details are available only through the authenticated application and its role permissions.</p>
    </section>

    <section class="about-users about-section" id="access">
      <header class="about-access-heading">
        <p class="about-eyebrow"><span></span>07 / ACCESS WITH PURPOSE</p>
        <h2>Each role has a clear place in the workflow.</h2>
        <p class="about-section-lead">The application protects community health information through role-based access for administrators and barangay nurses.</p>
      </header>
      <div class="about-role-grid">
        <article class="about-role-card administrator">
          <div class="about-role-head"><span><ShieldCheck :size="22" /></span><div><small>SYSTEM OVERSIGHT</small><h3>Administrator</h3></div></div>
          <ul>
            <li><Check :size="15" />Manages authorized system accounts and role access.</li>
            <li><Check :size="15" />Maintains NCD education articles, categories, and publication.</li>
            <li><Check :size="15" />Views dashboards, maps, and permitted health records; nurses handle record updates.</li>
            <li><Check :size="15" />Reviews account activity and system settings.</li>
          </ul>
          <span class="about-role-tag">Account and content administration</span>
        </article>
        <article class="about-role-card nurse">
          <div class="about-role-head"><span><Stethoscope :size="22" /></span><div><small>COMMUNITY CARE</small><h3>Barangay Nurse</h3></div></div>
          <ul>
            <li><Check :size="15" />Manages NCD record workflows and follow-up information.</li>
            <li><Check :size="15" />Uses authorized map and household references for monitoring.</li>
            <li><Check :size="15" />Views dashboard summaries and exports permitted records.</li>
            <li><Check :size="15" />Reads published NCD education content.</li>
          </ul>
          <span class="about-role-tag">Community health monitoring</span>
        </article>
      </div>
    </section>

    <section class="about-geography about-section" id="location">
      <div class="about-geography-copy">
        <p class="about-eyebrow"><span></span>08 / GEOGRAPHIC COVERAGE</p>
        <h2>Serving Barangay San Juan, Tabaco City, Albay</h2>
        <p>The system’s geographic coverage is Barangay San Juan. Its map uses the project’s public QGIS-derived barangay boundary and road layers to provide geographic context for authorized health monitoring.</p>
        <p>Household markers and health information are protected and are not displayed on this public map preview. Authorized personnel can access permitted map details after signing in.</p>
        <div class="about-purok-label"><MapPinned :size="17" /><span>Six Puroks represented in the system</span></div>
        <div class="about-purok-list"><span v-for="purok in puroks" :key="purok">{{ purok }}</span></div>
        <RouterLink class="about-map-link" :to="healthMapPath">Open the authorized health map <ArrowRight :size="16" /></RouterLink>
      </div>
      <div class="about-map-card">
        <div class="about-map-header"><div><span class="about-map-status" :class="{ loading: mapLoading, error: mapError }"></span><b>Barangay San Juan</b></div><small>PUBLIC QGIS REFERENCE LAYERS</small></div>
        <div ref="mapElement" class="about-map-canvas" role="img" aria-label="Map showing the public Barangay San Juan boundary and road network"></div>
        <div v-if="mapLoading" class="about-map-overlay"><span class="about-map-spinner"></span>Loading public geographic layers…</div>
        <div v-else-if="mapError" class="about-map-overlay map-error"><MapPin :size="18" /><span>{{ mapError }}</span></div>
        <div class="about-map-foot"><span><i class="map-legend-boundary"></i>Barangay boundary</span><span><i class="map-legend-road"></i>Road network</span></div>
      </div>
    </section>

    <section class="about-people about-section" id="people">
      <header class="about-team-heading">
        <div><p class="about-eyebrow"><span></span>09 / THE PROJECT TEAM</p><h2>People behind<br>the platform.</h2></div>
        <p class="about-section-lead">Project proponent and developers behind the Barangay San Juan NCD Monitoring and Health Mapping System.</p>
      </header>
      <div class="about-contributor-layout">
        <article class="about-proponent-card">
          <div class="about-proponent-photo-wrap">
            <img class="about-person-avatar proponent-avatar" :src="projectProponent.image" :alt="projectProponent.name" loading="lazy">
            <span class="about-proponent-photo-label">PROJECT PROPONENT</span>
          </div>
          <div class="about-proponent-copy"><small>CONCEPTUALIZATION &amp; PROJECT DIRECTION</small><h3>{{ projectProponent.name }}</h3><p>{{ projectProponent.education }}</p><span class="about-proponent-rule"></span><span class="about-proponent-caption"><HeartPulse :size="16" />Project Proponent</span></div>
        </article>
        <div class="about-developer-area">
          <div class="about-developer-heading"><span>DEVELOPERS</span><i></i><span>02 CONTRIBUTORS</span></div>
          <div class="about-developer-grid">
            <article v-for="(developer, index) in projectDevelopers" :key="developer.name" class="about-developer-card">
              <div class="about-developer-photo-wrap">
                <img class="about-person-avatar developer-avatar" :src="developer.image" :alt="developer.name" loading="lazy">
                <span>0{{ index + 1 }}</span>
              </div>
              <div class="about-person-copy"><small>{{ developer.role }}</small><h3>{{ developer.name }}</h3><p>{{ developer.education }}</p></div>
            </article>
          </div>
        </div>
      </div>
    </section>

    <section class="about-closing">
      <div class="about-closing-mark" aria-hidden="true"><HeartPulse :size="28" /></div>
      <div><p class="about-eyebrow"><span></span>10 / COMMUNITY HEALTH, CONNECTED</p><h2>Organized information.<br><em>More informed community monitoring.</em></h2><p>A shared digital foundation for understanding NCD information across Barangay San Juan.</p></div>
      <div class="about-closing-actions"><RouterLink class="about-closing-primary" :to="accessPath">Sign in to the system <ArrowRight :size="16" /></RouterLink><RouterLink class="about-closing-secondary" :to="ncdInformationPath">Explore NCD information</RouterLink></div>
      <span class="about-closing-orbit" aria-hidden="true"></span>
    </section>

  </main>
</template>

<style scoped>
.about-page{--about-maroon:#641f2e;--about-red:#a92e3c;--about-orange:#c75a2d;--about-ink:#30343b;--about-copy:#58616b;--about-muted:#6d7780;--about-line:#e9e1de;--about-pale:#fcf8f6;display:grid;gap:46px;min-width:0;padding-bottom:24px;color:var(--about-ink)}
.about-page>*{min-width:0}
.about-page-public{width:min(1240px,100%);margin:0 auto;padding:32px 26px 64px}
.about-page *{box-sizing:border-box}
.about-page p{line-height:1.75}
.about-hero{position:relative;display:grid;grid-template-columns:minmax(0,1.15fr) minmax(320px,.85fr);align-items:center;min-height:460px;overflow:hidden;padding:54px 58px 68px;border:1px solid #6b2738;border-radius:22px;background:radial-gradient(circle at 78% 16%,rgba(244,145,86,.28),transparent 25%),linear-gradient(120deg,#5b1d2b 0%,#852637 58%,#a63e36 100%);color:#fff;box-shadow:0 20px 50px rgba(67,22,32,.16)}
.about-hero-copy{position:relative;z-index:2;max-width:660px;min-width:0}
.about-eyebrow{display:flex;align-items:center;gap:8px;margin:0 0 11px;color:#963d42;font-size:10px;font-weight:800;letter-spacing:1.4px;line-height:1.4;text-transform:uppercase}
.about-eyebrow>span{width:7px;height:7px;border-radius:50%;background:#c96a3d;box-shadow:0 0 0 4px rgba(201,106,61,.12)}
.about-hero .about-eyebrow{color:#ffd4b8}
.about-hero .about-eyebrow>span{background:#ffbf87;box-shadow:0 0 0 4px rgba(255,191,135,.16)}
.about-hero h2{max-width:700px;margin:0;color:#fff;font-size:clamp(34px,4.2vw,53px);font-weight:700;letter-spacing:-1.6px;line-height:1.12}
.about-hero-subtitle{max-width:650px;margin:17px 0 0;color:#ffebe3;font-size:15px;font-weight:600;line-height:1.7}
.about-hero-description{max-width:580px;margin:13px 0 0;color:#f5d9d4;font-size:13px;line-height:1.8}
.about-hero-actions{display:flex;flex-wrap:wrap;gap:10px;margin-top:24px}
.about-primary-link,.about-secondary-link{display:inline-flex;align-items:center;justify-content:center;gap:9px;min-height:43px;padding:0 15px;border:1px solid transparent;border-radius:10px;font-size:11px;font-weight:700;text-decoration:none;transition:transform .18s ease,background .18s ease}
.about-primary-link{background:#fff;color:#742534}
.about-primary-link:hover,.about-secondary-link:hover{transform:translateY(-2px)}
.about-secondary-link{border-color:rgba(255,255,255,.35);background:rgba(255,255,255,.08);color:#fff}
.about-hero-trust{display:flex;align-items:center;gap:8px;margin-top:20px;color:#f4d4d0;font-size:10px}
.about-hero-trust svg{color:#ffd6b6}
.about-hero-art{position:relative;z-index:1;display:grid;min-height:300px;place-items:center}
.about-art-grid{position:absolute;inset:5% -10% 0;background-image:linear-gradient(rgba(255,255,255,.08) 1px,transparent 1px),linear-gradient(90deg,rgba(255,255,255,.08) 1px,transparent 1px);background-size:35px 35px;mask-image:radial-gradient(ellipse at center,#000 20%,transparent 72%);opacity:.55}
.about-art-ring{position:absolute;border:1px solid rgba(255,226,210,.25);border-radius:50%;transform:rotate(-25deg)}
.ring-large{width:min(360px,100%);height:250px}
.ring-small{width:min(280px,80%);height:190px}
.about-art-map{position:relative;z-index:1;display:grid;width:154px;height:154px;place-items:center;border:1px solid rgba(255,255,255,.58);border-radius:45px;background:linear-gradient(145deg,rgba(255,255,255,.22),rgba(255,255,255,.08));color:#ffe0c9;box-shadow:0 18px 55px rgba(36,9,19,.25);backdrop-filter:blur(8px);transform:rotate(-7deg)}
.about-art-pulse{position:absolute;z-index:2;top:17%;right:14%;display:grid;width:67px;height:67px;place-items:center;border:1px solid rgba(255,255,255,.45);border-radius:21px;background:#fff;color:#a52e3c;box-shadow:0 12px 26px rgba(46,8,18,.2);transform:rotate(8deg)}
.about-art-node{position:absolute;z-index:2;display:grid;width:43px;height:43px;place-items:center;border:1px solid rgba(255,255,255,.45);border-radius:14px;background:rgba(255,255,255,.16);color:#ffe2d0}
.node-one{top:29%;left:10%}
.node-two{right:12%;bottom:23%}
.about-art-label{position:absolute;z-index:3;bottom:3%;left:3%;display:flex;align-items:center;gap:10px;padding:11px 14px;border:1px solid rgba(255,255,255,.28);border-radius:12px;background:rgba(61,17,30,.76);box-shadow:0 12px 28px rgba(42,8,20,.2);backdrop-filter:blur(8px)}
.about-label-dot{width:9px;height:9px;border-radius:50%;background:#f6ab70;box-shadow:0 0 0 5px rgba(246,171,112,.15)}
.about-art-label span:last-child{display:grid;gap:3px}
.about-art-label b{font-size:10px}
.about-art-label small{color:#f2d5ce;font-size:8px}
.about-art-pin{position:absolute;z-index:2;top:20%;left:24%;color:#ffc288;filter:drop-shadow(0 5px 7px rgba(35,0,9,.3))}
.about-hero-bottom{position:absolute;right:58px;bottom:20px;left:58px;display:flex;align-items:center;gap:10px;color:#f2d4d0;font-size:8px;font-weight:700;letter-spacing:1.4px}
.about-hero-bottom i{width:4px;height:4px;border-radius:50%;background:#f0a273}
.about-section{display:grid;gap:22px}
.about-section-heading h2,.about-objectives-intro h2,.about-geography-copy h2{margin:0;color:var(--about-maroon);font-size:clamp(25px,2.4vw,32px);letter-spacing:-.7px;line-height:1.24}
.about-section-heading>.about-section-lead,.about-section-lead{max-width:720px;margin:10px 0 0;color:var(--about-copy);font-size:13px;line-height:1.75}
.about-intro-layout{display:grid;grid-template-columns:minmax(0,1fr) minmax(380px,.92fr);align-items:stretch;gap:34px}
.about-intro-copy{display:grid;align-content:center;gap:11px}
.about-intro-copy p{margin:0;color:#505a63;font-size:13px;line-height:1.85}
.about-intro-visual{display:grid;align-content:center;gap:24px;min-height:260px;padding:21px;border:1px solid var(--about-line);border-radius:17px;background:linear-gradient(145deg,#fff,#fbf4f1);box-shadow:0 12px 30px rgba(58,38,34,.055)}
.about-intro-visual-head{display:flex;align-items:center;gap:10px;padding-bottom:13px;border-bottom:1px solid #eee6e2;color:#7a4a4b;font-size:8px;font-weight:800;letter-spacing:1px}
.about-window-dots{display:flex;gap:4px}
.about-window-dots i{width:7px;height:7px;border-radius:50%;background:#c8514b}
.about-window-dots i:nth-child(2){background:#e5a159}
.about-window-dots i:nth-child(3){background:#7c9d79}
.about-visual-flow{display:flex;align-items:center;justify-content:space-between;gap:8px}
.about-flow-node{display:grid;justify-items:center;gap:7px;min-width:90px;text-align:center}
.about-flow-icon{display:grid;width:49px;height:49px;place-items:center;border-radius:15px}
.about-flow-icon.maroon{background:#f4e7e8;color:#8f2f3c}
.about-flow-icon.orange{background:#fff0e4;color:#bb592f}
.about-flow-icon.green{background:#eaf1ea;color:#52785c}
.about-flow-node b{color:#373c42;font-size:10px}
.about-flow-node small{color:#65717a;font-size:8px}
.about-flow-line{display:grid;place-items:center;color:#bd7960}
.about-visual-foot{display:flex;align-items:center;gap:7px;padding-top:12px;border-top:1px solid #eee6e2;color:#5d6b62;font-size:9px}
.about-visual-foot svg{color:#51805e}
.about-centered-heading{justify-items:center;text-align:center}
.about-centered-heading>.about-eyebrow{justify-content:center}
.about-centered-heading>p:not(.about-eyebrow){max-width:820px;margin:0 auto;color:var(--about-copy);font-size:13px;line-height:1.8}
.about-purpose{padding:30px;border:1px solid #eee3df;border-radius:19px;background:linear-gradient(145deg,#fffaf7,#fff 60%);box-shadow:0 12px 30px rgba(58,38,34,.045)}
.about-purpose-grid{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:14px}
.about-purpose-card{position:relative;display:flex;flex-direction:column;min-height:225px;padding:19px;border:1px solid #eee6e2;border-radius:14px;background:#fff;box-shadow:0 6px 17px rgba(57,42,37,.035);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.about-purpose-card:hover,.about-feature-card:hover,.about-role-card:hover{transform:translateY(-3px);border-color:#d6a5a0;box-shadow:0 12px 26px rgba(80,39,41,.09)}
.about-card-number{position:absolute;top:16px;right:17px;color:#b8a9a4;font-size:9px;font-weight:800;letter-spacing:.7px}
.about-purpose-icon,.about-feature-icon{display:grid;width:47px;height:47px;place-items:center;border-radius:14px}
.about-purpose-icon.maroon,.about-feature-icon.maroon{background:#f5e8e9;color:#8b2d3a}
.about-purpose-icon.orange,.about-feature-icon.orange{background:#fff0e5;color:#b5542e}
.about-purpose-icon.red,.about-feature-icon.red{background:#fce9e8;color:#aa3940}
.about-purpose-icon.gold,.about-feature-icon.gold{background:#f8f1df;color:#9c762b}
.about-purpose-icon.green,.about-feature-icon.green{background:#eaf2eb;color:#4e7656}
.about-purpose-card h3{margin:17px 0 8px;color:#343a40;font-size:13px;line-height:1.4}
.about-purpose-card p{margin:0;color:#5a646d;font-size:10px;line-height:1.75}
.about-objectives{grid-template-columns:minmax(0,.82fr) minmax(0,1.18fr);gap:38px;padding:34px;border-radius:20px;background:#f8f2ef}
.about-objectives-intro{display:grid;align-content:start;gap:10px}
.about-section-lead{margin:0;color:var(--about-copy);font-size:13px;line-height:1.75}
.about-general-objective{display:flex;align-items:flex-start;gap:12px;margin-top:8px;padding:17px;border:1px solid #eadbd6;border-radius:13px;background:#fff}
.about-general-icon{display:grid;flex:none;width:34px;height:34px;place-items:center;border-radius:10px;background:#f7e9e7;color:#9a343c}
.about-general-objective small{color:#8f3640;font-size:8px;font-weight:800;letter-spacing:1px}
.about-general-objective p{margin:6px 0 0;color:#47515a;font-size:11px;line-height:1.7}
.about-specific-objectives{padding:21px;border:1px solid #eadfdb;border-radius:15px;background:#fff}
.about-specific-objectives h3{margin:0 0 10px;color:#512632;font-size:14px}
.about-objective-row{display:grid;grid-template-columns:29px minmax(0,1fr) 18px;align-items:start;gap:10px;padding:12px 0;border-top:1px solid #f0e9e6}
.about-objective-row>span{display:grid;width:26px;height:26px;place-items:center;border-radius:8px;background:#f7eeea;color:#954039;font-size:8px;font-weight:800}
.about-objective-row b{color:#384149;font-size:10px}
.about-objective-row p{margin:4px 0 0;color:#5b6670;font-size:9px;line-height:1.6}
.about-objective-row>svg{margin-top:5px;color:#638067}
.about-feature-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:15px}
.about-feature-card{display:flex;align-items:flex-start;gap:13px;min-height:135px;padding:18px;border:1px solid var(--about-line);border-radius:14px;background:#fff;box-shadow:0 6px 18px rgba(57,42,37,.035);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.about-feature-icon{flex:none;width:44px;height:44px}
.about-feature-card>div{flex:1}
.about-feature-card h3{margin:2px 0 7px;color:#343b42;font-size:12px;line-height:1.4}
.about-feature-card p{margin:0;color:#5b6670;font-size:9px;line-height:1.7}
.about-feature-arrow{flex:none;margin-top:4px;color:#a65a50}
.about-feature-note{display:flex;align-items:center;gap:8px;margin:0;padding:13px 15px;border:1px solid #e8dfd8;border-radius:11px;background:#fbf8f5;color:#58635f;font-size:10px;line-height:1.6}
.about-feature-note svg{flex:none;color:#577b61}
.about-role-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px}
.about-role-card{padding:23px;border:1px solid var(--about-line);border-radius:16px;background:#fff;box-shadow:0 8px 24px rgba(57,42,37,.04);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.about-role-head{display:flex;align-items:center;gap:12px;padding-bottom:16px;border-bottom:1px solid #eee7e3}
.about-role-head>span{display:grid;width:48px;height:48px;place-items:center;border-radius:14px}
.administrator .about-role-head>span{background:#f4e7e9;color:#862e3d}
.nurse .about-role-head>span{background:#eaf1eb;color:#4d7657}
.about-role-head small{color:#8c7270;font-size:8px;font-weight:800;letter-spacing:1px}
.about-role-head h3{margin:4px 0 0;color:#392d32;font-size:17px}
.about-role-card ul{display:grid;gap:12px;margin:17px 0;padding:0;list-style:none}
.about-role-card li{display:flex;align-items:flex-start;gap:9px;color:#515e67;font-size:11px;line-height:1.65}
.about-role-card li svg{flex:none;margin-top:2px;color:#6b916f}
.about-role-tag{display:inline-flex;padding:7px 10px;border-radius:8px;background:#f7f1ee;color:#7d4a47;font-size:9px;font-weight:700}
.about-people{grid-template-columns:minmax(0,1fr);justify-items:center}
.about-people>.about-section-heading{max-width:820px}
.about-proponent-card{display:grid;grid-template-columns:102px minmax(0,1fr) 46px;align-items:center;gap:22px;width:min(920px,100%);min-height:164px;padding:24px;border:1px solid #e7d9d5;border-radius:20px;background:linear-gradient(115deg,#fff5f1,#fff 68%);box-shadow:0 10px 28px rgba(69,38,37,.06);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.about-person-avatar{display:grid;flex:none;width:76px;height:76px;place-items:center;border:1px solid #e9cbc6;border-radius:22px;background:linear-gradient(145deg,#f9e5e2,#fff8f4);color:#81323a}
.about-person-avatar>span{display:grid;width:56px;height:56px;place-items:center;border:1px solid rgba(137,53,61,.17);border-radius:18px;background:#fff;color:#792d39;font-size:17px;font-weight:800;letter-spacing:-.4px;box-shadow:0 4px 12px rgba(88,40,44,.08)}
.proponent-avatar{width:96px;height:96px;border-radius:27px;object-fit:cover;object-position:center}
.proponent-avatar>span{width:70px;height:70px;border-radius:23px;font-size:20px}
.about-person-copy{display:grid;gap:7px;min-width:0}
.about-person-copy>small{color:#94414a;font-size:9px;font-weight:800;letter-spacing:1.1px}
.about-person-copy h3{margin:0;color:#3c3438;font-size:20px;line-height:1.3}
.about-person-copy p{margin:0;color:#63707a;font-size:11px;line-height:1.5}
.about-proponent-mark{display:grid;width:46px;height:46px;place-items:center;border-radius:15px;background:#f8e9e7;color:#a33c42}
.about-developer-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:18px;width:min(920px,100%)}
.about-developer-card{display:grid;grid-template-columns:72px minmax(0,1fr);align-items:center;gap:16px;min-height:130px;padding:20px;border:1px solid var(--about-line);border-radius:17px;background:#fff;box-shadow:0 3px 0 #e8d9d4,0 10px 22px rgba(57,42,37,.08);transform-style:preserve-3d;transition:transform .24s cubic-bezier(.2,.8,.2,1),border-color .24s ease,box-shadow .24s ease}
.about-developer-card:hover{transform:perspective(900px) translateY(-6px) rotateX(2deg) rotateY(-2deg);border-color:#d5a5a0;box-shadow:0 5px 0 #d9b8b2,0 19px 30px rgba(80,39,41,.16)}
.about-proponent-card:hover{transform:translateY(-3px);border-color:#d5a5a0;box-shadow:0 13px 28px rgba(80,39,41,.09)}
.about-developer-card .developer-avatar{width:68px;height:68px;border-radius:20px;object-fit:cover;object-position:center}
.about-developer-card .about-person-copy h3{font-size:16px}
.about-geography{grid-template-columns:minmax(0,.85fr) minmax(0,1.15fr);align-items:center;gap:30px;padding:30px;border:1px solid #e8dfdb;border-radius:19px;background:linear-gradient(120deg,#fffaf7,#fff 55%);box-shadow:0 10px 28px rgba(57,42,37,.04)}
.about-geography-copy{display:grid;align-content:center;gap:10px}
.about-geography-copy h2{font-size:27px}
.about-geography-copy>p:not(.about-eyebrow){margin:0;color:#56626b;font-size:11px;line-height:1.8}
.about-purok-label{display:flex;align-items:center;gap:8px;margin-top:4px;color:#6d343b;font-size:10px;font-weight:700}
.about-purok-list{display:flex;flex-wrap:wrap;gap:7px}
.about-purok-list span{padding:7px 9px;border:1px solid #eadbd7;border-radius:8px;background:#fff;color:#68444a;font-size:9px;font-weight:700}
.about-map-link{display:inline-flex;align-items:center;gap:7px;width:max-content;margin-top:5px;color:#8e303b;font-size:10px;font-weight:700;text-decoration:none}
.about-map-link:hover{text-decoration:underline}
.about-map-card{position:relative;overflow:hidden;border:1px solid #e1d8d4;border-radius:15px;background:#fff;box-shadow:0 9px 24px rgba(42,38,36,.07)}
.about-map-header{position:relative;z-index:2;display:flex;align-items:center;justify-content:space-between;gap:10px;padding:13px 15px;border-bottom:1px solid #eee8e5;background:#fff}
.about-map-header>div{display:flex;align-items:center;gap:8px}
.about-map-header b{color:#3f4245;font-size:10px}
.about-map-header small{color:#7d858a;font-size:7px;font-weight:800;letter-spacing:.8px}
.about-map-status{width:8px;height:8px;border-radius:50%;background:#68a276}
.about-map-status.loading{background:#d59a4c;animation:about-pulse 1.2s ease-in-out infinite}
.about-map-status.error{background:#bd4d4d}
.about-map-canvas{height:310px;background:#f0eeea}
.about-map-canvas :deep(.leaflet-control-attribution){font-size:8px}
.about-map-canvas :deep(.leaflet-popup-content-wrapper){border-radius:9px}
.about-map-overlay{position:absolute;z-index:3;top:53px;right:12px;display:flex;align-items:center;gap:8px;max-width:78%;padding:8px 10px;border:1px solid #e8dfda;border-radius:9px;background:rgba(255,255,255,.94);color:#5d6368;box-shadow:0 4px 15px rgba(0,0,0,.08);font-size:9px}
.about-map-overlay.map-error{color:#87333b}
.about-map-spinner{width:13px;height:13px;border:2px solid #ead8d3;border-top-color:#9f3841;border-radius:50%;animation:about-spin .8s linear infinite}
.about-map-foot{display:flex;flex-wrap:wrap;gap:16px;padding:10px 14px;border-top:1px solid #eee8e5;color:#5c666e;font-size:8px}
.about-map-foot span{display:inline-flex;align-items:center;gap:6px}
.map-legend-boundary{width:12px;height:8px;border:2px solid #8f2638;border-radius:2px;background:#f9e9e7}
.map-legend-road{width:13px;height:2px;background:#b85632}
.about-values{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:17px}
.about-value-card{display:grid;align-content:start;justify-items:start;gap:11px;min-height:250px;padding:25px;border:1px solid var(--about-line);border-radius:17px;background:#fff;box-shadow:0 8px 23px rgba(57,42,37,.04)}
.mission-card{background:linear-gradient(145deg,#fff8f5,#fff)}
.vision-card{background:linear-gradient(145deg,#f8f5fb,#fff)}
.about-value-icon{display:grid;width:47px;height:47px;place-items:center;border-radius:14px;background:#f6e8e8;color:#92333e}
.vision-card .about-value-icon{background:#eeeaf6;color:#625184}
.about-value-card .about-eyebrow{margin:2px 0 0}
.about-value-card h2{max-width:390px;margin:0;color:#432a31;font-size:20px;line-height:1.35}
.about-value-card>p:last-child{max-width:530px;margin:0;color:#58636d;font-size:11px;line-height:1.8}
@keyframes about-spin{to{transform:rotate(360deg)}}
@keyframes about-pulse{50%{opacity:.45}}

:global(:is(.app-shell, .public-site).dark-mode .about-page){--about-ink:#e7edf2;--about-copy:#c3ccd4;--about-muted:#abb7c0;--about-line:#3a4651;color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .about-section-heading h2),
:global(:is(.app-shell, .public-site).dark-mode .about-objectives-intro h2),
:global(:is(.app-shell, .public-site).dark-mode .about-geography-copy h2){color:#f2dfe0}
:global(:is(.app-shell, .public-site).dark-mode .about-eyebrow){color:#f0a1a1}
:global(:is(.app-shell, .public-site).dark-mode .about-section-heading>.about-section-lead),
:global(:is(.app-shell, .public-site).dark-mode .about-section-lead),
:global(:is(.app-shell, .public-site).dark-mode .about-centered-heading>p:not(.about-eyebrow)){color:#c3ccd4}
:global(:is(.app-shell, .public-site).dark-mode .about-intro-copy p),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-card p),
:global(:is(.app-shell, .public-site).dark-mode .about-objective-row p),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-card p),
:global(:is(.app-shell, .public-site).dark-mode .about-role-card li),
:global(:is(.app-shell, .public-site).dark-mode .about-geography-copy>p:not(.about-eyebrow)),
:global(:is(.app-shell, .public-site).dark-mode .about-value-card>p:last-child){color:#bdc8d1}
:global(:is(.app-shell, .public-site).dark-mode .about-intro-visual),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-card),
:global(:is(.app-shell, .public-site).dark-mode .about-specific-objectives),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-card),
:global(:is(.app-shell, .public-site).dark-mode .about-role-card),
:global(:is(.app-shell, .public-site).dark-mode .about-proponent-card),
:global(:is(.app-shell, .public-site).dark-mode .about-developer-card),
:global(:is(.app-shell, .public-site).dark-mode .about-map-card),
:global(:is(.app-shell, .public-site).dark-mode .about-value-card){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell, .public-site).dark-mode .about-developer-card){box-shadow:0 3px 0 #111b24,0 10px 22px rgba(0,0,0,.28)}
:global(:is(.app-shell, .public-site).dark-mode .about-developer-card:hover){border-color:#75545a;box-shadow:0 5px 0 #35242a,0 19px 30px rgba(0,0,0,.38)}
:global(:is(.app-shell, .public-site).dark-mode .about-objectives),
:global(:is(.app-shell, .public-site).dark-mode .about-geography){border-color:#3a4651;background:#202b35}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-node b),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-card h3),
:global(:is(.app-shell, .public-site).dark-mode .about-objective-row b),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-card h3),
:global(:is(.app-shell, .public-site).dark-mode .about-role-head h3),
:global(:is(.app-shell, .public-site).dark-mode .about-person-copy h3),
:global(:is(.app-shell, .public-site).dark-mode .about-map-header b){color:#e5ebf0}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-node small),
:global(:is(.app-shell, .public-site).dark-mode .about-general-objective p),
:global(:is(.app-shell, .public-site).dark-mode .about-person-copy p){color:#b4c0c9}
:global(:is(.app-shell, .public-site).dark-mode .about-general-objective),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-note),
:global(:is(.app-shell, .public-site).dark-mode .about-map-header){border-color:#3a4651;background:#202b35}
:global(:is(.app-shell, .public-site).dark-mode .about-general-objective small),
:global(:is(.app-shell, .public-site).dark-mode .about-map-link){color:#f1a4a5}
:global(:is(.app-shell, .public-site).dark-mode .about-role-head){border-color:#3a4651}
:global(:is(.app-shell, .public-site).dark-mode .about-role-tag),
:global(:is(.app-shell, .public-site).dark-mode .about-purok-list span){border-color:#43515e;background:#273540;color:#e1c4bd}
:global(:is(.app-shell, .public-site).dark-mode .about-value-card h2){color:#f0e2e2}
:global(:is(.app-shell, .public-site).dark-mode .about-map-foot){border-color:#3a4651;background:#1a2530;color:#c1cbd2}
:global(:is(.app-shell, .public-site).dark-mode .about-map-overlay){border-color:#45515c;background:rgba(29,40,50,.95);color:#e1e8ed}
:global(:is(.app-shell, .public-site).dark-mode .about-feature-note){color:#c3ccd4}
:global(:is(.app-shell, .public-site).dark-mode .about-intro-visual-head){border-bottom-color:#34414f;color:#d6c0c1}
:global(:is(.app-shell, .public-site).dark-mode .about-visual-foot){border-top-color:#34414f;color:#b8c7bc}
:global(:is(.app-shell, .public-site).dark-mode .about-visual-foot svg){color:#8cc89c}
:global(:is(.app-shell, .public-site).dark-mode .about-card-number){color:#9ca8b4}
:global(:is(.app-shell, .public-site).dark-mode .about-role-head small),
:global(:is(.app-shell, .public-site).dark-mode .about-person-copy>small){color:#e8a9a1}
:global(:is(.app-shell, .public-site).dark-mode .about-map-header small){color:#a8b5c2}
:global(:is(.app-shell, .public-site).dark-mode .about-objective-row){border-top-color:#2e3a47}
:global(:is(.app-shell, .public-site).dark-mode .about-objective-row>span){background:#352728;color:#f0b5a4}
:global(:is(.app-shell, .public-site).dark-mode .about-objective-row>svg){color:#8cc89c}
:global(:is(.app-shell, .public-site).dark-mode .about-general-icon){background:#3a2328;color:#f2a8a9}
:global(:is(.app-shell, .public-site).dark-mode .about-purok-label){color:#f0b6b0}
:global(:is(.app-shell, .public-site).dark-mode .about-feature-arrow){color:#e39b8e}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-line){color:#e39b8e}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-icon.maroon),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-icon.maroon),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-icon.maroon),
:global(:is(.app-shell, .public-site).dark-mode .administrator .about-role-head>span),
:global(:is(.app-shell, .public-site).dark-mode .about-value-icon),
:global(:is(.app-shell, .public-site).dark-mode .about-proponent-mark){background:#382228;color:#f3a8ab}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-icon.orange),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-icon.orange),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-icon.orange){background:#3a2a20;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-icon.red),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-icon.red){background:#3a2226;color:#ffadb1}
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-icon.gold),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-icon.gold){background:#38311d;color:#f1ce6b}
:global(:is(.app-shell, .public-site).dark-mode .about-flow-icon.green),
:global(:is(.app-shell, .public-site).dark-mode .about-purpose-icon.green),
:global(:is(.app-shell, .public-site).dark-mode .about-feature-icon.green),
:global(:is(.app-shell, .public-site).dark-mode .nurse .about-role-head>span){background:#1e3528;color:#93e5ad}
:global(:is(.app-shell, .public-site).dark-mode .vision-card .about-value-icon){background:#2d2840;color:#c9b8f5}
:global(:is(.app-shell, .public-site).dark-mode .about-person-avatar){border-color:#60474b;background:linear-gradient(145deg,#38272d,#252831);color:#f3b4b0}
:global(:is(.app-shell, .public-site).dark-mode .about-person-avatar>span){border-color:rgba(243,180,176,.28);background:#1f2832;color:#f5c1be;box-shadow:0 4px 12px rgba(0,0,0,.2)}
:global(:is(.app-shell, .public-site).dark-mode .about-map-canvas){filter:brightness(.88) contrast(1.04) saturate(.9)}

@media(max-width:1100px){
  .about-page{gap:38px}
  .about-page-public{padding:28px 24px 56px}
  .about-hero{grid-template-columns:minmax(0,1fr) minmax(270px,.75fr);padding:42px 38px 62px}
  .about-hero h2{font-size:clamp(32px,4vw,45px)}
  .about-purpose-grid{grid-template-columns:repeat(3,minmax(0,1fr))}
  .about-purpose-card{min-height:205px}
  .about-intro-layout{grid-template-columns:1fr 1fr;gap:23px}
  .about-geography{gap:22px;padding:24px}
  .about-proponent-card{grid-template-columns:86px minmax(0,1fr) 36px;gap:15px;min-height:132px;padding:18px}
  .proponent-avatar{width:82px;height:82px;border-radius:23px}
  .proponent-avatar>span{width:60px;height:60px;border-radius:20px;font-size:18px}
  .about-person-copy h3{font-size:17px;overflow-wrap:anywhere}
  .about-proponent-mark{width:36px;height:36px;border-radius:12px}
  .about-developer-card{grid-template-columns:62px minmax(0,1fr);gap:13px;padding:16px}
  .about-developer-card .developer-avatar{width:60px;height:60px;border-radius:17px}
  .about-developer-card .about-person-copy h3{font-size:14px}
}
@media(max-width:760px){
  .about-page{gap:32px}
  .about-page-public{padding:24px 20px 48px}
  .about-hero{grid-template-columns:1fr;min-height:0;padding:34px 28px 62px}
  .about-hero-copy{max-width:none}
  .about-hero-art{min-height:270px}
  .about-hero-bottom{right:28px;left:28px}
  .about-intro-layout,.about-objectives,.about-geography{grid-template-columns:1fr}
  .about-objectives{gap:22px;padding:25px}
  .about-purpose-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .about-feature-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .about-developer-grid{grid-template-columns:1fr}
  .about-geography{gap:20px}
  .about-map-canvas{height:290px}
}
@media(max-width:520px){
  .about-page{gap:26px}
  .about-page-public{padding:18px 16px 40px}
  .about-hero{padding:27px 20px 58px;border-radius:17px}
  .about-hero h2{max-width:100%;font-size:33px;letter-spacing:-1px;overflow-wrap:anywhere}
  .about-hero-subtitle{font-size:13px}
  .about-hero-description{font-size:11px}
  .about-hero-actions{align-items:stretch;flex-direction:column}
  .about-primary-link,.about-secondary-link{width:100%}
  .about-hero-art{min-height:225px}
  .about-art-map{width:125px;height:125px}
  .about-art-pulse{top:12%;right:8%;width:56px;height:56px}
  .about-art-label{bottom:0;left:0;padding:9px 11px}
  .about-hero-bottom{right:20px;left:20px;font-size:7px}
  .about-section{gap:17px}
  .about-section-heading h2,.about-objectives-intro h2,.about-geography-copy h2{font-size:24px}
  .about-intro-layout{gap:17px}
  .about-intro-copy p{font-size:11px}
  .about-intro-visual{min-height:0;padding:15px}
  .about-visual-flow{gap:4px}
  .about-flow-node{min-width:0;flex:1}
  .about-flow-node small{font-size:7px}
  .about-flow-line svg{width:13px}
  .about-purpose{padding:19px}
  .about-purpose-grid,.about-feature-grid,.about-role-grid,.about-values{grid-template-columns:1fr}
  .about-purpose-card{min-height:0;padding:17px}
  .about-objectives{padding:19px}
  .about-specific-objectives{padding:16px}
  .about-feature-card{min-height:0}
  .about-role-card{padding:18px}
  .about-proponent-card{grid-template-columns:64px minmax(0,1fr) 30px;gap:11px;min-height:100px;padding:13px;border-radius:16px}
  .proponent-avatar{width:62px;height:62px;border-radius:18px}
  .proponent-avatar>span{width:46px;height:46px;border-radius:15px;font-size:15px}
  .about-person-copy h3{font-size:14px}
  .about-person-copy>small{font-size:8px}
  .about-proponent-mark{width:30px;height:30px;border-radius:10px}
  .about-developer-grid{grid-template-columns:1fr;gap:10px}
  .about-developer-card{grid-template-columns:56px minmax(0,1fr);min-height:92px;padding:13px}
  .about-developer-card .developer-avatar{width:54px;height:54px;border-radius:16px}
  .about-developer-card .about-person-copy h3{font-size:14px}
  .about-geography{padding:19px}
  .about-map-canvas{height:250px}
  .about-map-header{align-items:flex-start;flex-direction:column}
  .about-map-header small{padding-left:16px}
  .about-value-card{min-height:0;padding:20px}
}
@media(prefers-reduced-motion:reduce){
  .about-developer-card{transition:none}
  .about-developer-card:hover{transform:none}
}

.about-page{--about-maroon:#641f2e;--about-red:#a92e3c;--about-orange:#c75a2d;--about-ink:#30343b;--about-copy:#58616b;--about-muted:#6d7780;--about-line:#e9e1de;--about-pale:#fcf8f6;gap:clamp(54px,7vw,92px);padding-bottom:0}
.about-page-public{padding-top:26px;padding-bottom:58px}
.about-hero{grid-template-columns:minmax(0,1.08fr) minmax(340px,.92fr);min-height:530px;padding:68px 64px 78px;border:1px solid #6b2738;border-radius:28px 28px 28px 8px;background:radial-gradient(ellipse at 82% 18%,rgba(255,172,111,.24),transparent 25%),radial-gradient(ellipse at 48% 110%,rgba(50,11,26,.42),transparent 47%),linear-gradient(120deg,#4c1827 0%,#702336 48%,#9a3937 100%);box-shadow:0 30px 70px rgba(67,22,32,.2)}
.about-hero:after{position:absolute;inset:0;background:linear-gradient(100deg,rgba(31,8,18,.17),transparent 64%),repeating-linear-gradient(135deg,transparent 0 42px,rgba(255,255,255,.018) 43px 44px);content:'';pointer-events:none}
.about-hero-copy{max-width:680px}
.about-hero .about-eyebrow{font-size:10px;letter-spacing:1.9px}
.about-hero h1{max-width:700px;margin:0;color:#fff;font-size:clamp(44px,5.3vw,72px);font-weight:700;letter-spacing:-3px;line-height:1.02}
.about-hero h1 em,.about-intro-copy h2 em,.about-purpose-statement h2 em,.about-feature-heading h2 em,.about-closing h2 em{color:#f3b27e;font-style:normal}
.about-hero-subtitle{max-width:610px;margin-top:22px;color:#ffebe3;font-size:15px;line-height:1.75}
.about-hero-description{max-width:570px;color:#f3d9d3;font-size:13px}
.about-hero-actions{margin-top:27px}
.about-primary-link,.about-secondary-link{min-height:48px;padding:0 18px;border-radius:12px;font-size:12px}
.about-primary-link{box-shadow:0 8px 25px rgba(31,8,18,.18)}
.about-secondary-link{background:rgba(255,255,255,.06)}
.about-hero-trust{margin-top:22px;font-size:11px}
.about-hero-art{min-height:370px;perspective:900px}
.about-art-grid{inset:0 -8% 2%;background-size:39px 39px;opacity:.42}
.about-art-ring{border-color:rgba(255,226,210,.34);box-shadow:0 0 32px rgba(255,210,187,.06)}
.ring-large{width:min(410px,104%);height:300px;transform:rotate(-30deg) rotateX(58deg)}
.ring-small{width:min(320px,84%);height:220px;transform:rotate(25deg) rotateX(58deg)}
.about-art-map{width:178px;height:178px;border-radius:48px;background:linear-gradient(145deg,rgba(255,255,255,.28),rgba(255,255,255,.07));box-shadow:0 28px 65px rgba(29,6,16,.34),inset 0 1px 0 rgba(255,255,255,.38);transform:rotate(-9deg) rotateY(-12deg)}
.about-art-pulse{top:12%;right:11%;width:74px;height:74px;border-radius:23px;box-shadow:0 18px 34px rgba(46,8,18,.28);transform:rotate(9deg) translateZ(30px)}
.about-art-node{width:48px;height:48px;border-radius:16px;box-shadow:0 13px 28px rgba(37,8,18,.18)}
.node-one{top:27%;left:5%}
.node-two{right:7%;bottom:21%}
.about-art-label{bottom:0;left:2%;padding:13px 16px;border-radius:14px;background:rgba(53,15,28,.82)}
.about-art-label b{font-size:11px}
.about-art-label small{font-size:9px}
.about-art-pin{top:15%;left:21%}
.about-art-orbit{position:absolute;z-index:0;inset:12% 10%;border:1px dashed rgba(255,218,191,.28);border-radius:50%;transform:rotate(-27deg) rotateX(58deg)}
.about-art-orbit span{position:absolute;width:8px;height:8px;border-radius:50%;background:#ffc58c;box-shadow:0 0 0 6px rgba(255,197,140,.13)}
.about-art-orbit span:first-child{top:13%;left:22%}
.about-art-orbit span:nth-child(2){right:8%;bottom:31%;background:#fff}
.about-art-orbit span:last-child{bottom:8%;left:47%;background:#ef8d5f}
.about-hero-bottom{right:64px;left:64px;gap:13px;font-size:8px;letter-spacing:1.6px}
.about-hero-bottom i{width:5px;height:5px}
.about-section-heading h2,.about-objectives-intro h2,.about-geography-copy h2{font-size:clamp(28px,3vw,39px);letter-spacing:-1.1px}

.about-overview-heading{display:flex;align-items:center;justify-content:space-between;gap:20px;padding-bottom:18px;border-bottom:1px solid var(--about-line)}
.about-overview-heading .about-eyebrow{margin:0}
.about-overview-stamp{padding:9px 13px;border:1px solid #e8d8d1;border-radius:2px 12px 2px 12px;color:#8f4544;font-size:8px;font-weight:800;letter-spacing:1.2px;line-height:1.55;text-align:right}
.about-intro-layout{grid-template-columns:minmax(0,.92fr) minmax(0,1.08fr);align-items:center;gap:clamp(28px,5vw,68px)}
.about-intro-copy{align-content:start;gap:15px}
.about-intro-copy h2{margin:0 0 3px;color:#4b202e;font-size:clamp(28px,3.35vw,43px);letter-spacing:-1.5px;line-height:1.16}
.about-intro-copy h2 em{color:#b85738;font-style:normal}
.about-intro-copy p{color:#56616b;font-size:12px;line-height:1.9}
.about-inline-link{display:inline-flex;align-items:center;gap:8px;width:max-content;margin-top:4px;color:#8d303b;font-size:11px;font-weight:700;text-decoration:none}
.about-inline-link:hover{gap:12px}
.about-intro-visual{position:relative;display:grid;align-content:space-between;gap:20px;min-height:370px;overflow:hidden;padding:22px 24px;border:1px solid #eee0dc;border-radius:24px 24px 24px 7px;background:radial-gradient(circle at 100% 0,rgba(227,167,134,.22),transparent 44%),linear-gradient(145deg,#fffdfa,#f7efeb);box-shadow:0 24px 55px rgba(77,40,39,.1),inset 0 1px 0 #fff}
.about-intro-visual:before{position:absolute;right:-50px;bottom:-80px;width:230px;height:230px;border:1px solid #e9d7d0;border-radius:50%;box-shadow:0 0 0 18px rgba(242,229,223,.46),0 0 0 36px rgba(242,229,223,.25);content:''}
.about-preview-toolbar{position:relative;z-index:1;display:flex;align-items:center;gap:10px;padding-bottom:13px;border-bottom:1px solid #eadfda;color:#7a4a4b;font-size:8px;font-weight:800;letter-spacing:1px}
.about-preview-lock{display:inline-flex;align-items:center;gap:5px;margin-left:auto;padding:5px 8px;border:1px solid #e0e8df;border-radius:20px;background:#f4f8f2;color:#537357;font-size:7px;letter-spacing:.7px}
.about-preview-title{position:relative;z-index:1;display:grid;gap:6px}
.about-preview-title small{color:#a8593c;font-size:8px;font-weight:800;letter-spacing:1.4px}
.about-preview-title b{max-width:390px;color:#40232b;font-size:19px;letter-spacing:-.4px;line-height:1.35}
.about-visual-flow{position:relative;z-index:1;justify-content:space-around;gap:6px;padding:17px 4px;border:1px solid #eee3de;border-radius:18px;background:rgba(255,255,255,.7);box-shadow:0 12px 25px rgba(66,39,35,.055)}
.about-flow-node{min-width:86px}
.about-flow-icon{width:54px;height:54px;border-radius:18px;box-shadow:0 8px 17px rgba(50,35,32,.09)}
.about-flow-node b{font-size:10px}
.about-flow-node small{font-size:8px}
.about-flow-line{color:#ba7154}
.about-preview-track{position:relative;z-index:1;display:flex;gap:6px}
.about-preview-track span{height:5px;border-radius:6px;background:#e6d9d2}
.about-preview-track span:first-child{width:54%;background:linear-gradient(90deg,#7c2d3b,#bd6442)}
.about-preview-track span:nth-child(2){width:27%;background:#d7b29d}
.about-preview-track span:last-child{flex:1;background:#e9e0db}
.about-visual-foot{position:relative;z-index:1;gap:9px;padding-top:13px;color:#5d6b62;font-size:9px}

.about-purpose{grid-template-columns:minmax(0,.92fr) minmax(0,1.08fr);align-items:stretch;gap:clamp(28px,5vw,68px);overflow:hidden;padding:0;border:0;border-radius:0;background:transparent;box-shadow:none}
.about-purpose-statement{position:relative;display:flex;flex-direction:column;align-items:flex-start;justify-content:center;min-height:480px;overflow:hidden;padding:42px;border-radius:25px 25px 25px 7px;background:linear-gradient(150deg,#4e1928,#762738 65%,#8d3c36);color:white;box-shadow:0 22px 50px rgba(64,23,33,.17)}
.about-purpose-statement:before{position:absolute;right:-95px;bottom:-115px;width:310px;height:310px;border:1px solid rgba(255,255,255,.18);border-radius:50%;box-shadow:0 0 0 24px rgba(255,255,255,.045),0 0 0 52px rgba(255,255,255,.035);content:''}
.about-purpose-statement>.about-eyebrow{color:#ffd2b4}
.about-purpose-statement h2{position:relative;z-index:1;max-width:490px;margin:0;color:#fff;font-size:clamp(32px,3.6vw,47px);letter-spacing:-1.7px;line-height:1.12}
.about-purpose-statement h2 em{color:#f2b47f}
.about-purpose-statement>p:not(.about-eyebrow){position:relative;z-index:1;max-width:440px;margin:18px 0 0;color:#f1d9d6;font-size:12px;line-height:1.85}
.about-purpose-quote{position:relative;z-index:1;display:flex;align-items:flex-start;gap:11px;margin-top:24px;padding-top:15px;border-top:1px solid rgba(255,255,255,.22)}
.about-purpose-quote>span{color:#f0a16c;font-family:Georgia,serif;font-size:43px;line-height:.7}
.about-purpose-quote p{max-width:350px;margin:0;color:#fff;font-size:12px;font-weight:600;line-height:1.7}
.about-purpose-coordinate{position:relative;z-index:1;display:flex;align-items:center;gap:9px;margin-top:26px;color:#ffd2b4;font-size:8px;font-weight:800;letter-spacing:1.2px;line-height:1.55}
.about-purpose-list{display:grid;align-content:center}
.about-purpose-item{position:relative;display:grid;grid-template-columns:32px 48px minmax(0,1fr) 20px;align-items:center;gap:13px;min-height:94px;padding:13px 8px;border-bottom:1px solid #e9dfdb}
.about-purpose-item:first-child{border-top:1px solid #e9dfdb}
.about-purpose-index{color:#b0a19d;font-size:9px;font-weight:800;letter-spacing:.7px}
.about-purpose-icon{display:grid;width:44px;height:44px;place-items:center;border-radius:14px;background:#f5e8e9;color:#8b2d3a}
.about-purpose-icon.orange{background:#fff0e5;color:#b5542e}
.about-purpose-icon.red{background:#fce9e8;color:#aa3940}
.about-purpose-icon.gold{background:#f8f1df;color:#9c762b}
.about-purpose-icon.green{background:#eaf2eb;color:#4e7656}
.about-purpose-item h3{margin:0 0 4px;color:#353b41;font-size:12px}
.about-purpose-item p{margin:0;color:#626d76;font-size:9px;line-height:1.65}
.about-purpose-arrow{color:#aa6955;transition:transform .2s ease}
.about-purpose-item:hover .about-purpose-arrow{transform:translateX(4px)}

.about-objectives{grid-template-columns:minmax(0,.78fr) minmax(0,1.22fr);gap:clamp(28px,5vw,68px);padding:clamp(25px,4vw,48px);border:1px solid #eddfd9;border-radius:26px 26px 26px 7px;background:linear-gradient(130deg,#f9f2ee,#fffaf7 62%,#f7eee8);box-shadow:0 18px 45px rgba(76,45,38,.06)}
.about-objectives-intro{align-content:center;gap:14px}
.about-objectives-intro h2{max-width:360px;font-size:clamp(32px,3.2vw,42px)}
.about-general-objective{position:relative;overflow:hidden;gap:15px;margin-top:10px;padding:20px;border:1px solid #e8d9d2;border-radius:17px;background:linear-gradient(145deg,#fff,#fbf2ed);box-shadow:0 12px 25px rgba(90,49,42,.06)}
.about-general-objective:after{position:absolute;right:-25px;bottom:-44px;width:110px;height:110px;border:1px solid #ead7ce;border-radius:50%;box-shadow:0 0 0 13px rgba(237,221,211,.4);content:''}
.about-general-index{display:grid;flex:none;width:40px;height:40px;place-items:center;border-radius:12px;background:#762a39;color:#fff;font-size:11px;font-weight:800}
.about-general-objective small{color:#91414a;font-size:8px;letter-spacing:1.2px}
.about-general-objective p{position:relative;z-index:1;margin:7px 0 0;color:#48525a;font-size:11px;line-height:1.75}
.about-specific-objectives{padding:4px 0 4px 24px;border:0;border-left:1px solid #dcc9c1;border-radius:0;background:transparent}
.about-objectives-heading{display:flex;align-items:center;justify-content:space-between;gap:15px;margin-bottom:8px}
.about-specific-objectives h3{margin:0;color:#4d2632;font-size:16px}
.about-objectives-heading>span{color:#9e6d5e;font-size:8px;font-weight:800;letter-spacing:1.2px}
.about-objective-row{position:relative;grid-template-columns:33px minmax(0,1fr) 12px;gap:12px;padding:12px 0;border-top:1px solid #eaddd8}
.about-objective-row>span{width:29px;height:29px;border:1px solid #e6d0c8;border-radius:10px;background:#fff;color:#8f3640;font-size:9px}
.about-objective-row b{color:#3a4249;font-size:11px}
.about-objective-row p{margin-top:4px;color:#626d75;font-size:9px}
.about-objective-row>i{width:7px;height:7px;margin:10px 0 0;border-radius:50%;background:#c66c4b;box-shadow:0 0 0 4px rgba(198,108,75,.12)}

.about-values{grid-template-columns:minmax(0,1.1fr) minmax(0,.9fr);gap:18px}
.about-value-card{position:relative;min-height:300px;overflow:hidden;align-content:space-between;gap:17px;padding:30px;border:0;border-radius:24px 24px 24px 7px;box-shadow:0 18px 38px rgba(66,41,38,.08)}
.mission-card{background:linear-gradient(135deg,#541a2a,#78293a 65%,#943f3b);color:white}
.vision-card{align-content:space-between;background:linear-gradient(145deg,#f7efe5,#fff9f3 60%,#f0e2d7)}
.about-value-topline{position:relative;z-index:1;display:flex;align-items:center;justify-content:space-between;color:#ffd5b5;font-size:8px;font-weight:800;letter-spacing:1.4px}
.vision-card .about-value-topline{color:#9b563f}
.about-value-topline svg{color:#ffc795}
.vision-card .about-value-topline svg{color:#b65c39}
.about-value-card .about-eyebrow{position:relative;z-index:1;margin:12px 0 -7px}
.mission-card .about-eyebrow{color:#f6b988}
.vision-card .about-eyebrow{color:#9c5847}
.about-value-card h2{position:relative;z-index:1;max-width:480px;margin:0;color:#fff;font-size:clamp(26px,3vw,36px);letter-spacing:-1px;line-height:1.18}
.vision-card h2{color:#4a2831}
.about-value-card>p:last-of-type{position:relative;z-index:1;max-width:510px;margin:0;color:#f2dcda;font-size:11px;line-height:1.8}
.vision-card>p:last-of-type{color:#59636b}
.about-value-orbit{position:absolute;right:-72px;bottom:-130px;width:280px;height:280px;border:1px solid rgba(255,255,255,.2);border-radius:50%;box-shadow:0 0 0 20px rgba(255,255,255,.035),0 0 0 42px rgba(255,255,255,.025)}
.vision-card .about-value-orbit{right:-85px;border-color:rgba(131,71,55,.16);box-shadow:0 0 0 20px rgba(131,71,55,.035),0 0 0 42px rgba(131,71,55,.025)}

.about-feature-heading,.about-team-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:32px}
.about-feature-heading h2,.about-team-heading h2{margin:0;color:#4c202d;font-size:clamp(32px,4vw,48px);letter-spacing:-1.8px;line-height:1.1}
.about-feature-heading h2 em{color:#b95338}
.about-feature-heading>.about-section-lead,.about-team-heading>.about-section-lead{max-width:390px;margin:0 0 4px;color:#5b6670;font-size:12px;line-height:1.8}
.about-feature-showcase{display:grid;grid-template-columns:repeat(12,minmax(0,1fr));grid-auto-rows:minmax(158px,auto);gap:14px}
.about-feature-card{position:relative;display:grid;grid-template-columns:1fr 18px;grid-template-rows:auto 1fr;align-items:start;gap:14px 12px;min-height:170px;padding:22px;border:1px solid #e8dfdb;border-radius:20px 20px 20px 6px;background:linear-gradient(145deg,#fff,#fcf8f6);box-shadow:0 9px 22px rgba(60,40,36,.045);transition:transform .22s ease,border-color .22s ease,box-shadow .22s ease}
.about-feature-card:before{position:absolute;top:0;left:22px;width:36px;height:3px;border-radius:0 0 4px 4px;background:#8b2d3a;content:''}
.about-feature-card.feature-1{grid-column:span 7;grid-row:span 2;grid-template-rows:auto auto 1fr;min-height:350px;border-radius:24px 24px 24px 7px;background:radial-gradient(circle at 100% 100%,rgba(245,217,206,.5),transparent 40%),linear-gradient(145deg,#fff,#faf2ee)}
.about-feature-card.feature-1:before{background:#8b2d3a}
.about-feature-card.feature-2{grid-column:span 5;border-radius:20px 20px 6px 20px;background:linear-gradient(145deg,#f5f8f7,#fff)}
.about-feature-card.feature-2:before{background:#418075}
.about-feature-card.feature-3{grid-column:span 5;border-radius:20px 6px 20px 20px;background:linear-gradient(145deg,#fcf5f1,#fff)}
.about-feature-card.feature-3:before{background:#c16a42}
.about-feature-card.feature-4{grid-column:span 5;min-height:155px;border-radius:6px 20px 20px 20px;background:linear-gradient(145deg,#fbf8ef,#fff)}
.about-feature-card.feature-4:before{background:#aa8539}
.about-feature-card.feature-5{grid-column:span 4;min-height:155px;border-radius:20px 20px 6px 20px;background:linear-gradient(145deg,#f2f6f1,#fff)}
.about-feature-card.feature-5:before{background:#598268}
.about-feature-card.feature-6{grid-column:span 3;min-height:155px;border-radius:20px 6px 20px 20px;background:linear-gradient(145deg,#f5f2f8,#fff)}
.about-feature-card.feature-6:before{background:#765b89}
.about-feature-card:hover{transform:translateY(-4px);border-color:#d6aaa2;box-shadow:0 17px 32px rgba(80,39,41,.1)}
.about-feature-card-head{display:flex;grid-column:1/-1;align-items:center;justify-content:space-between}
.about-feature-card-head>small{color:#9b7770;font-size:8px;font-weight:800;letter-spacing:1.1px}
.about-feature-icon{width:45px;height:45px;border-radius:15px}
.about-feature-card>div:nth-child(2){grid-column:1}
.about-feature-card h3{margin:0 0 7px;color:#353b42;font-size:15px;line-height:1.35}
.about-feature-card p{max-width:440px;margin:0;color:#59656e;font-size:10px;line-height:1.75}
.about-feature-arrow{grid-column:2;grid-row:2;margin:4px 0 0;color:#9d5a4d}
.about-feature-visual{grid-column:1/-1;align-self:end;margin-top:10px;padding:15px 16px 13px;border:1px solid #eadbd4;border-radius:17px;background:rgba(255,255,255,.78);box-shadow:0 12px 28px rgba(62,34,32,.07)}
.about-feature-visual-label{color:#8e5b50;font-size:7px;font-weight:800;letter-spacing:1.2px}
.about-feature-visual-columns{display:flex;height:72px;align-items:end;gap:7px;margin-top:10px;padding:0 3px 4px;border-bottom:1px solid #e8dcd7}
.about-feature-visual-columns i{flex:1;min-width:4px;border-radius:4px 4px 1px 1px;background:linear-gradient(180deg,#d4865f,#9e3841);opacity:.84}
.about-feature-visual-columns i:nth-child(3n){height:63%;background:linear-gradient(180deg,#dba26c,#b4644c)}
.about-feature-visual-columns i:nth-child(3n+1){height:82%}
.about-feature-visual-columns i:nth-child(3n+2){height:47%;background:linear-gradient(180deg,#c88361,#843342)}
.about-feature-visual-legend{display:flex;gap:17px;margin-top:9px;color:#7a6a67;font-size:7px;font-weight:700;letter-spacing:.6px}
.about-feature-note{padding:14px 16px;border-color:#e4e6dc;border-radius:12px;background:#f7f8f3;font-size:10px}

.about-access-heading{display:grid;grid-template-columns:minmax(0,1fr) minmax(250px,.65fr);align-items:end;gap:24px}
.about-access-heading .about-eyebrow{grid-column:1/-1;margin-bottom:-10px}
.about-access-heading h2{max-width:600px;margin:0;color:#4b202d;font-size:clamp(28px,3vw,38px);letter-spacing:-1.2px;line-height:1.18}
.about-access-heading .about-section-lead{margin:0 0 3px}
.about-role-grid{gap:0;border:1px solid #e8ddda;border-radius:22px;overflow:hidden;background:#fff;box-shadow:0 16px 36px rgba(61,40,37,.055)}
.about-role-card{position:relative;display:grid;align-content:start;padding:28px 30px;border:0;border-radius:0;background:transparent;box-shadow:none}
.about-role-card+.about-role-card{border-left:1px solid #e9dfda}
.about-role-card:hover{transform:none;border-color:transparent;box-shadow:none}
.about-role-head{padding-bottom:17px;border-color:#eee7e3}
.about-role-head>span{border-radius:15px}
.about-role-card ul{gap:13px}
.about-role-card li{font-size:10px}
.about-role-tag{width:max-content;margin-top:3px}

.about-geography{grid-template-columns:minmax(0,.78fr) minmax(0,1.22fr);gap:clamp(28px,5vw,64px);padding:clamp(24px,4vw,44px);border:0;border-radius:26px 26px 26px 7px;background:linear-gradient(130deg,#f6eee8,#fff9f4 57%,#f6e8df);box-shadow:0 22px 48px rgba(79,45,37,.08)}
.about-geography-copy{gap:13px}
.about-geography-copy h2{font-size:clamp(30px,3.2vw,42px);line-height:1.12}
.about-geography-copy>p:not(.about-eyebrow){font-size:11px;line-height:1.8}
.about-purok-label{margin-top:6px;color:#74323b}
.about-purok-list{gap:6px}
.about-purok-list span{padding:7px 10px;border-color:#e6d7ce;border-radius:6px 10px 6px 10px;background:rgba(255,255,255,.76)}
.about-map-link{margin-top:7px;font-size:11px}
.about-map-card{border:1px solid #e2d6d0;border-radius:22px 22px 22px 7px;background:#fff;box-shadow:0 22px 42px rgba(53,42,37,.16),0 4px 0 #e7d8d1}
.about-map-header{padding:15px 17px;background:rgba(255,255,255,.96)}
.about-map-canvas{height:350px}
.about-map-foot{padding:12px 16px;font-size:9px}

.about-people{justify-items:stretch;gap:20px}
.about-team-heading{align-items:flex-end}
.about-team-heading h2{font-size:clamp(32px,3.8vw,46px)}
.about-contributor-layout{display:grid;grid-template-columns:minmax(0,.86fr) minmax(0,1.14fr);align-items:stretch;gap:20px}
.about-proponent-card{position:relative;display:grid;grid-template-columns:minmax(0,.82fr) minmax(0,1.18fr);align-items:stretch;gap:0;width:100%;min-height:440px;overflow:hidden;padding:0;border:1px solid #ead7d0;border-radius:24px 24px 24px 7px;background:linear-gradient(140deg,#f8eae4,#fff 64%);box-shadow:0 20px 42px rgba(69,38,37,.09)}
.about-proponent-photo-wrap{position:relative;min-height:100%;overflow:hidden;background:#e2cbc0}
.about-person-avatar{display:block}
.proponent-avatar{width:100%;height:100%;min-height:355px;border:0;border-radius:0;object-fit:cover;object-position:center 38%;filter:saturate(.91)}
.about-proponent-photo-wrap:after{position:absolute;inset:35% 0 0;background:linear-gradient(transparent,rgba(35,12,20,.56));content:''}
.about-proponent-photo-label{position:absolute;z-index:1;bottom:15px;left:17px;color:#fff;font-size:8px;font-weight:800;letter-spacing:1.2px}
.about-proponent-copy{display:flex;flex-direction:column;align-items:flex-start;justify-content:center;min-width:0;padding:27px 24px}
.about-proponent-copy>small{color:#9d5148;font-size:7px;font-weight:800;letter-spacing:1.1px;line-height:1.6}
.about-proponent-copy h3{margin:12px 0 7px;color:#40252e;font-size:clamp(18px,2vw,24px);letter-spacing:-.6px;line-height:1.2;overflow-wrap:anywhere}
.about-proponent-copy p{margin:0;color:#68717a;font-size:9px;line-height:1.6}
.about-proponent-rule{width:40px;height:2px;margin:18px 0;background:#bc6242}
.about-proponent-caption{display:flex;align-items:center;gap:7px;color:#87414a;font-size:9px;font-weight:700}
.about-proponent-mark{display:none}
.about-developer-area{display:grid;grid-template-rows:auto minmax(0,1fr);align-content:stretch;gap:12px;min-height:440px}
.about-developer-heading{display:flex;align-items:center;gap:9px;color:#8e6660;font-size:8px;font-weight:800;letter-spacing:1.2px}
.about-developer-heading i{height:1px;flex:1;background:#e3d8d2}
.about-developer-grid{grid-template-columns:1fr;grid-template-rows:repeat(2,minmax(0,1fr));gap:11px;width:100%;min-height:0}
.about-developer-card{grid-template-columns:144px minmax(0,1fr);height:100%;min-height:0;gap:17px;padding:9px;border-color:#e9dfdb;border-radius:24px 24px 24px 7px;background:linear-gradient(120deg,#fff,#fbf7f4);box-shadow:0 4px 0 #e7d9d3,0 12px 25px rgba(57,42,37,.07);transform:none}
.about-developer-card:hover{transform:translateY(-3px);border-color:#d5a5a0;box-shadow:0 5px 0 #d9b8b2,0 17px 29px rgba(80,39,41,.14)}
.about-developer-photo-wrap{position:relative;height:100%;min-width:0;min-height:0;overflow:hidden;border-radius:17px;background:#e9ded8}
.about-developer-card .developer-avatar{width:100%;height:100%;min-height:0;border:0;border-radius:17px;object-fit:cover;object-position:center 32%;filter:saturate(.88)}
.about-developer-photo-wrap>span{position:absolute;right:9px;bottom:9px;display:grid;width:25px;height:25px;place-items:center;border:1px solid rgba(255,255,255,.65);border-radius:8px;background:rgba(70,23,36,.72);color:#fff;font-size:8px;font-weight:800;backdrop-filter:blur(6px)}
.about-developer-card .about-person-copy{padding:10px 12px 10px 0}
.about-developer-card .about-person-copy>small{color:#a35948;font-size:7px;letter-spacing:1px;text-transform:uppercase}
.about-developer-card .about-person-copy h3{margin:0;color:#3e3036;font-size:16px}
.about-developer-card .about-person-copy p{color:#6b757d;font-size:9px}

.about-closing{position:relative;display:grid;grid-template-columns:62px minmax(0,1fr) auto;align-items:center;gap:22px;overflow:hidden;padding:36px 40px;border:1px solid #682536;border-radius:24px 24px 24px 7px;background:radial-gradient(ellipse at 100% 0,rgba(224,124,80,.2),transparent 34%),linear-gradient(115deg,#491725,#702436 67%,#8b3839);color:white;box-shadow:0 24px 55px rgba(61,21,32,.18)}
.about-closing-mark{position:relative;z-index:1;display:grid;width:58px;height:58px;place-items:center;border:1px solid rgba(255,255,255,.25);border-radius:19px;background:rgba(255,255,255,.1);color:#ffcca3;box-shadow:0 12px 25px rgba(30,8,16,.18);transform:rotate(-7deg)}
.about-closing>div:nth-child(2){position:relative;z-index:1}
.about-closing .about-eyebrow{color:#ffd3b4}
.about-closing>div:nth-child(2)>.about-eyebrow>span{background:#ffbf87}
.about-closing h2{margin:0;color:#fff;font-size:clamp(23px,3vw,36px);letter-spacing:-1px;line-height:1.16}
.about-closing h2 em{color:#f1b17e}
.about-closing>div:nth-child(2)>p:last-child{margin:9px 0 0;color:#f0d7d4;font-size:10px;line-height:1.7}
.about-closing-actions{position:relative;z-index:1;display:grid;gap:10px;justify-items:stretch;min-width:185px}
.about-closing-primary,.about-closing-secondary{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:43px;padding:0 14px;border:1px solid transparent;border-radius:10px;font-size:10px;font-weight:700;text-decoration:none;transition:transform .18s ease,background .18s ease}
.about-closing-primary{background:#fff;color:#732738;box-shadow:0 8px 18px rgba(32,8,17,.15)}
.about-closing-secondary{border-color:rgba(255,255,255,.3);color:#fff}
.about-closing-primary:hover,.about-closing-secondary:hover{transform:translateY(-2px)}
.about-closing-orbit{position:absolute;top:-150px;right:-125px;width:330px;height:330px;border:1px solid rgba(255,255,255,.13);border-radius:50%;box-shadow:0 0 0 25px rgba(255,255,255,.035),0 0 0 53px rgba(255,255,255,.025)}

:global(:is(.app-shell,.public-site).dark-mode .about-overview-heading){border-color:#34414d}
:global(:is(.app-shell,.public-site).dark-mode .about-overview-stamp){border-color:#51404a;color:#edaaa0}
:global(:is(.app-shell,.public-site).dark-mode .about-intro-copy h2),:global(:is(.app-shell,.public-site).dark-mode .about-feature-heading h2),:global(:is(.app-shell,.public-site).dark-mode .about-team-heading h2),:global(:is(.app-shell,.public-site).dark-mode .about-access-heading h2){color:#f2e2e1}
:global(:is(.app-shell,.public-site).dark-mode .about-intro-copy p),:global(:is(.app-shell,.public-site).dark-mode .about-feature-heading>.about-section-lead),:global(:is(.app-shell,.public-site).dark-mode .about-team-heading>.about-section-lead),:global(:is(.app-shell,.public-site).dark-mode .about-access-heading .about-section-lead){color:#bdc8d1}
:global(:is(.app-shell,.public-site).dark-mode .about-intro-visual){border-color:#394650;background:radial-gradient(circle at 100% 0,rgba(190,112,81,.16),transparent 44%),linear-gradient(145deg,#202c37,#1a2530);box-shadow:0 24px 55px rgba(0,0,0,.22)}
:global(:is(.app-shell,.public-site).dark-mode .about-intro-visual:before){border-color:#3a4651;box-shadow:0 0 0 18px rgba(50,62,72,.25),0 0 0 36px rgba(50,62,72,.15)}
:global(:is(.app-shell,.public-site).dark-mode .about-preview-toolbar){border-color:#3a4651;color:#d4b8b5}
:global(:is(.app-shell,.public-site).dark-mode .about-preview-title b){color:#edf1f3}
:global(:is(.app-shell,.public-site).dark-mode .about-visual-flow){border-color:#3a4651;background:#202c37}
:global(:is(.app-shell,.public-site).dark-mode .about-purpose-item){border-color:#3a4651}
:global(:is(.app-shell,.public-site).dark-mode .about-purpose-item h3),:global(:is(.app-shell,.public-site).dark-mode .about-objectives-heading h3){color:#e8edf2}
:global(:is(.app-shell,.public-site).dark-mode .about-purpose-item p){color:#bdc8d1}
:global(:is(.app-shell,.public-site).dark-mode .about-objectives){border-color:#3a4651;background:linear-gradient(130deg,#202b35,#18232d)}
:global(:is(.app-shell,.public-site).dark-mode .about-specific-objectives){border-color:#43515e}
:global(:is(.app-shell,.public-site).dark-mode .about-objective-row){border-color:#34414d}
:global(:is(.app-shell,.public-site).dark-mode .about-objective-row b){color:#e5ebf0}
:global(:is(.app-shell,.public-site).dark-mode .about-objective-row p){color:#b9c4cc}
:global(:is(.app-shell,.public-site).dark-mode .about-general-objective){border-color:#45515d;background:linear-gradient(145deg,#202c37,#26313a)}
:global(:is(.app-shell,.public-site).dark-mode .about-general-objective p){color:#d0d8de}
:global(:is(.app-shell,.public-site).dark-mode .about-specific-objectives h3){color:#f0dedf}
:global(:is(.app-shell,.public-site).dark-mode .about-value-card){border-color:#3a4651}
:global(:is(.app-shell,.public-site).dark-mode .vision-card){background:linear-gradient(145deg,#292a35,#1a2530)}
:global(:is(.app-shell,.public-site).dark-mode .vision-card h2){color:#f0e2e2}
:global(:is(.app-shell,.public-site).dark-mode .vision-card>p:last-of-type){color:#bdc8d1}
:global(:is(.app-shell,.public-site).dark-mode .about-feature-card){border-color:#3a4651;background:linear-gradient(145deg,#202c37,#1a2530)}
:global(:is(.app-shell,.public-site).dark-mode .about-feature-card h3){color:#e8edf2}
:global(:is(.app-shell,.public-site).dark-mode .about-feature-card p){color:#bdc8d1}
:global(:is(.app-shell,.public-site).dark-mode .about-feature-visual){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell,.public-site).dark-mode .about-feature-note){border-color:#3a4651;background:#202c37;color:#c3ccd4}
:global(:is(.app-shell,.public-site).dark-mode .about-role-grid){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell,.public-site).dark-mode .about-role-card+.about-role-card){border-color:#3a4651}
:global(:is(.app-shell,.public-site).dark-mode .about-geography){border-color:#3a4651;background:linear-gradient(130deg,#202b35,#18232d)}
:global(:is(.app-shell,.public-site).dark-mode .about-proponent-card),:global(:is(.app-shell,.public-site).dark-mode .about-developer-card){border-color:#3a4651;background:linear-gradient(135deg,#202c37,#1a2530);box-shadow:0 4px 0 #111b24,0 12px 25px rgba(0,0,0,.22)}
:global(:is(.app-shell,.public-site).dark-mode .about-proponent-copy h3),:global(:is(.app-shell,.public-site).dark-mode .about-developer-card .about-person-copy h3){color:#e8edf2}
:global(:is(.app-shell,.public-site).dark-mode .about-proponent-copy p),:global(:is(.app-shell,.public-site).dark-mode .about-developer-card .about-person-copy p){color:#bdc8d1}
:global(:is(.app-shell,.public-site).dark-mode .about-developer-heading){color:#d7b5b2}
:global(:is(.app-shell,.public-site).dark-mode .about-developer-heading i){background:#3a4651}

@media(max-width:1100px){
  .about-page{gap:64px}
  .about-page-public{padding:24px 24px 52px}
  .about-hero{grid-template-columns:minmax(0,1fr) minmax(300px,.8fr);padding:54px 42px 72px}
  .about-hero h1{font-size:clamp(43px,5.2vw,62px)}
  .about-purpose-statement{padding:32px}
  .about-objectives{gap:32px}
  .about-feature-card{padding:19px}
  .about-contributor-layout{grid-template-columns:minmax(0,.9fr) minmax(0,1.1fr);gap:14px}
  .about-proponent-card{grid-template-columns:.76fr 1.24fr}
  .about-proponent-copy{padding:22px 19px}
}
@media(max-width:760px){
  .about-page{gap:52px}
  .about-page-public{padding:20px 20px 42px}
  .about-hero{grid-template-columns:1fr;min-height:0;padding:42px 34px 70px}
  .about-hero-copy{max-width:640px}
  .about-hero h1{font-size:clamp(43px,8vw,64px)}
  .about-hero-art{min-height:290px;margin-top:5px}
  .about-hero-bottom{right:34px;left:34px;gap:8px;font-size:7px;letter-spacing:1px}
  .about-intro-layout,.about-purpose,.about-objectives,.about-geography{grid-template-columns:1fr}
  .about-intro-layout{gap:24px}
  .about-intro-visual{min-height:330px}
  .about-purpose{gap:20px}
  .about-purpose-statement{min-height:360px;padding:30px}
  .about-purpose-statement h2{max-width:560px}
  .about-purpose-list{padding:0 4px}
  .about-objectives{gap:24px;padding:28px}
  .about-specific-objectives{padding:0;border:0}
  .about-values{grid-template-columns:1fr 1fr}
  .about-value-card{min-height:280px;padding:24px}
  .about-feature-heading,.about-team-heading{align-items:flex-start;flex-direction:column;gap:14px}
  .about-feature-heading>.about-section-lead,.about-team-heading>.about-section-lead{max-width:600px}
  .about-feature-showcase{grid-template-columns:repeat(6,minmax(0,1fr));grid-auto-rows:minmax(145px,auto)}
  .about-feature-card.feature-1{grid-column:span 6;grid-row:span 1;min-height:320px}
  .about-feature-card.feature-2,.about-feature-card.feature-3,.about-feature-card.feature-4,.about-feature-card.feature-5,.about-feature-card.feature-6{grid-column:span 3}
  .about-access-heading{grid-template-columns:1fr;gap:12px}
  .about-access-heading .about-eyebrow{grid-column:1}
  .about-role-grid{grid-template-columns:1fr}
  .about-role-card+.about-role-card{border-top:1px solid #e9dfda;border-left:0}
  .about-geography{gap:22px}
  .about-contributor-layout{grid-template-columns:1fr;gap:22px}
  .about-proponent-card{grid-template-columns:minmax(0,.8fr) minmax(0,1.2fr);min-height:320px}
  .proponent-avatar{min-height:320px}
  .about-developer-area{grid-template-rows:auto auto;min-height:0}
  .about-developer-grid{grid-template-columns:1fr 1fr;grid-template-rows:auto;align-items:stretch}
  .about-developer-card{grid-template-columns:124px minmax(0,1fr);grid-template-rows:1fr;height:160px;min-height:0}
  .about-developer-photo-wrap{grid-column:1;grid-row:1;align-self:stretch;height:100%}
  .about-developer-card .developer-avatar{min-height:0}
  .about-developer-card .about-person-copy{padding:10px 12px 10px 0}
  .about-closing{grid-template-columns:52px minmax(0,1fr);padding:28px}
  .about-closing-mark{width:50px;height:50px}
  .about-closing-actions{grid-column:2;grid-template-columns:1fr 1fr;min-width:0}
}
@media(max-width:520px){
  .about-page{gap:39px}
  .about-page-public{padding:16px 16px 34px}
  .about-hero{gap:2px;padding:31px 22px 58px;border-radius:20px 20px 20px 6px}
  .about-hero h1{font-size:clamp(37px,10.5vw,49px);letter-spacing:-1.7px}
  .about-hero-subtitle{margin-top:16px;font-size:12px}
  .about-hero-description{font-size:10px}
  .about-hero-actions{align-items:stretch;flex-direction:column;margin-top:19px}
  .about-primary-link,.about-secondary-link{width:100%;min-height:45px}
  .about-hero-trust{align-items:flex-start;font-size:9px;line-height:1.5}
  .about-hero-art{min-height:230px;margin-top:0}
  .about-art-map{width:126px;height:126px;border-radius:36px}
  .about-art-map svg{width:55px}
  .about-art-pulse{top:12%;right:8%;width:55px;height:55px;border-radius:18px}
  .about-art-pulse svg{width:32px}
  .about-art-node{width:36px;height:36px}
  .node-one{left:4%}
  .about-art-label{bottom:-2%;left:-1%;gap:8px;padding:9px 10px}
  .about-art-label b{font-size:9px}
  .about-art-label small{font-size:7px}
  .about-art-pin{top:13%;left:19%}
  .about-hero-bottom{right:22px;left:22px;gap:6px;font-size:6px;letter-spacing:.55px}
  .about-hero-bottom i{width:3px;height:3px}
  .about-overview-heading{align-items:flex-start}
  .about-overview-heading .about-eyebrow{font-size:8px;letter-spacing:1px}
  .about-overview-stamp{padding:7px 8px;font-size:6px;letter-spacing:.7px}
  .about-intro-copy h2{font-size:29px}
  .about-intro-copy p{font-size:10px}
  .about-inline-link{font-size:10px}
  .about-intro-visual{min-height:0;gap:14px;padding:15px;border-radius:18px 18px 18px 6px}
  .about-preview-toolbar{flex-wrap:wrap;font-size:6px;letter-spacing:.7px}
  .about-preview-lock{font-size:6px}
  .about-preview-title b{font-size:15px}
  .about-visual-flow{gap:2px;padding:12px 4px}
  .about-flow-node{min-width:0;flex:1}
  .about-flow-icon{width:39px;height:39px;border-radius:13px}
  .about-flow-icon svg{width:17px}
  .about-flow-node b{font-size:8px}
  .about-flow-node small{font-size:6px}
  .about-flow-line svg{width:12px}
  .about-visual-foot{font-size:8px}
  .about-purpose-statement{min-height:360px;padding:24px 21px;border-radius:20px 20px 20px 6px}
  .about-purpose-statement h2{font-size:32px}
  .about-purpose-statement>p:not(.about-eyebrow){font-size:10px}
  .about-purpose-quote{margin-top:19px}
  .about-purpose-quote p{font-size:10px}
  .about-purpose-coordinate{font-size:7px}
  .about-purpose-item{grid-template-columns:22px 40px minmax(0,1fr) 15px;gap:8px;min-height:86px;padding:11px 0}
  .about-purpose-icon{width:38px;height:38px;border-radius:12px}
  .about-purpose-icon svg{width:19px}
  .about-purpose-item h3{font-size:10px}
  .about-purpose-item p{font-size:8px}
  .about-objectives{gap:20px;padding:21px 18px;border-radius:20px 20px 20px 6px}
  .about-objectives-intro h2{font-size:31px}
  .about-general-objective{gap:11px;padding:14px}
  .about-general-index{width:33px;height:33px;border-radius:10px;font-size:9px}
  .about-general-objective p{font-size:9px}
  .about-objectives-heading h3{font-size:14px}
  .about-objective-row{grid-template-columns:28px minmax(0,1fr) 10px;gap:8px}
  .about-objective-row b{font-size:9px}
  .about-objective-row p{font-size:8px}
  .about-values{grid-template-columns:1fr;gap:12px}
  .about-value-card{min-height:250px;padding:22px;border-radius:20px 20px 20px 6px}
  .about-value-card h2{font-size:26px}
  .about-value-card>p:last-of-type{font-size:10px}
  .about-feature-heading h2,.about-team-heading h2{font-size:34px}
  .about-feature-showcase{grid-template-columns:1fr;grid-auto-rows:auto;gap:11px}
  .about-feature-card.feature-1,.about-feature-card.feature-2,.about-feature-card.feature-3,.about-feature-card.feature-4,.about-feature-card.feature-5,.about-feature-card.feature-6{grid-column:1;grid-row:auto;min-height:0;padding:17px;border-radius:17px 17px 17px 6px}
  .about-feature-card.feature-1{min-height:275px;grid-template-rows:auto auto 1fr}
  .about-feature-card h3{font-size:13px}
  .about-feature-card p{font-size:9px}
  .about-feature-visual{padding:12px}
  .about-feature-visual-columns{height:54px}
  .about-feature-visual-legend{gap:11px;font-size:6px}
  .about-feature-note{align-items:flex-start;font-size:9px}
  .about-access-heading h2{font-size:29px}
  .about-role-card{padding:20px}
  .about-role-card li{font-size:9px}
  .about-geography{gap:17px;padding:20px 17px;border-radius:20px 20px 20px 6px}
  .about-geography-copy h2{font-size:30px}
  .about-geography-copy>p:not(.about-eyebrow){font-size:9px}
  .about-purok-list span{font-size:8px}
  .about-map-card{border-radius:17px 17px 17px 6px}
  .about-map-canvas{height:235px}
  .about-map-header{align-items:flex-start;flex-direction:column;padding:12px}
  .about-map-header small{padding-left:16px}
  .about-map-foot{gap:10px;padding:9px 12px;font-size:7px}
  .about-people{gap:18px}
  .about-contributor-layout{gap:17px}
  .about-proponent-card{grid-template-columns:1fr;min-height:0;border-radius:18px 18px 18px 6px}
  .about-proponent-photo-wrap{height:250px;min-height:0}
  .proponent-avatar{height:100%;min-height:0;object-position:center 32%}
  .about-proponent-copy{padding:19px}
  .about-proponent-copy h3{font-size:21px}
  .about-developer-heading{font-size:7px}
  .about-developer-grid{grid-template-columns:1fr;gap:10px}
  .about-developer-card{grid-template-columns:100px minmax(0,1fr);grid-template-rows:1fr;height:130px;min-height:0;padding:7px;border-radius:17px 17px 17px 5px}
  .about-developer-photo-wrap{grid-column:1;grid-row:1;align-self:stretch;height:100%;border-radius:13px}
  .about-developer-card .developer-avatar{min-height:0;border-radius:13px}
  .about-developer-card .about-person-copy{padding:8px 8px 8px 0}
  .about-developer-card .about-person-copy h3{font-size:13px}
  .about-developer-card .about-person-copy p{font-size:8px}
  .about-closing{grid-template-columns:1fr;gap:13px;padding:23px 20px;border-radius:20px 20px 20px 6px}
  .about-closing-mark{width:45px;height:45px;border-radius:14px}
  .about-closing h2{font-size:27px}
  .about-closing>div:nth-child(2)>p:last-child{font-size:9px}
  .about-closing-actions{grid-column:1;grid-template-columns:1fr;gap:8px}
  .about-closing-primary,.about-closing-secondary{min-height:42px}
}
@media(prefers-reduced-motion:no-preference){
  @supports (animation-timeline:view()){
    .about-page>.about-section,.about-page>.about-closing{animation:about-enter .7s ease-out both;animation-timeline:view();animation-range:entry 0% entry 24%}
  }
}
@media(prefers-reduced-motion:reduce){
  .about-page *, .about-page *:before, .about-page *:after{scroll-behavior:auto!important;transition:none!important}
  .about-developer-card:hover,.about-feature-card:hover,.about-purpose-item:hover .about-purpose-arrow,.about-primary-link:hover,.about-secondary-link:hover,.about-closing-primary:hover,.about-closing-secondary:hover{transform:none}
}
@keyframes about-enter{from{opacity:.35;transform:translateY(14px)}to{opacity:1;transform:translateY(0)}}
</style>
