<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import type { Component } from 'vue'
import { RouterLink } from 'vue-router'
import {
  Activity, Apple, ArrowRight, BookOpen, Building2, CalendarDays, Check,
  ClipboardList, Clock3, Database, Droplets, Dumbbell, HeartPulse, House,
  Lightbulb, Mail, MapPin, MapPinned, Phone, Ribbon, ShieldCheck,
  Stethoscope, Users, Wind,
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
import {
  fetchHealthArticles,
  fetchHealthInformationCategories,
  type HealthArticle,
  type HealthInformationCategory,
} from '../services/content'
import {
  fetchContactOffice,
  fetchContactPeople,
  type ContactOffice,
  type ContactPerson,
} from '../services/contactDirectory'

const mapElement = ref<HTMLElement | null>(null)
const { loading: mapLoading, error: mapError } = usePublicAreaMap(mapElement, { interactive: false })
const educationLoading = ref(true)
const educationError = ref('')
const articles = ref<HealthArticle[]>([])
const categories = ref<HealthInformationCategory[]>([])
const contactsLoading = ref(true)
const contactsError = ref('')
const contacts = ref<ContactPerson[]>([])
const office = ref<ContactOffice | null>(null)
const failedContactPhotos = ref(new Set<number>())
const failedArticleImages = ref(new Set<number>())
const categoryIcons: Record<string, Component> = {
  hypertension: Activity,
  diabetes: Droplets,
  'heart-disease': HeartPulse,
  'kidney-disease': ShieldCheck,
  cancer: Ribbon,
  'chronic-respiratory-disease': Wind,
  'healthy-eating': Apple,
  'physical-activity': Dumbbell,
  'tobacco-cessation': ShieldCheck,
  'alcohol-awareness': Activity,
  'weight-management': HeartPulse,
  'regular-checkups': CalendarDays,
  'stress-management': Lightbulb,
}

const publishedArticles = computed(() => articles.value
  .filter(article => article.is_published && !article.archived_at))
const featuredArticles = computed(() => publishedArticles.value
  .filter(article => article.is_featured)
  .slice(0, 3))
const diseaseCategories = computed(() => categories.value
  .filter(category => category.kind === 'disease' && category.is_active)
  .slice(0, 6))
const healthTopics = computed(() => categories.value
  .filter(category => category.kind === 'topic' && category.is_active)
  .slice(0, 6))
const publishedContacts = computed(() => contacts.value
  .filter(person => person.is_active && person.is_published)
  .sort((left, right) => left.display_order - right.display_order || left.full_name.localeCompare(right.full_name)))
const captain = computed(() => publishedContacts.value.find(person => person.position === 'barangay_captain') ?? null)
const nurse = computed(() => publishedContacts.value.find(person => person.position === 'barangay_nurse') ?? null)
const primaryContacts = computed(() => [captain.value, nurse.value]
  .filter((person): person is ContactPerson => Boolean(person)))
const healthWorkers = computed(() => publishedContacts.value.filter(person => person.position === 'barangay_health_worker'))

const featureCards = [
  {
    title: 'Dashboard',
    description: 'Role-authorized summaries help health teams review community monitoring activity.',
    icon: Activity,
    path: '/app',
    tone: 'maroon',
    requiresAuth: true,
  },
  {
    title: 'Community Health Map',
    description: 'Public boundary layers provide context; protected household points require authorized access.',
    icon: MapPinned,
    path: '/app/health-map',
    tone: 'orange',
    requiresAuth: true,
  },
  {
    title: 'Analytics and Reports',
    description: 'Review aggregate health summaries and permitted reports inside the secured application.',
    icon: Database,
    path: '/app',
    tone: 'blue',
    requiresAuth: true,
  },
  {
    title: 'Household Management',
    description: 'Use authorized household references with map-linked health monitoring workflows.',
    icon: House,
    path: '/app/ncd-records',
    tone: 'green',
    requiresAuth: true,
  },
  {
    title: 'NCD Record Management',
    description: 'Authorized Barangay Nurses can manage NCD records and follow-up information.',
    icon: ClipboardList,
    path: '/app/ncd-records',
    tone: 'red',
    requiresAuth: true,
  },
  {
    title: 'NCD Information Center',
    description: 'Read published information about NCDs, prevention, treatment, and healthy habits.',
    icon: BookOpen,
    path: '/ncd-information',
    tone: 'gold',
    requiresAuth: false,
  },
]

function phoneHref(number?: string | null) {
  if (!number?.trim()) return ''
  const sanitized = number.trim().replace(/[^\d+*#;,]/g, '')
  return /\d/.test(sanitized) ? `tel:${sanitized}` : ''
}

function contactPhotoAvailable(person: ContactPerson) {
  return Boolean(person.image_url && !failedContactPhotos.value.has(person.id))
}

function articleImageAvailable(article: HealthArticle) {
  return Boolean(article.image_url && !failedArticleImages.value.has(article.id))
}

function categoryIcon(category: HealthInformationCategory) {
  return categoryIcons[category.slug] ?? HeartPulse
}

async function loadEducation() {
  educationLoading.value = true
  educationError.value = ''
  try {
    const [articleRows, categoryRows] = await Promise.all([
      fetchHealthArticles(),
      fetchHealthInformationCategories(),
    ])
    articles.value = articleRows
    categories.value = categoryRows
  } catch (loadError) {
    educationError.value = loadError instanceof Error
      ? loadError.message
      : 'Published health education content is temporarily unavailable.'
  } finally {
    educationLoading.value = false
  }
}

async function loadContacts() {
  contactsLoading.value = true
  contactsError.value = ''
  try {
    const [peopleRows, officeRow] = await Promise.all([
      fetchContactPeople(),
      fetchContactOffice(),
    ])
    contacts.value = peopleRows
    office.value = officeRow
  } catch (loadError) {
    contactsError.value = loadError instanceof Error
      ? loadError.message
      : 'Published contact information is temporarily unavailable.'
  } finally {
    contactsLoading.value = false
  }
}

onMounted(() => {
  void loadEducation()
  void loadContacts()
})
</script>

<template>
  <div class="public-landing">
    <section id="home" class="landing-hero">
      <div class="landing-hero-inner">
        <div class="landing-hero-copy">
          <p class="landing-eyebrow"><span></span>BARANGAY SAN JUAN · TABACO CITY, ALBAY</p>
          <h1>Barangay San Juan <em>NCD Monitoring</em> and Health Mapping System</h1>
          <p class="landing-hero-subtitle">Promoting a Healthier Community Through Digital Health Monitoring and Geographic Information Systems.</p>
          <p class="landing-hero-description">A digital platform designed to support community-level monitoring of Non-Communicable Diseases through organized health records, geographic visualization, and meaningful health information.</p>
          <div class="landing-hero-actions">
            <a class="landing-primary-button" href="#about-preview">Explore the System <ArrowRight :size="17" /></a>
            <RouterLink class="landing-secondary-button" to="/login">Sign In</RouterLink>
          </div>
          <div class="landing-trust-line"><ShieldCheck :size="17" /><span>Public health information is open. Personal health records stay protected.</span></div>
        </div>
        <div class="landing-map-card">
          <div class="landing-map-card-head">
            <div><span class="landing-map-dot" :class="{ loading: mapLoading, error: mapError }"></span><b>Barangay San Juan</b></div>
            <small>PUBLIC AREA MAP</small>
          </div>
          <div ref="mapElement" class="landing-map-canvas" role="img" aria-label="Public map of Barangay San Juan showing geographic boundary and roads"></div>
          <div v-if="mapLoading" class="landing-map-status"><span class="landing-spinner"></span>Loading public geographic layers…</div>
          <div v-else-if="mapError" class="landing-map-status map-failure"><MapPin :size="16" />{{ mapError }}</div>
          <div class="landing-map-card-foot">
            <span><i class="map-boundary-key"></i>Barangay boundary</span><span><i class="map-road-key"></i>Road network</span>
          </div>
          <p class="landing-map-privacy">Public geographic layers only. No household locations or patient data are displayed.</p>
        </div>
      </div>
      <div class="landing-hero-bottom" aria-hidden="true"><span>COMMUNITY HEALTH</span><i></i><span>GEOGRAPHIC INSIGHT</span><i></i><span>INFORMED ACTION</span></div>
    </section>

    <section id="about-preview" class="landing-section landing-about">
      <div class="landing-section-heading">
        <p class="landing-eyebrow"><span></span>ABOUT THE SYSTEM</p>
        <h2>Health information, connected to place.</h2>
        <p>The Barangay San Juan system supports authorized community health personnel with organized records, geographic context, and accessible NCD education.</p>
      </div>
      <div class="landing-about-grid">
        <article class="landing-about-card landing-purpose-card">
          <span class="landing-icon-box maroon"><HeartPulse :size="22" /></span>
          <h3>Purpose of the system</h3>
          <p>Support local NCD monitoring with a centralized digital platform that connects health records, geographic information, and useful community health knowledge.</p>
          <div class="landing-objective"><small>GENERAL OBJECTIVE</small><p>{{ projectGeneralObjective }}</p></div>
          <div class="landing-objectives-list">
            <small>SPECIFIC OBJECTIVES</small>
            <ul><li v-for="objective in projectSpecificObjectives.slice(0, 3)" :key="objective.title">{{ objective.title }}</li></ul>
          </div>
          <div class="landing-intended-users"><small>INTENDED USERS</small><p>Administrator and Barangay Nurse</p></div>
          <RouterLink class="landing-text-link" to="/about">Learn more about the system <ArrowRight :size="15" /></RouterLink>
        </article>
        <article class="landing-about-card">
          <span class="landing-icon-box orange"><MapPinned :size="22" /></span>
          <p class="landing-card-kicker">OUR MISSION</p>
          <h3>{{ projectMission.heading }}</h3>
          <p>{{ projectMission.description }}</p>
        </article>
        <article class="landing-about-card">
          <span class="landing-icon-box gold"><Users :size="22" /></span>
          <p class="landing-card-kicker">OUR VISION</p>
          <h3>{{ projectVision.heading }}</h3>
          <p>{{ projectVision.description }}</p>
        </article>
      </div>
      <div class="landing-team">
        <div class="landing-team-heading"><div><p class="landing-eyebrow"><span></span>PROJECT TEAM</p><h3>Created for the community</h3></div><RouterLink class="landing-text-link" to="/about">Meet the project team <ArrowRight :size="15" /></RouterLink></div>
        <div class="landing-team-grid">
          <article class="landing-team-card">
            <div class="landing-person-placeholder" role="img" :aria-label="`Portrait placeholder for project proponent ${projectProponent.name}`"><span>{{ projectProponent.initials }}</span><small>PHOTO<br>NOT PROVIDED</small></div>
            <div><small>PROJECT PROPONENT</small><b>{{ projectProponent.name }}</b><span>{{ projectProponent.role }}</span></div>
          </article>
          <article v-for="person in projectDevelopers" :key="person.name" class="landing-team-card">
            <div class="landing-person-placeholder" role="img" :aria-label="`Portrait placeholder for developer ${person.name}`"><span>{{ person.initials }}</span><small>PHOTO<br>NOT PROVIDED</small></div>
            <div><small>DEVELOPER</small><b>{{ person.name }}</b><span>{{ person.role }}</span></div>
          </article>
        </div>
        <p class="landing-photo-note">Contributor photographs were not included in the repository assets. These placeholders will be replaced when verified portraits are provided.</p>
      </div>
    </section>

    <section id="ncd-preview" class="landing-section landing-education">
      <div class="landing-section-heading landing-section-heading-row">
        <div><p class="landing-eyebrow"><span></span>LEARN · PREVENT · MANAGE</p><h2>Understanding Non-Communicable Diseases</h2></div>
        <RouterLink class="landing-outline-link" to="/ncd-information">Explore NCD Information <ArrowRight :size="16" /></RouterLink>
      </div>
      <div class="landing-ncd-intro">
        <span><HeartPulse :size="26" /></span>
        <div><b>What are NCDs?</b><p>Non-Communicable Diseases are long-term health conditions that are not spread from person to person. Lifestyle, genetics, and environment can influence them. Prevention, regular screening, and early detection can help people make informed decisions with health professionals.</p></div>
        <span class="landing-ncd-reminder"><ShieldCheck :size="15" />Education, not diagnosis</span>
      </div>
      <div class="landing-section-subhead"><div><h3>Common NCDs</h3><p>Explore published disease information from the NCD Information Center.</p></div></div>
      <div v-if="educationLoading" class="landing-content-state"><span class="landing-spinner"></span>Loading published health information…</div>
      <div v-else-if="educationError" class="landing-content-state error-state" role="alert"><span>{{ educationError }}</span><button type="button" @click="loadEducation">Try again</button></div>
      <div v-else-if="!diseaseCategories.length" class="landing-content-state">Disease topics will appear here when published.</div>
      <div v-else class="landing-disease-grid">
        <RouterLink v-for="category in diseaseCategories" :key="category.id" class="landing-disease-card" :to="{ path: '/ncd-information', query: { category: category.slug } }">
        <span class="landing-disease-icon"><component :is="categoryIcon(category)" :size="21" /></span><span class="landing-disease-copy"><b>{{ category.name }}</b><small>{{ category.description || 'Read about signs, risks, prevention, and management.' }}</small></span><ArrowRight :size="16" />
        </RouterLink>
      </div>
      <div class="landing-education-lower">
        <div class="landing-topics">
          <div class="landing-section-subhead"><div><h3>Healthy everyday practices</h3><p>Popular topics from published health education.</p></div></div>
          <div v-if="!educationLoading && !educationError && healthTopics.length" class="landing-topic-list">
            <RouterLink v-for="topic in healthTopics" :key="topic.id" :to="{ path: '/ncd-information', query: { category: topic.slug } }"><Check :size="15" />{{ topic.name }}<ArrowRight :size="13" /></RouterLink>
          </div>
          <p v-else-if="!educationLoading && !educationError" class="landing-inline-empty">Health topics will appear when published.</p>
        </div>
        <div class="landing-featured">
          <div class="landing-section-subhead"><div><h3>Featured health articles</h3><p>Selected educational content, kept current in Supabase.</p></div></div>
          <div v-if="!educationLoading && featuredArticles.length" class="landing-featured-list">
            <RouterLink v-for="article in featuredArticles" :key="article.id" class="landing-featured-item" :to="{ path: '/ncd-information', query: { article: article.slug } }">
              <img v-if="articleImageAvailable(article)" :src="article.image_url ?? ''" :alt="article.title" @error="failedArticleImages.add(article.id)">
              <span v-else class="landing-featured-fallback"><BookOpen :size="20" /></span>
              <span><small>{{ article.category?.name || 'Health education' }}</small><b>{{ article.title }}</b><span>{{ article.summary || article.introduction }}</span></span>
              <ArrowRight :size="15" />
            </RouterLink>
          </div>
          <p v-else-if="!educationLoading && !educationError" class="landing-inline-empty">Featured articles will appear when published.</p>
        </div>
      </div>
      <p class="landing-disclaimer">Health education is for general information only and does not replace consultation with a qualified health professional.</p>
    </section>

    <section id="contact-preview" class="landing-section landing-support">
      <div class="landing-section-heading landing-section-heading-row">
        <div><p class="landing-eyebrow"><span></span>LOCAL HELP, WHEN YOU NEED IT</p><h2>Contact &amp; Health Support</h2><p>Find barangay officials and healthcare personnel using verified, published directory information.</p></div>
        <RouterLink class="landing-outline-link" to="/contact-support">View Contact Directory <ArrowRight :size="16" /></RouterLink>
      </div>
      <div v-if="contactsLoading" class="landing-content-state"><span class="landing-spinner"></span>Loading published contact information…</div>
      <div v-else-if="contactsError" class="landing-content-state error-state" role="alert"><span>{{ contactsError }}</span><button type="button" @click="loadContacts">Try again</button></div>
      <div v-else class="landing-contact-grid">
        <article v-for="person in primaryContacts" :key="person.id" class="landing-contact-card">
          <div class="landing-contact-person">
            <div class="landing-contact-photo">
              <img v-if="contactPhotoAvailable(person)" :src="person.image_url ?? ''" :alt="`Photo of ${person.full_name}`" @error="failedContactPhotos.add(person.id)">
              <span v-else>{{ person.full_name.split(/\s+/).map(part => part[0]).slice(0, 2).join('').toUpperCase() }}</span>
            </div>
            <div><small>{{ person.position === 'barangay_captain' ? 'BARANGAY CAPTAIN' : 'BARANGAY NURSE' }}</small><h3>{{ person.full_name }}</h3><p>{{ person.position === 'barangay_captain' ? 'Barangay San Juan' : 'Community health personnel' }}</p></div>
          </div>
          <p v-if="person.position === 'barangay_nurse'" class="landing-contact-description">For NCD monitoring, health checkups, medication questions, and community health assistance.</p>
          <p v-if="person.office_location" class="landing-contact-meta"><MapPin :size="15" />{{ person.office_location }}</p>
          <p v-if="person.consultation_schedule || person.office_hours" class="landing-contact-meta"><CalendarDays :size="15" />{{ person.consultation_schedule || person.office_hours }}</p>
          <div class="landing-contact-actions">
            <a v-if="phoneHref(person.contact_number)" :href="phoneHref(person.contact_number)"><Phone :size="14" />Call</a>
            <a v-if="person.email" :href="`mailto:${person.email}`"><Mail :size="14" />Email</a>
            <span v-if="!phoneHref(person.contact_number) && !person.email">Contact methods not published</span>
          </div>
        </article>
        <article v-if="healthWorkers.length" class="landing-bhw-card">
          <div class="landing-bhw-heading"><span><Users :size="19" /></span><div><h3>Barangay Health Workers</h3><p>{{ healthWorkers.length }} published {{ healthWorkers.length === 1 ? 'contact' : 'contacts' }}</p></div></div>
          <div class="landing-bhw-list">
            <div v-for="worker in healthWorkers.slice(0, 4)" :key="worker.id"><span class="landing-bhw-person"><span class="landing-bhw-photo"><img v-if="contactPhotoAvailable(worker)" :src="worker.image_url ?? ''" :alt="`Photo of ${worker.full_name}`" @error="failedContactPhotos.add(worker.id)"><span v-else>{{ worker.full_name.split(/\s+/).map(part => part[0]).slice(0, 2).join('').toUpperCase() }}</span></span><span><b>{{ worker.full_name }}</b><small>{{ worker.service_area || 'Service area not provided' }}</small></span></span><a v-if="phoneHref(worker.contact_number)" :href="phoneHref(worker.contact_number)" :aria-label="`Call ${worker.full_name}`"><Phone :size="15" /></a><small v-else>No number</small></div>
          </div>
        </article>
        <article v-if="office?.is_published" class="landing-office-card">
          <span class="landing-icon-box maroon"><Building2 :size="21" /></span><p class="landing-card-kicker">BARANGAY OFFICE</p><h3>{{ office.barangay_name }}</h3>
          <p v-if="office.address" class="landing-contact-meta"><MapPin :size="15" />{{ office.address }}, {{ office.city }}, {{ office.province }}</p>
          <p v-if="office.office_hours" class="landing-contact-meta"><Clock3 :size="15" />{{ office.office_hours }}</p>
          <p v-if="office.contact_number" class="landing-contact-meta"><Phone :size="15" />{{ office.contact_number }}</p>
          <a v-if="office.directions_url" class="landing-text-link" :href="office.directions_url" target="_blank" rel="noopener noreferrer">Get directions <ArrowRight :size="14" /></a>
        </article>
        <div v-if="!captain && !nurse && !healthWorkers.length && !office?.is_published" class="landing-content-state landing-contact-empty">
          <Stethoscope :size="25" /><b>Verified contact details are not published yet.</b><span>Visit the contact directory for health service information and updates.</span><RouterLink to="/contact-support">Open Contact &amp; Support <ArrowRight :size="15" /></RouterLink>
        </div>
      </div>
      <div class="landing-service-strip">
        <article><span><HeartPulse :size="18" /></span><b>NCD monitoring</b><small>Barangay Nurse</small></article>
        <article><span><Stethoscope :size="18" /></span><b>Health checkups</b><small>Nurse or assigned BHW</small></article>
        <article><span><House :size="18" /></span><b>Household health information</b><small>Barangay Nurse</small></article>
        <article><span><Users :size="18" /></span><b>Community programs</b><small>Health personnel</small></article>
        <article><span><Building2 :size="18" /></span><b>Barangay assistance</b><small>Captain or Barangay Office</small></article>
      </div>
      <p class="landing-emergency-note"><ShieldCheck :size="15" />For medical emergencies, seek immediate assistance from an appropriate healthcare facility or emergency service.</p>
    </section>

    <section id="features-preview" class="landing-section landing-features">
      <div class="landing-section-heading">
        <p class="landing-eyebrow"><span></span>EXPLORE THE SYSTEM</p>
        <h2>Tools designed for authorized health teams.</h2>
        <p>Operational modules require an active account. Sign in to access protected health information and role-authorized workflows.</p>
      </div>
      <div class="landing-feature-grid">
        <RouterLink v-for="feature in featureCards" :key="feature.title" class="landing-feature-card" :to="feature.path">
          <span class="landing-feature-icon" :class="feature.tone"><component :is="feature.icon" :size="22" /></span>
          <h3>{{ feature.title }}</h3><p>{{ feature.description }}</p>
          <span class="landing-feature-link">{{ feature.requiresAuth === false ? 'Browse public resources' : 'Sign in to explore' }} <ArrowRight :size="14" /></span>
        </RouterLink>
      </div>
    </section>

    <section class="landing-cta">
      <div><p class="landing-eyebrow"><span></span>HEALTHIER TOGETHER</p><h2>Together, Let’s Build a Healthier Barangay.</h2><p>Through organized health information and geographic monitoring, we can support better understanding of community health conditions and promote informed health initiatives.</p></div>
      <RouterLink to="/login">Sign In to the System <ArrowRight :size="17" /></RouterLink>
    </section>
  </div>
</template>

<style scoped>
.public-landing{--land-maroon:#642333;--land-red:#a63a45;--land-orange:#c46739;--land-ink:#342b2d;--land-copy:#687075;display:grid;gap:0;color:var(--land-ink)}
.public-landing *{box-sizing:border-box}
.public-landing p{line-height:1.75}
.landing-hero{position:relative;overflow:hidden;padding:66px max(26px,calc((100% - 1188px)/2)) 0;background:radial-gradient(ellipse at 85% 22%,#fff5ed 0,transparent 42%),linear-gradient(125deg,#fff 0%,#fffaf7 62%,#f8ebe5 100%)}
.landing-hero:before{position:absolute;top:-210px;right:-190px;width:620px;height:620px;border:1px solid #8e3b4017;border-radius:50%;content:''}
.landing-hero:after{position:absolute;top:-145px;right:-125px;width:490px;height:490px;border:1px solid #8e3b4012;border-radius:50%;content:''}
.landing-hero-inner{position:relative;z-index:1;display:grid;grid-template-columns:minmax(0,1.05fr) minmax(370px,.85fr);align-items:center;gap:65px;max-width:1188px;margin:0 auto 54px}
.landing-hero-copy{max-width:660px}
.landing-eyebrow{display:flex;align-items:center;gap:9px;margin:0 0 12px;color:#8a3c42;font-size:9px;font-weight:800;letter-spacing:1.55px}
.landing-eyebrow>span{width:7px;height:7px;border-radius:50%;background:#c66a42;box-shadow:0 0 0 4px #c66a4218}
.landing-hero h1{max-width:700px;margin:0;color:#52212e;font-size:clamp(35px,4.1vw,56px);font-weight:700;letter-spacing:-1.9px;line-height:1.1}
.landing-hero h1 em{color:#a63b45;font-style:normal}
.landing-hero-subtitle{max-width:650px;margin:18px 0 0;color:#70424b;font-size:15px;font-weight:600;line-height:1.65}
.landing-hero-description{max-width:620px;margin:13px 0 0;color:#656c72;font-size:13px;line-height:1.85}
.landing-hero-actions{display:flex;flex-wrap:wrap;gap:11px;margin-top:24px}
.landing-primary-button,.landing-secondary-button,.landing-outline-link{display:inline-flex;min-height:46px;align-items:center;justify-content:center;gap:9px;padding:0 18px;border:1px solid #762d3d;border-radius:9px;color:#722b3a;font-size:11px;font-weight:700;text-decoration:none;transition:transform .18s ease,box-shadow .18s ease,background .18s ease}
.landing-primary-button{background:#762d3d;color:#fff;box-shadow:0 8px 18px #762d3d26}
.landing-secondary-button{background:#fff}
.landing-primary-button:hover,.landing-secondary-button:hover,.landing-outline-link:hover{transform:translateY(-2px);box-shadow:0 8px 20px #47263018}
.landing-trust-line{display:flex;align-items:center;gap:8px;margin-top:21px;color:#766a6a;font-size:9px}
.landing-trust-line svg{flex:none;color:#73896a}
.landing-map-card{position:relative;overflow:hidden;padding:12px;border:1px solid #e8dad3;border-radius:18px;background:#fff;box-shadow:0 22px 65px #49262a15}
.landing-map-card-head,.landing-map-card-head>div,.landing-map-card-foot{display:flex;align-items:center;justify-content:space-between}
.landing-map-card-head{padding:5px 5px 11px}
.landing-map-card-head>div{justify-content:flex-start;gap:8px}
.landing-map-card-head b{color:#51353a;font-size:11px}
.landing-map-card-head small{color:#8f7675;font-size:7px;font-weight:800;letter-spacing:1px}
.landing-map-dot{width:8px;height:8px;border-radius:50%;background:#6d9d70}
.landing-map-dot.loading{background:#da9d46}
.landing-map-dot.error{background:#a73b42}
.landing-map-canvas{height:300px;overflow:hidden;border-radius:12px;background:#f2eee7}
.landing-map-status{position:absolute;top:56px;left:22px;display:flex;align-items:center;gap:8px;padding:8px 10px;border:1px solid #e9dfd9;border-radius:8px;background:#fffffff0;color:#685b5e;font-size:9px}
.map-failure{max-width:80%;color:#93424a}
.landing-map-card-foot{justify-content:flex-start;gap:20px;padding:11px 6px 3px;color:#70787b;font-size:8px}
.landing-map-card-foot span{display:inline-flex;align-items:center;gap:6px}
.map-boundary-key,.map-road-key{display:inline-block;width:13px;height:3px;border-radius:3px;background:#8f2638}
.map-road-key{background:#b85632}
.landing-map-privacy{margin:8px 6px 2px;color:#879093;font-size:8px}
.landing-spinner{width:14px;height:14px;border:2px solid #e7d8d2;border-top-color:#843242;border-radius:50%;animation:land-spin .8s linear infinite}
.landing-hero-bottom{display:flex;align-items:center;justify-content:center;gap:18px;max-width:1188px;margin:0 auto;padding:18px 0;border-top:1px solid #eadbd7;color:#9a7e7b;font-size:8px;font-weight:800;letter-spacing:1.8px}
.landing-hero-bottom i{width:4px;height:4px;border-radius:50%;background:#c16a45}
.landing-section{width:min(1240px,100%);margin:0 auto;padding:72px 26px;scroll-margin-top:94px}
.landing-section-heading{max-width:780px;margin-bottom:25px}
.landing-section-heading h2{margin:0;color:#4d222d;font-size:clamp(25px,3vw,36px);letter-spacing:-.8px;line-height:1.2}
.landing-section-heading>p:last-child{max-width:680px;margin:11px 0 0;color:var(--land-copy);font-size:12px;line-height:1.8}
.landing-about{padding-top:72px}
.landing-about-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:15px}
.landing-about-card{display:flex;min-height:260px;flex-direction:column;align-items:flex-start;padding:21px;border:1px solid #eee4e0;border-radius:14px;background:#fff;box-shadow:0 7px 25px #50232d08}
.landing-icon-box{display:grid;width:44px;height:44px;flex:none;place-items:center;border-radius:12px}
.landing-icon-box.maroon{background:#f4e8e8;color:#843242}
.landing-icon-box.orange{background:#faeee6;color:#ae5734}
.landing-icon-box.gold{background:#f8f1df;color:#a27a32}
.landing-about-card .landing-card-kicker{margin:14px 0 5px;color:#946e6b;font-size:8px;font-weight:800;letter-spacing:1.2px}
.landing-about-card h3{margin:14px 0 0;color:#4c2930;font-size:15px;line-height:1.5}
.landing-about-card .landing-card-kicker+h3{margin-top:0}
.landing-about-card>p:not(.landing-card-kicker){margin:8px 0 0;color:#6b7378;font-size:10px;line-height:1.75}
.landing-purpose-card{grid-column:span 1}
.landing-objective{margin-top:14px;padding:12px;border-left:3px solid #b35542;border-radius:0 8px 8px 0;background:#fbf6f2}
.landing-objective small{color:#9a6d68;font-size:7px;font-weight:800;letter-spacing:1px}
.landing-objective p{margin:5px 0 0;color:#6b5b5b;font-size:9px;line-height:1.65}
.landing-text-link{display:inline-flex;align-items:center;gap:6px;margin-top:auto;padding-top:15px;color:#853340;font-size:9px;font-weight:700;text-decoration:none}
.landing-text-link:hover{color:#b24b44}
.landing-team{margin-top:35px;padding:24px;border:1px solid #eee2dd;border-radius:15px;background:#fff}
.landing-team-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:15px;margin-bottom:17px}
.landing-team-heading .landing-eyebrow{margin-bottom:5px}
.landing-team-heading h3{margin:0;color:#4e2730;font-size:18px}
.landing-team-heading .landing-text-link{margin:0;padding:0}
.landing-team-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:11px}
.landing-team-card{display:flex;align-items:center;gap:11px;padding:12px;border:1px solid #f0e9e5;border-radius:11px;background:#fdfbf9}
.landing-person-placeholder{display:flex;width:54px;height:54px;flex:none;flex-direction:column;align-items:center;justify-content:center;gap:2px;border:1px solid #e4cfca;border-radius:50%;background:linear-gradient(145deg,#f6e8e4,#fff7f1);color:#803342}
.landing-person-placeholder span{font-size:14px;font-weight:800}
.landing-person-placeholder small{font-size:5px;font-weight:800;line-height:1.1;text-align:center}
.landing-team-card>div:last-child{display:grid;gap:3px}
.landing-team-card>div:last-child small{color:#9c746c;font-size:7px;font-weight:800;letter-spacing:.8px}
.landing-team-card b{color:#50353a;font-size:10px}
.landing-team-card>div:last-child>span{color:#777d80;font-size:8px}
.landing-photo-note{margin:11px 0 0;color:#7a8183;font-size:8px}
.landing-education{width:100%;max-width:none;padding-right:max(26px,calc((100% - 1188px)/2));padding-left:max(26px,calc((100% - 1188px)/2));background:linear-gradient(180deg,#f8f3f0,#fff)}
.landing-section-heading-row{display:flex;align-items:flex-end;justify-content:space-between;gap:24px;max-width:1188px;margin:0 auto 25px}
.landing-section-heading-row>div{max-width:760px}
.landing-outline-link{flex:none;background:#fff}
.landing-ncd-intro{display:flex;align-items:center;gap:16px;max-width:1188px;margin:0 auto 28px;padding:18px;border:1px solid #eddfd8;border-radius:13px;background:#fff}
.landing-ncd-intro>span:first-child{display:grid;width:48px;height:48px;flex:none;place-items:center;border-radius:13px;background:#f4e6e5;color:#8d3643}
.landing-ncd-intro>div{flex:1}
.landing-ncd-intro b{color:#512932;font-size:12px}
.landing-ncd-intro p{margin:4px 0 0;color:#667076;font-size:10px;line-height:1.75}
.landing-ncd-reminder{display:flex;flex:none;align-items:center;gap:6px;padding:8px 10px;border-radius:8px;background:#f6f1e8;color:#78623b;font-size:8px;font-weight:700}
.landing-ncd-reminder svg{color:#738a6d}
.landing-section-subhead{display:flex;align-items:flex-end;justify-content:space-between;margin:0 0 13px}
.landing-section-subhead h3{margin:0;color:#4e2730;font-size:16px}
.landing-section-subhead p{margin:4px 0 0;color:#778085;font-size:9px}
.landing-content-state{display:flex;min-height:88px;align-items:center;justify-content:center;gap:9px;padding:20px;border:1px dashed #e2d5cf;border-radius:12px;background:#fff;color:#6e7478;font-size:10px;text-align:center}
.landing-content-state.error-state{flex-wrap:wrap;color:#953d46}
.landing-content-state button{padding:7px 11px;border:1px solid #d5b8b2;border-radius:7px;background:#fff;color:#7b303d;font-size:9px;font-weight:700}
.landing-disease-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}
.landing-disease-card{display:flex;min-height:98px;align-items:flex-start;gap:11px;padding:14px;border:1px solid #eee3de;border-radius:11px;background:#fff;color:inherit;text-decoration:none;transition:transform .18s ease,box-shadow .18s ease}
.landing-disease-card:hover{transform:translateY(-2px);box-shadow:0 9px 22px #49262a12}
.landing-disease-icon{display:grid;width:36px;height:36px;flex:none;place-items:center;border-radius:10px;background:#f6e9e7;color:#913b45}
.landing-disease-copy{display:grid;flex:1;gap:5px}
.landing-disease-copy b{color:#503038;font-size:10px}
.landing-disease-copy small{color:#788084;font-size:8px;line-height:1.55}
.landing-disease-card>svg{flex:none;margin-top:2px;color:#ac776d}
.landing-education-lower{display:grid;grid-template-columns:.8fr 1.2fr;gap:20px;margin-top:32px}
.landing-topic-list{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}
.landing-topic-list a{display:flex;align-items:center;gap:7px;padding:10px;border:1px solid #eee4df;border-radius:8px;background:#fff;color:#586267;font-size:8px;font-weight:600;text-decoration:none}
.landing-topic-list a svg:first-child{flex:none;color:#7e9a76}
.landing-topic-list a svg:last-child{flex:none;margin-left:auto;color:#ac746c}
.landing-inline-empty{padding:15px;border:1px dashed #e3d8d1;border-radius:9px;color:#777e80;font-size:9px}
.landing-featured-list{display:grid;gap:8px}
.landing-featured-item{display:flex;align-items:center;gap:11px;padding:9px;border:1px solid #eee4df;border-radius:9px;background:#fff;color:inherit;text-decoration:none}
.landing-featured-item>img,.landing-featured-fallback{display:grid;width:52px;height:52px;flex:none;place-items:center;overflow:hidden;border-radius:8px;background:#f5e9e6;color:#8c3944;object-fit:cover}
.landing-featured-item>span:nth-child(2){display:grid;flex:1;gap:3px}
.landing-featured-item>span:nth-child(2)>small{color:#a2604d;font-size:7px;font-weight:700}
.landing-featured-item b{overflow:hidden;color:#4b3036;font-size:9px;text-overflow:ellipsis;white-space:nowrap}
.landing-featured-item>span:nth-child(2)>span{display:-webkit-box;overflow:hidden;color:#70797d;font-size:8px;line-height:1.5;-webkit-box-orient:vertical;-webkit-line-clamp:2}
.landing-featured-item>svg{flex:none;color:#ac746c}
.landing-disclaimer{margin:20px 0 0;color:#858b8e;font-size:8px;text-align:center}
.landing-support{padding-top:72px}
.landing-support .landing-section-heading-row>div>p:last-child{margin-bottom:0}
.landing-contact-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:13px}
.landing-contact-card,.landing-bhw-card,.landing-office-card{padding:17px;border:1px solid #eee3de;border-radius:13px;background:#fff;box-shadow:0 7px 22px #4e282b08}
.landing-contact-person{display:flex;align-items:center;gap:12px}
.landing-contact-photo{display:grid;width:57px;height:57px;flex:none;place-items:center;overflow:hidden;border:1px solid #e7d8d2;border-radius:50%;background:#f5e7e4;color:#803340;font-size:14px;font-weight:800}
.landing-contact-photo img{width:100%;height:100%;object-fit:cover}
.landing-contact-person>div:last-child{display:grid;gap:3px}
.landing-contact-person small{color:#9a6c68;font-size:7px;font-weight:800;letter-spacing:.9px}
.landing-contact-person h3{margin:0;color:#4d2b31;font-size:13px}
.landing-contact-person p{margin:0;color:#747d80;font-size:8px}
.landing-contact-description{margin:12px 0 0;color:#70787d;font-size:9px;line-height:1.65}
.landing-contact-meta{display:flex;align-items:flex-start;gap:7px;margin:9px 0 0;color:#687277;font-size:8px;line-height:1.55}
.landing-contact-meta svg{flex:none;color:#9e5a4f}
.landing-contact-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:13px}
.landing-contact-actions a{display:inline-flex;min-height:31px;align-items:center;gap:6px;padding:0 10px;border:1px solid #eadbd5;border-radius:7px;color:#7e303e;font-size:8px;font-weight:700;text-decoration:none}
.landing-contact-actions span{color:#858c8f;font-size:8px}
.landing-bhw-heading{display:flex;align-items:center;gap:10px}
.landing-bhw-heading>span{display:grid;width:36px;height:36px;place-items:center;border-radius:10px;background:#eef3eb;color:#63825b}
.landing-bhw-heading h3{margin:0;color:#4d2b31;font-size:12px}
.landing-bhw-heading p{margin:2px 0 0;color:#7b8386;font-size:8px}
.landing-bhw-list{display:grid;gap:8px;margin-top:13px}
.landing-bhw-list>div{display:flex;align-items:center;justify-content:space-between;gap:10px;padding-top:8px;border-top:1px solid #f0e9e5}
.landing-bhw-list>div>span{display:grid;gap:2px}
.landing-bhw-person{display:flex!important;align-items:center;gap:9px}
.landing-bhw-person>span:last-child{display:grid;gap:2px}
.landing-bhw-photo{display:grid;width:36px;height:36px;flex:none;place-items:center;overflow:hidden;border:1px solid #e6d9d3;border-radius:50%;background:#f5e7e4;color:#803340;font-size:10px;font-weight:800}
.landing-bhw-photo img{width:100%;height:100%;object-fit:cover}
.landing-bhw-list b{color:#50575b;font-size:9px}
.landing-bhw-list small{color:#838b8d;font-size:7px}
.landing-bhw-list a{display:grid;width:28px;height:28px;place-items:center;border:1px solid #e5eee2;border-radius:50%;background:#f4f8f1;color:#62825b}
.landing-office-card h3{margin:8px 0;color:#4d2b31;font-size:13px}
.landing-office-card .landing-text-link{margin-top:11px;padding-top:0}
.landing-contact-empty{grid-column:1/-1;flex-direction:column;gap:7px}
.landing-contact-empty svg{color:#833342}
.landing-contact-empty b{color:#512b33;font-size:11px}
.landing-contact-empty span{color:#777f83;font-size:9px}
.landing-contact-empty a{display:inline-flex;align-items:center;gap:6px;margin-top:4px;color:#833342;font-size:9px;font-weight:700;text-decoration:none}
.landing-service-strip{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:11px;margin-top:17px}
.landing-service-strip article{display:grid;grid-template-columns:35px 1fr;align-items:center;column-gap:9px;padding:12px;border:1px solid #efe3de;border-radius:10px;background:#fff}
.landing-service-strip article>span{display:grid;grid-row:span 2;width:34px;height:34px;place-items:center;border-radius:10px;background:#f6eae7;color:#8d3944}
.landing-service-strip b{color:#563039;font-size:9px}
.landing-service-strip small{color:#81898b;font-size:7px}
.landing-emergency-note{display:flex;align-items:center;justify-content:center;gap:7px;margin:18px 0 0;color:#7b6865;font-size:8px;text-align:center}
.landing-emergency-note svg{flex:none;color:#8a956f}
.landing-features{width:100%;max-width:none;padding:72px max(26px,calc((100% - 1188px)/2)) 76px;background:#f8f3f0}
.landing-feature-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:13px}
.landing-feature-card{display:flex;min-height:190px;flex-direction:column;align-items:flex-start;padding:18px;border:1px solid #eee2dd;border-radius:12px;background:#fff;color:inherit;text-decoration:none;transition:transform .18s ease,box-shadow .18s ease}
.landing-feature-card:hover{transform:translateY(-2px);box-shadow:0 10px 24px #4c292b12}
.landing-feature-icon{display:grid;width:39px;height:39px;place-items:center;border-radius:11px}
.landing-feature-icon.maroon{background:#f4e8e8;color:#843242}
.landing-feature-icon.orange{background:#faeee6;color:#ae5734}
.landing-feature-icon.blue{background:#eaf1f5;color:#4c7489}
.landing-feature-icon.green{background:#edf3e9;color:#688159}
.landing-feature-icon.red{background:#fae9e8;color:#a13d42}
.landing-feature-icon.gold{background:#f8f1df;color:#a27a32}
.landing-feature-card h3{margin:12px 0 0;color:#4e2c32;font-size:12px}
.landing-feature-card p{margin:6px 0 12px;color:#737b7f;font-size:9px;line-height:1.65}
.landing-feature-link{display:flex;align-items:center;gap:6px;margin-top:auto;color:#863541;font-size:8px;font-weight:700}
.landing-cta{display:flex;align-items:center;justify-content:space-between;gap:24px;padding:40px max(26px,calc((100% - 1188px)/2));background:linear-gradient(110deg,#5b202f,#82303e 65%,#a94840);color:white}
.landing-cta .landing-eyebrow{color:#f2cbb7}
.landing-cta .landing-eyebrow>span{background:#e9a86f}
.landing-cta h2{max-width:670px;margin:0;color:#fff;font-size:clamp(23px,3vw,34px);letter-spacing:-.7px;line-height:1.25}
.landing-cta p:not(.landing-eyebrow){max-width:720px;margin:8px 0 0;color:#f0dfe0;font-size:10px;line-height:1.8}
.landing-cta>a{display:inline-flex;min-height:44px;flex:none;align-items:center;gap:9px;padding:0 16px;border:1px solid #fff9;border-radius:8px;background:#fff;color:#682b38;font-size:10px;font-weight:800;text-decoration:none}
.landing-eyebrow{font-size:10px}
.landing-hero-subtitle{font-size:16px}
.landing-hero-description{font-size:14px}
.landing-primary-button,.landing-secondary-button,.landing-outline-link{font-size:13px}
.landing-trust-line{font-size:12px}
.landing-map-card-head b{font-size:13px}
.landing-map-card-head small,.landing-map-privacy,.landing-map-card-foot{font-size:10px}
.landing-map-status{font-size:12px}
.landing-hero-bottom{font-size:10px}
.landing-section-heading>p:last-child{font-size:14px}
.landing-about-card .landing-card-kicker,.landing-objective small,.landing-objectives-list>small,.landing-intended-users>small{font-size:10px}
.landing-about-card>p:not(.landing-card-kicker){font-size:13px}
.landing-objective p,.landing-objectives-list li,.landing-intended-users p{font-size:12px}
.landing-objectives-list,.landing-intended-users{width:100%;margin-top:12px;padding:11px 12px;border:1px solid #eee4e0;border-radius:8px;background:#fff}
.landing-objectives-list>small,.landing-intended-users>small{color:#946e6b;font-weight:800;letter-spacing:1px}
.landing-objectives-list ul{display:grid;gap:5px;margin:7px 0 0;padding-left:17px;color:#625b5d}
.landing-objectives-list li{line-height:1.5}
.landing-intended-users p{margin:5px 0 0;color:#625b5d}
.landing-text-link{font-size:12px}
.landing-team-heading h3{font-size:20px}
.landing-person-placeholder small{font-size:7px}
.landing-team-card>div:last-child small,.landing-team-card>div:last-child>span,.landing-photo-note{font-size:11px}
.landing-team-card b{font-size:13px}
.landing-ncd-intro b{font-size:14px}
.landing-ncd-intro p{font-size:13px}
.landing-ncd-reminder{font-size:11px}
.landing-section-subhead p,.landing-content-state{font-size:12px}
.landing-content-state button{font-size:12px}
.landing-disease-copy b{font-size:13px}
.landing-disease-copy small,.landing-topic-list a,.landing-inline-empty{font-size:12px}
.landing-featured-item>span:nth-child(2)>small{font-size:10px}
.landing-featured-item b{font-size:12px}
.landing-featured-item>span:nth-child(2)>span{font-size:11px}
.landing-disclaimer{font-size:11px}
.landing-contact-person small{font-size:10px}
.landing-contact-person h3{font-size:15px}
.landing-contact-person p,.landing-contact-description,.landing-contact-meta{font-size:12px}
.landing-contact-actions a,.landing-contact-actions span{font-size:12px}
.landing-bhw-heading h3,.landing-office-card h3{font-size:15px}
.landing-bhw-heading p,.landing-bhw-list small{font-size:11px}
.landing-bhw-list b{font-size:13px}
.landing-contact-empty b{font-size:14px}
.landing-contact-empty span,.landing-contact-empty a,.landing-service-strip b,.landing-service-strip small,.landing-emergency-note{font-size:12px}
.landing-feature-card h3{font-size:15px}
.landing-feature-card p{font-size:13px}
.landing-feature-link{font-size:12px}
.landing-cta p:not(.landing-eyebrow){font-size:14px}
.landing-cta>a{font-size:12px}
:global(.public-site.dark-mode .public-landing){--land-maroon:#f2dfe0;--land-red:#f09195;--land-orange:#e5946d;--land-ink:#e5ebf2;--land-copy:#b8c4cf;color:var(--land-ink)}
:global(.public-site.dark-mode .landing-hero){background:radial-gradient(ellipse at 85% 22%,rgba(166,58,69,.16) 0,transparent 46%),linear-gradient(125deg,#121a24 0%,#16202b 62%,#231922 100%)}
:global(.public-site.dark-mode .landing-hero:before){border-color:rgba(240,161,161,.1)}
:global(.public-site.dark-mode .landing-hero:after){border-color:rgba(240,161,161,.07)}
:global(.public-site.dark-mode .landing-eyebrow){color:#f0a1a1}
:global(.public-site.dark-mode .landing-hero h1),
:global(.public-site.dark-mode .landing-section-heading h2),
:global(.public-site.dark-mode .landing-section-subhead h3),
:global(.public-site.dark-mode .landing-team-heading h3),
:global(.public-site.dark-mode .landing-about-card h3),
:global(.public-site.dark-mode .landing-ncd-intro b),
:global(.public-site.dark-mode .landing-disease-copy b),
:global(.public-site.dark-mode .landing-featured-item b),
:global(.public-site.dark-mode .landing-contact-person h3),
:global(.public-site.dark-mode .landing-bhw-heading h3),
:global(.public-site.dark-mode .landing-office-card h3),
:global(.public-site.dark-mode .landing-bhw-list b),
:global(.public-site.dark-mode .landing-service-strip b),
:global(.public-site.dark-mode .landing-feature-card h3),
:global(.public-site.dark-mode .landing-team-card b),
:global(.public-site.dark-mode .landing-contact-empty b){color:#eef2f7}
:global(.public-site.dark-mode .landing-hero h1 em){color:#f09195}
:global(.public-site.dark-mode .landing-hero-subtitle){color:#e6c4c7}
:global(.public-site.dark-mode .landing-hero-description),
:global(.public-site.dark-mode .landing-trust-line),
:global(.public-site.dark-mode .landing-section-heading>p:last-child),
:global(.public-site.dark-mode .landing-about-card>p:not(.landing-card-kicker)),
:global(.public-site.dark-mode .landing-objective p),
:global(.public-site.dark-mode .landing-objectives-list li),
:global(.public-site.dark-mode .landing-intended-users p),
:global(.public-site.dark-mode .landing-team-card>div:last-child>span),
:global(.public-site.dark-mode .landing-photo-note),
:global(.public-site.dark-mode .landing-ncd-intro p),
:global(.public-site.dark-mode .landing-section-subhead p),
:global(.public-site.dark-mode .landing-disease-copy small),
:global(.public-site.dark-mode .landing-featured-item>span:nth-child(2)>span),
:global(.public-site.dark-mode .landing-disclaimer),
:global(.public-site.dark-mode .landing-contact-person p),
:global(.public-site.dark-mode .landing-contact-description),
:global(.public-site.dark-mode .landing-contact-meta),
:global(.public-site.dark-mode .landing-bhw-heading p),
:global(.public-site.dark-mode .landing-bhw-list small),
:global(.public-site.dark-mode .landing-service-strip small),
:global(.public-site.dark-mode .landing-emergency-note),
:global(.public-site.dark-mode .landing-feature-card p),
:global(.public-site.dark-mode .landing-contact-empty span){color:#b8c4cf}
:global(.public-site.dark-mode .landing-secondary-button),
:global(.public-site.dark-mode .landing-outline-link){border-color:#4b5c6e;background:#1c2732;color:#f1dfe0}
:global(.public-site.dark-mode .landing-primary-button){border-color:#a53a45;background:#96323e}
:global(.public-site.dark-mode .landing-map-card),
:global(.public-site.dark-mode .landing-about-card),
:global(.public-site.dark-mode .landing-team),
:global(.public-site.dark-mode .landing-ncd-intro),
:global(.public-site.dark-mode .landing-disease-card),
:global(.public-site.dark-mode .landing-topic-list a),
:global(.public-site.dark-mode .landing-featured-item),
:global(.public-site.dark-mode .landing-contact-card),
:global(.public-site.dark-mode .landing-bhw-card),
:global(.public-site.dark-mode .landing-office-card),
:global(.public-site.dark-mode .landing-service-strip article),
:global(.public-site.dark-mode .landing-feature-card),
:global(.public-site.dark-mode .landing-content-state){border-color:#34414f;background:#1a2530;box-shadow:0 8px 24px rgba(0,0,0,.22)}
:global(.public-site.dark-mode .landing-map-card-head b){color:#e8eef4}
:global(.public-site.dark-mode .landing-map-card-head small),
:global(.public-site.dark-mode .landing-map-privacy),
:global(.public-site.dark-mode .landing-map-card-foot){color:#a8b5c2}
:global(.public-site.dark-mode .landing-map-canvas){filter:brightness(.9) contrast(1.04) saturate(.9)}
:global(.public-site.dark-mode .landing-map-status){border-color:#3e4d5c;background:rgba(26,37,48,.94);color:#dce4ec}
:global(.public-site.dark-mode .landing-hero-bottom){border-top-color:#2d3b49;color:#a89ea2}
:global(.public-site.dark-mode .landing-objective),
:global(.public-site.dark-mode .landing-objectives-list),
:global(.public-site.dark-mode .landing-intended-users),
:global(.public-site.dark-mode .landing-team-card){border-color:#34414f;background:#202c37}
:global(.public-site.dark-mode .landing-about-card .landing-card-kicker),
:global(.public-site.dark-mode .landing-objective small),
:global(.public-site.dark-mode .landing-objectives-list>small),
:global(.public-site.dark-mode .landing-intended-users>small),
:global(.public-site.dark-mode .landing-team-card>div:last-child small),
:global(.public-site.dark-mode .landing-contact-person small),
:global(.public-site.dark-mode .landing-featured-item>span:nth-child(2)>small){color:#e8a9a1}
:global(.public-site.dark-mode .landing-text-link),
:global(.public-site.dark-mode .landing-feature-link),
:global(.public-site.dark-mode .landing-contact-empty a){color:#f2a5a6}
:global(.public-site.dark-mode .landing-text-link:hover){color:#ffbdbd}
:global(.public-site.dark-mode .landing-person-placeholder),
:global(.public-site.dark-mode .landing-contact-photo),
:global(.public-site.dark-mode .landing-bhw-photo){border-color:#534247;background:#2c242b;color:#f2b5b0}
:global(.public-site.dark-mode .landing-education){background:linear-gradient(180deg,#151f29,#0e141b)}
:global(.public-site.dark-mode .landing-features){background:#151f29}
:global(.public-site.dark-mode .landing-ncd-reminder){background:#2a2a24;color:#e5d3a3}
:global(.public-site.dark-mode .landing-content-state){color:#b8c4cf}
:global(.public-site.dark-mode .landing-content-state.error-state){color:#f2a5a6}
:global(.public-site.dark-mode .landing-content-state button){border-color:#554348;background:#232f3b;color:#f2c1c2}
:global(.public-site.dark-mode .landing-topic-list a){color:#d3dde6}
:global(.public-site.dark-mode .landing-inline-empty){border-color:#3a4856;color:#a8b5c2}
:global(.public-site.dark-mode .landing-contact-actions a){border-color:#445261;background:#202c37;color:#f2c0c1}
:global(.public-site.dark-mode .landing-contact-actions span){color:#a8b5c2}
:global(.public-site.dark-mode .landing-bhw-list>div){border-top-color:#2e3a47}
:global(.public-site.dark-mode .landing-bhw-list a){border-color:#385042;background:#1f3028;color:#8cc89c}
:global(.public-site.dark-mode .landing-cta){background:linear-gradient(110deg,#3d1724,#652533 65%,#7c3430)}
:global(.public-site.dark-mode .landing-icon-box.maroon),
:global(.public-site.dark-mode .landing-feature-icon.maroon),
:global(.public-site.dark-mode .landing-disease-icon),
:global(.public-site.dark-mode .landing-ncd-intro>span:first-child),
:global(.public-site.dark-mode .landing-service-strip article>span){background:#382228;color:#f3a8ab}
:global(.public-site.dark-mode .landing-icon-box.orange),
:global(.public-site.dark-mode .landing-feature-icon.orange){background:#3a2a20;color:#ffb484}
:global(.public-site.dark-mode .landing-icon-box.gold),
:global(.public-site.dark-mode .landing-feature-icon.gold){background:#38311d;color:#f1ce6b}
:global(.public-site.dark-mode .landing-feature-icon.blue){background:#1f3145;color:#a9ceff}
:global(.public-site.dark-mode .landing-feature-icon.green),
:global(.public-site.dark-mode .landing-bhw-heading>span){background:#1e3528;color:#93e5ad}
:global(.public-site.dark-mode .landing-feature-icon.red){background:#3a2226;color:#ffadb1}
:global(.public-site.dark-mode .landing-disease-card>svg),
:global(.public-site.dark-mode .landing-topic-list a svg:last-child),
:global(.public-site.dark-mode .landing-featured-item>svg),
:global(.public-site.dark-mode .landing-contact-meta svg){color:#e39b8e}
:global(.public-site.dark-mode .landing-topic-list a svg:first-child){color:#8cc89c}
:global(.public-site.dark-mode .landing-hero-bottom){color:#c4b7bc}
:global(.public-site.dark-mode .landing-trust-line svg),
:global(.public-site.dark-mode .landing-ncd-reminder svg),
:global(.public-site.dark-mode .landing-emergency-note svg){color:#93e5ad}
:global(.public-site.dark-mode .landing-featured-fallback){background:#382228;color:#f3a8ab}
@keyframes land-spin{to{transform:rotate(360deg)}}
@media(max-width:1100px){
  .landing-hero{padding-right:24px;padding-left:24px}
  .landing-section{padding-right:24px;padding-left:24px}
  .landing-education,.landing-features,.landing-cta{padding-right:24px;padding-left:24px}
}
@media(max-width:980px){
  .landing-hero{padding-top:48px}
  .landing-hero-inner{grid-template-columns:1fr 1fr;gap:30px}
  .landing-hero h1{font-size:clamp(34px,4vw,47px)}
  .landing-map-canvas{height:260px}
  .landing-team-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:760px){
  .landing-hero{padding:38px 20px 0}
  .landing-hero-inner{grid-template-columns:1fr;gap:27px;margin-bottom:36px}
  .landing-hero h1{max-width:620px;font-size:clamp(34px,8vw,48px)}
  .landing-map-card{max-width:600px}
  .landing-map-canvas{height:245px}
  .landing-hero-bottom{gap:9px;font-size:10px;letter-spacing:1px}
  .landing-section{padding:52px 20px}
  .landing-about-grid{grid-template-columns:1fr}
  .landing-about-card{min-height:0}
  .landing-section-heading-row{align-items:flex-start;flex-direction:column}
  .landing-ncd-intro{align-items:flex-start;flex-wrap:wrap}
  .landing-ncd-intro>div{min-width:calc(100% - 70px)}
  .landing-ncd-reminder{margin-left:64px}
  .landing-disease-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .landing-feature-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .landing-education-lower{grid-template-columns:1fr}
  .landing-contact-grid{grid-template-columns:1fr}
  .landing-service-strip{grid-template-columns:1fr}
  .landing-education,.landing-features{padding:52px 20px}
  .landing-cta{align-items:flex-start;flex-direction:column;padding:32px 20px}
}
@media(max-width:520px){
  .landing-hero{padding-right:16px;padding-left:16px}
  .landing-hero h1{font-size:35px;letter-spacing:-1.15px}
  .landing-hero-subtitle{font-size:15px}
  .landing-hero-description{font-size:14px}
  .landing-hero-bottom{flex-wrap:wrap}
  .landing-section{padding:44px 16px}
  .landing-education,.landing-features{padding:44px 16px}
  .landing-cta{padding:28px 16px}
  .landing-section-heading h2{font-size:25px}
  .landing-team{padding:15px}
  .landing-team-heading{align-items:flex-start;flex-direction:column}
  .landing-team-grid{grid-template-columns:1fr}
  .landing-disease-grid{grid-template-columns:1fr}
  .landing-feature-grid{grid-template-columns:1fr}
  .landing-topic-list{grid-template-columns:1fr}
  .landing-ncd-intro{padding:13px}
  .landing-ncd-intro>div{min-width:calc(100% - 62px)}
  .landing-ncd-reminder{margin-left:0}
}
@media(prefers-reduced-motion:reduce){
  .landing-spinner{animation:none}
  .landing-primary-button,.landing-secondary-button,.landing-outline-link,.landing-disease-card,.landing-feature-card{transition:none}
}
</style>
