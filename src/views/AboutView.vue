<script setup lang="ts">
import { computed, ref } from 'vue'
import type { Component } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import {
  Activity, ArrowRight, BookOpen, CalendarDays, Check, ChevronRight,
  ClipboardList, ExternalLink, HeartPulse, House, Layers, MapPin, MapPinned,
  ShieldCheck, Stethoscope, Users,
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
    title: 'Health dashboard',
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
const mapElement = ref<HTMLElement | null>(null)
const { loading: mapLoading, error: mapError } = usePublicAreaMap(mapElement)
</script>

<template>
  <main class="about-page" :class="{ 'about-page-public': !isAppView }">
    <section class="about-hero">
      <div class="about-hero-copy">
        <p class="about-eyebrow"><span></span>BARANGAY SAN JUAN · TABACO CITY</p>
        <h2>About the Barangay San Juan NCD Monitoring and Health Mapping System</h2>
        <p class="about-hero-subtitle">A Geographic Information System for Monitoring, Mapping, and Understanding Non-Communicable Diseases in Barangay San Juan, Tabaco City, Albay.</p>
        <p class="about-hero-description">A community health platform connecting authorized health records with geographic context—helping local health personnel organize information and better understand community needs.</p>
        <div class="about-hero-actions">
          <RouterLink class="about-primary-link" :to="ncdInformationPath">Explore health information <ArrowRight :size="16" /></RouterLink>
          <RouterLink class="about-secondary-link" :to="healthMapPath">View community map <MapPin :size="16" /></RouterLink>
        </div>
        <div class="about-hero-trust"><ShieldCheck :size="16" /><span>Designed for authorized community health personnel</span></div>
      </div>
      <div class="about-hero-art" aria-hidden="true">
        <div class="about-art-grid"></div>
        <div class="about-art-ring ring-large"></div>
        <div class="about-art-ring ring-small"></div>
        <div class="about-art-map"><MapPinned :size="70" stroke-width="1.25" /></div>
        <div class="about-art-pulse"><HeartPulse :size="40" stroke-width="1.5" /></div>
        <div class="about-art-node node-one"><House :size="18" /></div>
        <div class="about-art-node node-two"><Activity :size="18" /></div>
        <div class="about-art-label"><span class="about-label-dot"></span><span><b>Community health</b><small>Information · Monitoring · Place</small></span></div>
        <span class="about-art-pin"><MapPin :size="23" fill="currentColor" /></span>
      </div>
      <div class="about-hero-bottom" aria-hidden="true">
        <span>HEALTH</span><i></i><span>GEOGRAPHY</span><i></i><span>COMMUNITY</span>
      </div>
    </section>

    <section class="about-intro about-section" id="about-system">
      <div class="about-section-heading">
        <p class="about-eyebrow"><span></span>THE PLATFORM</p>
        <h2>Health information, connected to place</h2>
      </div>
      <div class="about-intro-layout">
        <div class="about-intro-copy">
          <p>The Barangay San Juan NCD Monitoring and Health Mapping System is a web-based platform designed to support the monitoring, management, and geographic visualization of Non-Communicable Diseases (NCDs) within Barangay San Juan, Tabaco City, Albay.</p>
          <p>The system integrates household information, NCD records, geographic mapping, and data analytics into a centralized platform. It enables authorized barangay health personnel to maintain health records, visualize household locations, monitor disease distribution, and generate meaningful information that supports community health monitoring.</p>
          <p>Through the integration of Geographic Information System (GIS) technology and digital health records, the platform aims to improve the organization, accessibility, and understanding of community-level NCD information.</p>
        </div>
        <aside class="about-intro-visual">
          <div class="about-intro-visual-head"><span class="about-window-dots"><i></i><i></i><i></i></span><span>COMMUNITY HEALTH SYSTEM</span></div>
          <div class="about-visual-flow">
            <div class="about-flow-node"><span class="about-flow-icon maroon"><House :size="21" /></span><b>Households</b><small>Organized references</small></div>
            <span class="about-flow-line"><ArrowRight :size="17" /></span>
            <div class="about-flow-node"><span class="about-flow-icon orange"><HeartPulse :size="21" /></span><b>NCD records</b><small>Authorized monitoring</small></div>
            <span class="about-flow-line"><ArrowRight :size="17" /></span>
            <div class="about-flow-node"><span class="about-flow-icon green"><MapPinned :size="21" /></span><b>GIS map</b><small>Geographic context</small></div>
          </div>
          <div class="about-visual-foot"><ShieldCheck :size="16" /><span>Role-based access · Protected health information</span></div>
        </aside>
      </div>
    </section>

    <section class="about-purpose about-section" id="purpose">
      <header class="about-section-heading about-centered-heading">
        <p class="about-eyebrow"><span></span>WHY IT MATTERS</p>
        <h2>Why Was This System Developed?</h2>
        <p>Non-Communicable Diseases are among the important public health concerns that require continuous monitoring and proper management. Organizing household health information and understanding where cases are geographically distributed can help support more informed community health activities.</p>
        <p>This system was developed to provide Barangay San Juan with a centralized digital platform for organizing NCD records, visualizing their geographic distribution, and presenting useful health statistics. It aims to support authorized health personnel in monitoring community health conditions and identifying areas that require greater attention.</p>
      </header>
      <div class="about-purpose-grid">
        <article v-for="(card, index) in purposeCards" :key="card.title" class="about-purpose-card">
          <span class="about-card-number">{{ String(index + 1).padStart(2, '0') }}</span>
          <span class="about-purpose-icon" :class="card.accent"><component :is="card.icon" :size="23" /></span>
          <h3>{{ card.title }}</h3>
          <p>{{ card.description }}</p>
        </article>
      </div>
    </section>

    <section class="about-objectives about-section">
      <div class="about-objectives-intro">
        <p class="about-eyebrow"><span></span>OUR DIRECTION</p>
        <h2>Objectives of the system</h2>
        <p class="about-section-lead">A focused set of goals guides the way the platform supports community-level health monitoring.</p>
        <div class="about-general-objective">
          <span class="about-general-icon"><Check :size="18" /></span>
          <div><small>GENERAL OBJECTIVE</small><p>{{ projectGeneralObjective }}</p></div>
        </div>
      </div>
      <div class="about-specific-objectives">
        <h3>Specific objectives</h3>
        <article v-for="(objective, index) in projectSpecificObjectives" :key="objective.title" class="about-objective-row">
          <span>{{ String(index + 1).padStart(2, '0') }}</span>
          <div><b>{{ objective.title }}</b><p>{{ objective.description }}</p></div>
          <Check :size="16" />
        </article>
      </div>
    </section>

    <section class="about-features about-section" id="features">
      <header class="about-section-heading">
        <p class="about-eyebrow"><span></span>TOOLS FOR COMMUNITY HEALTH</p>
        <h2>What the System Offers</h2>
        <p class="about-section-lead">Purpose-built modules help authorized teams move from organized records to useful community-level insight.</p>
      </header>
      <div class="about-feature-grid">
        <article v-for="feature in systemFeatures" :key="feature.title" class="about-feature-card">
          <span class="about-feature-icon" :class="feature.accent"><component :is="feature.icon" :size="22" /></span>
          <div><h3>{{ feature.title }}</h3><p>{{ feature.description }}</p></div>
          <ArrowRight :size="17" class="about-feature-arrow" />
        </article>
      </div>
      <p class="about-feature-note"><ShieldCheck :size="16" />Sensitive household and health details are available only through the authenticated application and its role permissions.</p>
    </section>

    <section class="about-users about-section">
      <header class="about-section-heading about-centered-heading">
        <p class="about-eyebrow"><span></span>ACCESS WITH PURPOSE</p>
        <h2>Designed for Authorized Community Health Personnel</h2>
        <p class="about-section-lead">The application has two roles, each with access suited to its responsibilities.</p>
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
        <p class="about-eyebrow"><span></span>LOCAL CONTEXT</p>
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

    <section class="about-values about-section">
      <article class="about-value-card mission-card">
        <span class="about-value-icon"><HeartPulse :size="23" /></span>
        <p class="about-eyebrow">OUR MISSION</p>
        <h2>{{ projectMission.heading }}</h2>
        <p>{{ projectMission.description }}</p>
      </article>
      <article class="about-value-card vision-card">
        <span class="about-value-icon"><MapPinned :size="23" /></span>
        <p class="about-eyebrow">OUR VISION</p>
        <h2>{{ projectVision.heading }}</h2>
        <p>{{ projectVision.description }}</p>
      </article>
    </section>

    <section class="about-people about-section" id="people">
      <header class="about-section-heading about-centered-heading">
        <p class="about-eyebrow"><span></span>THE PROJECT TEAM</p>
        <h2>Meet the People Behind the Project</h2>
        <p class="about-section-lead">The individuals behind the conceptualization, development, and implementation of the Barangay San Juan NCD Monitoring and Health Mapping System.</p>
      </header>
      <article class="about-proponent-card">
        <div class="about-person-avatar proponent-avatar" role="img" :aria-label="`Initials ${projectProponent.initials} for project proponent ${projectProponent.name}`">
          <span>{{ projectProponent.initials }}</span>
        </div>
        <div class="about-person-copy"><small>PROJECT PROPONENT</small><h3>{{ projectProponent.name }}</h3><p>{{ projectProponent.role }}</p></div>
        <span class="about-proponent-mark"><HeartPulse :size="22" /></span>
      </article>
      <div class="about-developer-grid">
        <article v-for="developer in projectDevelopers" :key="developer.name" class="about-developer-card">
          <div class="about-person-avatar developer-avatar" role="img" :aria-label="`Initials ${developer.initials} for developer ${developer.name}`">
            <span>{{ developer.initials }}</span>
          </div>
          <div class="about-person-copy"><small>DEVELOPER</small><h3>{{ developer.name }}</h3><p>{{ developer.role }}</p></div>
        </article>
      </div>
      <p class="about-photo-note">Initials are shown because approved project portraits were not provided.</p>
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
.proponent-avatar{width:96px;height:96px;border-radius:27px}
.proponent-avatar>span{width:70px;height:70px;border-radius:23px;font-size:20px}
.about-person-copy{display:grid;gap:7px;min-width:0}
.about-person-copy>small{color:#94414a;font-size:9px;font-weight:800;letter-spacing:1.1px}
.about-person-copy h3{margin:0;color:#3c3438;font-size:20px;line-height:1.3}
.about-person-copy p{margin:0;color:#63707a;font-size:11px;line-height:1.5}
.about-proponent-mark{display:grid;width:46px;height:46px;place-items:center;border-radius:15px;background:#f8e9e7;color:#a33c42}
.about-developer-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:18px;width:min(920px,100%)}
.about-developer-card{display:grid;grid-template-columns:72px minmax(0,1fr);align-items:center;gap:16px;min-height:130px;padding:20px;border:1px solid var(--about-line);border-radius:17px;background:#fff;box-shadow:0 7px 20px rgba(57,42,37,.04);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.about-developer-card:hover,.about-proponent-card:hover{transform:translateY(-3px);border-color:#d5a5a0;box-shadow:0 13px 28px rgba(80,39,41,.09)}
.about-developer-card .developer-avatar{width:68px;height:68px;border-radius:20px}
.about-developer-card .developer-avatar>span{width:50px;height:50px;border-radius:16px;font-size:15px}
.about-developer-card .about-person-copy h3{font-size:16px}
.about-photo-note{max-width:920px;margin:0;color:#69737a;font-size:10px;line-height:1.6;text-align:center}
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
:global(:is(.app-shell, .public-site).dark-mode .about-person-copy p),
:global(:is(.app-shell, .public-site).dark-mode .about-photo-note){color:#b4c0c9}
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
:global(:is(.app-shell, .public-site).dark-mode .about-photo-note svg){color:#a7c7ad}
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
  .about-developer-card .developer-avatar>span{width:44px;height:44px;border-radius:14px;font-size:14px}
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
  .about-developer-card .developer-avatar>span{width:40px;height:40px;border-radius:13px;font-size:13px}
  .about-developer-card .about-person-copy h3{font-size:14px}
  .about-geography{padding:19px}
  .about-map-canvas{height:250px}
  .about-map-header{align-items:flex-start;flex-direction:column}
  .about-map-header small{padding-left:16px}
  .about-value-card{min-height:0;padding:20px}
}
</style>
