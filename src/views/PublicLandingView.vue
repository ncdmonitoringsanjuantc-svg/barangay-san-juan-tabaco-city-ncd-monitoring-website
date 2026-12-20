<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue'
import type { Component } from 'vue'
import { RouterLink } from 'vue-router'
import {
  Activity, ArrowRight, ChevronLeft, ChevronRight, ClipboardList, Database, HeartPulse,
  House, Lightbulb, MapPin, MapPinned, ShieldCheck, Users,
} from 'lucide-vue-next'
import { usePublicAreaMap } from '../composables/usePublicAreaMap'

interface LandingCard {
  title: string
  description: string
  icon: Component
  tone: 'maroon' | 'orange' | 'blue' | 'green' | 'red' | 'gold'
}

interface FeatureCard extends LandingCard {
  access: string
}

interface WorkflowStep extends LandingCard {
  number: string
}

const landingRoot = ref<HTMLElement | null>(null)
const mapElement = ref<HTMLElement | null>(null)
const { loading: mapLoading, error: mapError } = usePublicAreaMap(mapElement, { interactive: false })
let sectionObserver: IntersectionObserver | null = null
const activeFeatureIndex = ref(0)
let featureTouchStartX: number | null = null

onMounted(() => {
  const sections = landingRoot.value?.querySelectorAll<HTMLElement>('.landing-section')
  if (!sections) return
  if (window.matchMedia('(prefers-reduced-motion: reduce)').matches || !('IntersectionObserver' in window)) {
    sections.forEach(section => section.classList.add('is-visible'))
    return
  }
  sectionObserver = new IntersectionObserver((entries, observer) => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return
      entry.target.classList.add('is-visible')
      observer.unobserve(entry.target)
    })
  }, { threshold: 0.08, rootMargin: '0px 0px -36px 0px' })
  sections.forEach(section => sectionObserver?.observe(section))
})

onBeforeUnmount(() => sectionObserver?.disconnect())

const systemPillars: LandingCard[] = [
  {
    title: 'Organized Health Records',
    description: 'Keep community NCD information structured and easier for authorized personnel to maintain.',
    icon: ClipboardList,
    tone: 'maroon',
  },
  {
    title: 'Geographic Health Mapping',
    description: 'Use public geographic context to help authorized teams understand where monitoring takes place.',
    icon: MapPinned,
    tone: 'orange',
  },
  {
    title: 'Data-Driven Monitoring',
    description: 'Review recorded information and community-level summaries to support informed health planning.',
    icon: Activity,
    tone: 'blue',
  },
]

const systemFeatures: FeatureCard[] = [
  {
    title: 'Dashboard',
    description: 'Authorized users review community health summaries and monitoring activity.',
    icon: Activity,
    tone: 'maroon',
    access: 'Authorized access',
  },
  {
    title: 'Community Health Map',
    description: 'Authorized users connect health monitoring with geographic context.',
    icon: MapPinned,
    tone: 'orange',
    access: 'Authorized access',
  },
  {
    title: 'Analytics',
    description: 'Authorized users review health data summaries that support community planning.',
    icon: Database,
    tone: 'blue',
    access: 'Authorized access',
  },
  {
    title: 'Household Management',
    description: 'Authorized users organize household references used in monitoring workflows.',
    icon: House,
    tone: 'green',
    access: 'Authorized access',
  },
  {
    title: 'NCD Records',
    description: 'Authorized health personnel maintain NCD information and follow-up records.',
    icon: ClipboardList,
    tone: 'red',
    access: 'Authorized access',
  },
  {
    title: 'NCD Information Center',
    description: 'Browse public education about NCD prevention, care, and healthy habits.',
    icon: HeartPulse,
    tone: 'gold',
    access: 'Public resource',
  },
]

function featurePositionClass(index: number): string {
  const offset = index - activeFeatureIndex.value
  const distance = Math.abs(offset)
  const side = offset < 0 ? 'left' : 'right'
  if (distance === 0) return 'is-active'
  if (distance === 1) return `is-near-${side}`
  if (distance === 2) return `is-far-${side}`
  return `is-away-${side}`
}

function selectFeature(index: number): void {
  activeFeatureIndex.value = index
}

function previousFeature(): void {
  activeFeatureIndex.value = Math.max(0, activeFeatureIndex.value - 1)
}

function nextFeature(): void {
  activeFeatureIndex.value = Math.min(systemFeatures.length - 1, activeFeatureIndex.value + 1)
}

function handleFeatureTouchStart(event: TouchEvent): void {
  featureTouchStartX = event.touches.length === 1 ? event.touches[0].clientX : null
}

function handleFeatureTouchEnd(event: TouchEvent): void {
  if (featureTouchStartX === null) return
  const touch = event.changedTouches[0]
  if (!touch) {
    featureTouchStartX = null
    return
  }
  const deltaX = touch.clientX - featureTouchStartX
  if (Math.abs(deltaX) > 40) {
    if (deltaX < 0) nextFeature()
    else previousFeature()
  }
  featureTouchStartX = null
}

const workflowSteps: WorkflowStep[] = [
  {
    number: '01',
    title: 'Authorized Access',
    description: 'Approved health personnel sign in with role-based access to protected tools.',
    icon: ShieldCheck,
    tone: 'maroon',
  },
  {
    number: '02',
    title: 'Manage Health Records',
    description: 'Authorized personnel organize household details and maintain NCD records.',
    icon: ClipboardList,
    tone: 'orange',
  },
  {
    number: '03',
    title: 'View Geographic Patterns',
    description: 'The health team uses the community map to review geographic context.',
    icon: MapPinned,
    tone: 'blue',
  },
  {
    number: '04',
    title: 'Monitor and Report',
    description: 'Community summaries help authorized users review information and plan follow-up.',
    icon: Lightbulb,
    tone: 'gold',
  },
]

const systemBenefits: LandingCard[] = [
  {
    title: 'Organized Health Records',
    description: 'Maintain structured NCD information for authorized community health personnel.',
    icon: ClipboardList,
    tone: 'maroon',
  },
  {
    title: 'Geographic Visualization',
    description: 'Review public map context alongside authorized community health monitoring.',
    icon: MapPinned,
    tone: 'orange',
  },
  {
    title: 'Data Monitoring',
    description: 'Follow community-level summaries and NCD monitoring information over time.',
    icon: HeartPulse,
    tone: 'red',
  },
  {
    title: 'Informed Community Health Planning',
    description: 'Use organized information to support local monitoring and planning decisions.',
    icon: Users,
    tone: 'green',
  },
]
</script>

<template>
  <div ref="landingRoot" class="public-landing">
    <section id="home" class="landing-hero" aria-labelledby="landing-title">
      <div class="landing-hero-inner">
        <div class="landing-hero-copy">
          <p class="landing-eyebrow"><span></span>BARANGAY SAN JUAN · TABACO CITY, ALBAY</p>
          <h1 id="landing-title">Barangay San Juan <em>NCD Monitoring</em> and Health Mapping System</h1>
          <p class="landing-hero-subtitle">Promoting a Healthier Community Through Digital Health Monitoring and Geographic Information Systems.</p>
          <p class="landing-hero-description">A digital platform designed to support community-level monitoring of Non-Communicable Diseases through organized health records, geographic visualization, and meaningful health information.</p>
          <div class="landing-hero-actions">
            <RouterLink class="landing-primary-button" :to="{ path: '/', hash: '#key-features' }">Explore the System <ArrowRight :size="17" /></RouterLink>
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

    <section id="system-overview" class="landing-section landing-overview" aria-labelledby="overview-title">
      <header class="landing-section-heading">
        <p class="landing-eyebrow"><span></span>ABOUT THE SYSTEM</p>
        <h2 id="overview-title">Digital Tools for Better Community Health Monitoring</h2>
        <p>The Barangay San Juan NCD Monitoring and Health Mapping System helps authorized personnel organize NCD information, view geographic context, and support community health planning.</p>
      </header>
      <div class="landing-pillar-grid">
        <article v-for="(pillar, index) in systemPillars" :key="pillar.title" class="landing-pillar-card" :class="pillar.tone">
          <div class="landing-pillar-visual" aria-hidden="true">
            <span class="landing-feature-icon" :class="pillar.tone"><component :is="pillar.icon" :size="23" /></span>
            <span class="landing-pillar-index">0{{ index + 1 }}</span>
          </div>
          <div class="landing-pillar-content">
            <h3>{{ pillar.title }}</h3>
            <p>{{ pillar.description }}</p>
          </div>
        </article>
      </div>
      <RouterLink class="landing-text-link" to="/about">Learn more about the system <ArrowRight :size="15" /></RouterLink>
    </section>

    <section id="key-features" class="landing-section landing-features" aria-labelledby="features-title">
      <header class="landing-section-heading">
        <p class="landing-eyebrow"><span></span>KEY FEATURES</p>
        <h2 id="features-title">Explore the System Features</h2>
        <p>Tools that support authorized users in managing information and reviewing community health data.</p>
      </header>
      <div class="landing-feature-carousel">
        <div
          id="landing-feature-carousel"
          class="landing-feature-carousel-window"
          role="region"
          aria-label="System features"
          aria-roledescription="carousel"
          tabindex="0"
          @keydown.left.prevent="previousFeature"
          @keydown.right.prevent="nextFeature"
          @touchstart.passive="handleFeatureTouchStart"
          @touchend.passive="handleFeatureTouchEnd"
        >
          <article
            v-for="(feature, index) in systemFeatures"
            :key="feature.title"
            class="landing-feature-slide landing-feature-card"
            :class="[feature.tone, featurePositionClass(index)]"
            role="group"
            aria-roledescription="slide"
            :aria-label="`${index + 1} of ${systemFeatures.length}: ${feature.title}`"
            :aria-hidden="index !== activeFeatureIndex"
            @click="selectFeature(index)"
          >
            <div class="landing-feature-card-top">
              <span class="landing-feature-icon" :class="feature.tone"><component :is="feature.icon" :size="22" /></span>
              <div class="landing-feature-card-meta">
                <span class="landing-feature-index" aria-hidden="true">{{ String(index + 1).padStart(2, '0') }}</span>
                <span class="landing-feature-access" :class="{ public: feature.access === 'Public resource' }">{{ feature.access }}</span>
              </div>
            </div>
            <h3>{{ feature.title }}</h3>
            <p>{{ feature.description }}</p>
          </article>
        </div>
        <div class="landing-feature-carousel-controls">
          <button type="button" aria-label="Previous feature" aria-controls="landing-feature-carousel" :disabled="activeFeatureIndex === 0" @click="previousFeature">
            <ChevronLeft :size="19" />
          </button>
          <div class="landing-feature-pagination" aria-label="Choose a feature">
            <button
              v-for="(feature, index) in systemFeatures"
              :key="feature.title"
              type="button"
              :class="{ active: index === activeFeatureIndex }"
              :aria-label="`Show ${feature.title}`"
              :aria-current="index === activeFeatureIndex ? 'true' : undefined"
              @click="selectFeature(index)"
            ></button>
          </div>
          <button type="button" aria-label="Next feature" aria-controls="landing-feature-carousel" :disabled="activeFeatureIndex === systemFeatures.length - 1" @click="nextFeature">
            <ChevronRight :size="19" />
          </button>
        </div>
      </div>
    </section>

    <section id="how-it-works" class="landing-section landing-workflow" aria-labelledby="workflow-title">
      <header class="landing-section-heading">
        <p class="landing-eyebrow"><span></span>HOW THE SYSTEM WORKS</p>
        <h2 id="workflow-title">How the System Works</h2>
        <p>Authorized users manage health records, monitor geographic patterns, and review community health data.</p>
      </header>
      <ol class="landing-step-grid">
        <li v-for="step in workflowSteps" :key="step.title" class="landing-step-card" :class="step.tone">
          <span class="landing-step-number">{{ step.number }}</span>
          <span class="landing-feature-icon" :class="step.tone"><component :is="step.icon" :size="20" /></span>
          <h3>{{ step.title }}</h3>
          <p>{{ step.description }}</p>
        </li>
      </ol>
    </section>

    <section id="system-benefits" class="landing-section landing-benefits" aria-labelledby="benefits-title">
      <div class="landing-benefits-inner">
        <div class="landing-benefits-copy">
          <p class="landing-eyebrow"><span></span>SYSTEM BENEFITS</p>
          <h2 id="benefits-title">A clearer view of community health.</h2>
          <p class="landing-benefits-intro">The system brings information and geographic context together to support organized monitoring and informed community health planning.</p>
          <div class="landing-benefit-grid">
            <article v-for="benefit in systemBenefits" :key="benefit.title" class="landing-benefit-card" :class="benefit.tone">
              <span class="landing-feature-icon" :class="benefit.tone"><component :is="benefit.icon" :size="20" /></span>
              <div><h3>{{ benefit.title }}</h3><p>{{ benefit.description }}</p></div>
            </article>
          </div>
        </div>
        <div class="landing-benefits-visual" aria-label="Illustration of health records, geographic mapping, and community summaries">
          <div class="landing-benefits-visual-heading"><span><MapPinned :size="18" /></span><div><b>Community Health Overview</b><small>HEALTH DATA + GEOGRAPHIC CONTEXT</small></div></div>
          <div class="landing-benefits-visual-map" aria-hidden="true"><span class="visual-road road-one"></span><span class="visual-road road-two"></span><i class="visual-location location-one"></i><i class="visual-location location-two"></i><i class="visual-location location-three"></i></div>
          <div class="landing-benefit-visual-legend"><span><i></i>Geographic context</span><span><Activity :size="14" />Monitoring summaries</span></div>
          <p>Illustrative overview only. No patient records or household locations are shown.</p>
        </div>
      </div>
    </section>

    <section class="landing-cta" aria-labelledby="cta-title">
      <div>
        <p class="landing-eyebrow"><span></span>FOR AUTHORIZED HEALTH PERSONNEL</p>
        <h2 id="cta-title">Support a healthier community with better information.</h2>
        <p>Authorized users can sign in to access the system’s health monitoring tools and community data.</p>
      </div>
      <RouterLink to="/login">Sign In <ArrowRight :size="17" /></RouterLink>
    </section>
  </div>
</template>

<style scoped>
.public-landing{--land-maroon:#642333;--land-red:#a63a45;--land-orange:#c46739;--land-ink:#342b2d;--land-copy:#687075;color:var(--land-ink)}
.public-landing *{box-sizing:border-box}
.public-landing p{line-height:1.75}
:global(html){scroll-behavior:smooth;scroll-padding-top:88px}
.landing-hero{position:relative;overflow:hidden;padding:66px max(26px,calc((100% - 1188px)/2)) 0;background:radial-gradient(ellipse at 85% 22%,#fff5ed 0,transparent 42%),linear-gradient(125deg,#fff 0%,#fffaf7 62%,#f8ebe5 100%)}
.landing-hero:before,.landing-hero:after{position:absolute;top:-210px;right:-190px;border:1px solid #8e3b4017;border-radius:50%;content:''}
.landing-hero:before{width:620px;height:620px}
.landing-hero:after{top:-145px;right:-125px;width:490px;height:490px;border-color:#8e3b4012}
.landing-hero-inner{position:relative;z-index:1;display:grid;grid-template-columns:minmax(0,1.05fr) minmax(370px,.85fr);align-items:center;gap:65px;max-width:1188px;margin:0 auto 54px}
.landing-hero-copy{max-width:660px}
.landing-eyebrow{display:flex;align-items:center;gap:9px;margin:0 0 12px;color:#8a3c42;font-size:10px;font-weight:800;letter-spacing:1.45px}
.landing-eyebrow>span{width:7px;height:7px;flex:none;border-radius:50%;background:#c66a42;box-shadow:0 0 0 4px #c66a4218}
.landing-hero h1{max-width:700px;margin:0;color:#52212e;font-size:clamp(35px,4.1vw,56px);font-weight:700;letter-spacing:-1.9px;line-height:1.1}
.landing-hero h1 em{color:#a63b45;font-style:normal}
.landing-hero-subtitle{max-width:650px;margin:18px 0 0;color:#70424b;font-size:16px;font-weight:600;line-height:1.65}
.landing-hero-description{max-width:620px;margin:13px 0 0;color:#656c72;font-size:14px;line-height:1.85}
.landing-hero-actions{display:flex;flex-wrap:wrap;gap:11px;margin-top:24px}
.landing-primary-button,.landing-secondary-button{display:inline-flex;min-height:46px;align-items:center;justify-content:center;gap:9px;padding:0 18px;border:1px solid #762d3d;border-radius:9px;color:#722b3a;font-size:13px;font-weight:700;text-decoration:none;transition:transform .18s ease,box-shadow .18s ease,background .18s ease}
.landing-primary-button{background:#762d3d;color:#fff;box-shadow:0 8px 18px #762d3d26}
.landing-secondary-button{background:#fff}
.landing-primary-button:hover,.landing-secondary-button:hover{transform:translateY(-2px);box-shadow:0 8px 20px #47263018}
.landing-trust-line{display:flex;align-items:center;gap:8px;margin-top:21px;color:#766a6a;font-size:12px}
.landing-trust-line svg{flex:none;color:#73896a}
.landing-map-card{position:relative;overflow:hidden;padding:12px;border:1px solid #e8dad3;border-radius:18px;background:#fff;box-shadow:0 22px 65px #49262a15}
.landing-map-card-head,.landing-map-card-head>div,.landing-map-card-foot{display:flex;align-items:center;justify-content:space-between}
.landing-map-card-head{padding:5px 5px 11px}
.landing-map-card-head>div{justify-content:flex-start;gap:8px}
.landing-map-card-head b{color:#51353a;font-size:13px}
.landing-map-card-head small{color:#8f7675;font-size:10px;font-weight:800;letter-spacing:1px}
.landing-map-dot{width:8px;height:8px;border-radius:50%;background:#6d9d70}
.landing-map-dot.loading{background:#da9d46}
.landing-map-dot.error{background:#a73b42}
.landing-map-canvas{height:300px;overflow:hidden;border-radius:12px;background:#f2eee7}
.landing-map-status{position:absolute;top:56px;left:22px;display:flex;align-items:center;gap:8px;padding:8px 10px;border:1px solid #e9dfd9;border-radius:8px;background:#fffffff0;color:#685b5e;font-size:12px}
.landing-map-status svg{flex:none}
.map-failure{max-width:80%;color:#93424a}
.landing-map-card-foot{justify-content:flex-start;gap:20px;padding:11px 6px 3px;color:#70787b;font-size:10px}
.landing-map-card-foot span{display:inline-flex;align-items:center;gap:6px}
.map-boundary-key,.map-road-key{display:inline-block;width:13px;height:3px;border-radius:3px;background:#8f2638}
.map-road-key{background:#b85632}
.landing-map-privacy{margin:8px 6px 2px;color:#879093;font-size:10px}
.landing-spinner{width:14px;height:14px;border:2px solid #e7d8d2;border-top-color:#843242;border-radius:50%;animation:land-spin .8s linear infinite}
.landing-hero-bottom{display:flex;align-items:center;justify-content:center;gap:18px;max-width:1188px;margin:0 auto;padding:18px 0;border-top:1px solid #eadbd7;color:#9a7e7b;font-size:10px;font-weight:800;letter-spacing:1.8px}
.landing-hero-bottom i{width:4px;height:4px;border-radius:50%;background:#c16a45}
.landing-section{width:min(1188px,100%);margin:0 auto;padding:70px 26px;opacity:0;transform:translateY(10px);transition:opacity .55s ease,transform .55s ease}
.landing-section.is-visible{opacity:1;transform:translateY(0)}
.landing-section-heading{max-width:760px;margin:0 auto 28px;text-align:center}
.landing-section-heading h2,.landing-benefits-copy h2{margin:0;color:#4d222d;font-size:clamp(25px,3vw,36px);letter-spacing:-.8px;line-height:1.2}
.landing-section-heading>p:last-child{margin:11px 0 0;color:var(--land-copy);font-size:14px;line-height:1.8}
.landing-overview .landing-section-heading,.landing-workflow .landing-section-heading{max-width:none;margin:0 0 28px;text-align:left}
.landing-overview .landing-section-heading{margin-bottom:25px}
.landing-features .landing-section-heading{max-width:880px;margin:0 auto 28px;text-align:left}
.landing-text-link{display:flex;width:max-content;align-items:center;gap:6px;margin:19px auto 0;color:#853340;font-size:13px;font-weight:700;text-decoration:none}
.landing-text-link:hover{color:#b24b44}
.landing-text-link:focus-visible,.landing-primary-button:focus-visible,.landing-secondary-button:focus-visible,.landing-cta>a:focus-visible{outline:3px solid #d38a4a;outline-offset:3px}
.landing-feature-icon{display:grid;place-items:center;flex:none;border-radius:12px}
.landing-pillar-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));align-items:stretch;gap:16px}
.landing-pillar-card{position:relative;min-height:262px;overflow:hidden;border:1px solid #eee4e0;border-radius:20px 20px 20px 7px;background:linear-gradient(155deg,#fff 0%,var(--pillar-wash) 100%);box-shadow:0 10px 24px #50232d09;transition:transform .22s ease,border-color .22s ease,box-shadow .22s ease}
.landing-pillar-card.maroon{--pillar-accent:#803345;--pillar-wash:#f8f0f0}
.landing-pillar-card.orange{--pillar-accent:#bd663c;--pillar-wash:#fbf2ea}
.landing-pillar-card.blue{--pillar-accent:#557f92;--pillar-wash:#eff5f7}
.landing-pillar-card:hover{transform:translateY(-4px);border-color:var(--pillar-accent);box-shadow:0 18px 34px #50232d18}
.landing-pillar-visual{position:relative;display:flex;height:100px;align-items:center;justify-content:space-between;overflow:hidden;padding:15px 22px 22px;background:linear-gradient(120deg,var(--pillar-accent),color-mix(in srgb,var(--pillar-accent) 76%,#fff));clip-path:polygon(0 0,100% 0,100% 72%,76% 100%,0 100%)}
.landing-pillar-visual:before,.landing-pillar-visual:after{position:absolute;border:1px solid #ffffff47;border-radius:50%;content:''}
.landing-pillar-visual:before{top:-58px;right:-19px;width:155px;height:155px}
.landing-pillar-visual:after{top:-25px;right:34px;width:91px;height:91px;border-color:#ffffff30}
.landing-pillar-card .landing-pillar-visual .landing-feature-icon{position:relative;z-index:1;display:grid;width:54px;height:54px;place-items:center;border:1px solid #ffffff80;border-radius:18px 18px 18px 7px;background:#ffffff25;color:#fff;box-shadow:0 8px 18px #3a17241c;backdrop-filter:blur(7px)}
.landing-pillar-index{position:relative;z-index:1;color:#fff;font-size:44px;font-weight:800;letter-spacing:-3px;line-height:1;opacity:.3}
.landing-pillar-content{padding:16px 23px 23px}
.landing-pillar-card h3{min-height:2.7em;margin:0;color:#4c2930;font-size:16px;line-height:1.35}
.landing-pillar-card p{margin:8px 0 0;color:#6b7378;font-size:12px;line-height:1.7}
.landing-feature-icon.maroon{background:#f4e8e8;color:#843242}
.landing-feature-icon.orange{background:#faeee6;color:#ae5734}
.landing-feature-icon.blue{background:#eaf1f5;color:#4c7489}
.landing-feature-icon.green{background:#edf3e9;color:#688159}
.landing-feature-icon.red{background:#fae9e8;color:#a13d42}
.landing-feature-icon.gold{background:#f8f1df;color:#a27a32}
.landing-features{max-width:none;background:#faf6f3}
.landing-feature-carousel{max-width:880px;margin:0 auto}
.landing-feature-carousel-window{position:relative;height:290px;overflow:hidden;outline:none;touch-action:pan-y}
.landing-feature-carousel-window:focus-visible{outline:2px solid #d38a4a;outline-offset:3px}
.landing-feature-slide{position:absolute;top:50%;left:50%;width:min(440px,calc(100% - 96px));height:222px;transform-origin:center;will-change:transform,opacity}
.landing-feature-slide.is-active{z-index:5;transform:translate(-50%,-50%);opacity:1;cursor:default}
.landing-feature-slide.is-near-left{z-index:4;transform:translate(-50%,-50%) translateX(-39%) scale(.72);opacity:.84}
.landing-feature-slide.is-near-right{z-index:4;transform:translate(-50%,-50%) translateX(39%) scale(.72);opacity:.84}
.landing-feature-slide.is-far-left{z-index:3;transform:translate(-50%,-50%) translateX(-64%) scale(.72);opacity:.64}
.landing-feature-slide.is-far-right{z-index:3;transform:translate(-50%,-50%) translateX(64%) scale(.72);opacity:.64}
.landing-feature-slide.is-away-left{z-index:0;transform:translate(-50%,-50%) translateX(-125%) scale(.45);opacity:0;pointer-events:none}
.landing-feature-slide.is-away-right{z-index:0;transform:translate(-50%,-50%) translateX(125%) scale(.45);opacity:0;pointer-events:none}
.landing-feature-card{position:absolute;isolation:isolate;display:flex;min-height:222px;flex-direction:column;align-items:flex-start;overflow:hidden;padding:20px;border:1px solid color-mix(in srgb,var(--feature-accent) 16%,#e8e3df);border-radius:20px 20px 20px 8px;background:radial-gradient(circle at 100% 0,color-mix(in srgb,var(--feature-accent) 9%,transparent) 0 90px,transparent 91px),linear-gradient(145deg,#fff 0%,var(--feature-wash) 100%);box-shadow:0 7px 20px #39242b09;transition:transform .42s cubic-bezier(.22,.68,0,1),opacity .32s ease,border-color .22s ease,box-shadow .22s ease}
.landing-feature-card:before{position:absolute;z-index:-1;top:-49px;right:-20px;width:144px;height:144px;border:1px solid color-mix(in srgb,var(--feature-accent) 22%,transparent);border-radius:50%;content:'';transition:transform .25s ease}
.landing-feature-card:after{position:absolute;bottom:0;left:20px;width:46px;height:3px;border-radius:4px 4px 0 0;background:var(--feature-accent);content:'';transition:width .22s ease}
.landing-feature-card.maroon{--feature-accent:#803345;--feature-wash:#f8f0f0}
.landing-feature-card.orange{--feature-accent:#bd663c;--feature-wash:#fbf2ea}
.landing-feature-card.blue{--feature-accent:#557f92;--feature-wash:#eff5f7}
.landing-feature-card.green{--feature-accent:#668658;--feature-wash:#f1f5ee}
.landing-feature-card.red{--feature-accent:#a13d42;--feature-wash:#fbefed}
.landing-feature-card.gold{--feature-accent:#a27a32;--feature-wash:#faf5e8}
.landing-feature-card:hover{border-color:var(--feature-accent);box-shadow:0 15px 28px #39242b14}
.landing-feature-card:hover:before{transform:scale(1.12)}
.landing-feature-card:hover:after{width:74px}
.landing-feature-slide:not(.is-active){cursor:pointer}
.landing-feature-slide:not(.is-active) .landing-feature-card-top{position:absolute;inset:0;align-items:center;justify-content:center}
.landing-feature-slide:not(.is-active) .landing-feature-icon,.landing-feature-slide:not(.is-active) .landing-feature-access,.landing-feature-slide:not(.is-active) h3,.landing-feature-slide:not(.is-active) p{opacity:0}
.landing-feature-slide:not(.is-active) .landing-feature-card-meta{display:block}
.landing-feature-slide:not(.is-active) .landing-feature-index{position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);font-size:42px;opacity:.52}
.landing-feature-card-top{position:relative;z-index:1;display:flex;width:100%;align-items:flex-start;justify-content:space-between}
.landing-feature-card .landing-feature-icon{width:54px;height:54px;border:1px solid color-mix(in srgb,var(--feature-accent) 13%,white);border-radius:18px 18px 18px 6px;box-shadow:0 7px 16px color-mix(in srgb,var(--feature-accent) 13%,transparent)}
.landing-feature-card-meta{display:grid;justify-items:end;gap:6px}
.landing-feature-index{color:var(--feature-accent);font-size:34px;font-weight:800;letter-spacing:-2px;line-height:.9;opacity:.34}
.landing-feature-access{display:inline-flex;max-width:120px;align-items:center;justify-content:center;padding:4px 9px;border-radius:20px;background:color-mix(in srgb,var(--feature-accent) 10%,white);color:var(--feature-accent);font-size:9px;font-weight:700;line-height:1.35;text-align:center}
.landing-feature-access.public{background:#edf4e9;color:#56714c}
.landing-feature-card h3{position:relative;z-index:1;min-height:42px;margin:17px 0 0;color:#4c2930;font-size:16px;line-height:1.35}
.landing-feature-card p{position:relative;z-index:1;margin:7px 0 10px;color:#6b7378;font-size:12px;line-height:1.65}
.landing-feature-carousel-controls{display:flex;align-items:center;justify-content:center;gap:18px;margin:8px auto 0}
.landing-feature-carousel-controls>button{display:grid;width:38px;height:38px;place-items:center;border:1px solid #e3d5d0;border-radius:50%;background:#fff;color:#78313d;cursor:pointer;transition:background .18s ease,border-color .18s ease,transform .18s ease}
.landing-feature-carousel-controls>button:hover:not(:disabled){transform:translateY(-2px);border-color:#b86a50;background:#fff8f3}
.landing-feature-carousel-controls>button:focus-visible,.landing-feature-pagination button:focus-visible{outline:3px solid #d38a4a;outline-offset:3px}
.landing-feature-carousel-controls>button:disabled{opacity:.42;cursor:not-allowed}
.landing-feature-pagination{display:flex;align-items:center;gap:8px}
.landing-feature-pagination button{width:8px;height:8px;padding:0;border:0;border-radius:8px;background:#d8cbc5;cursor:pointer;transition:width .2s ease,background .2s ease}
.landing-feature-pagination button.active{width:24px;background:#843242}
.landing-workflow{padding-top:74px;padding-bottom:74px}
.landing-step-grid{position:relative;display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:0;padding:22px 14px;border:1px solid #efe3dd;border-radius:20px;background:linear-gradient(120deg,#fffaf7,#fff 48%,#fbf5f0);list-style:none}
.landing-step-grid:before{position:absolute;top:43px;right:12.5%;left:12.5%;height:2px;background:linear-gradient(90deg,#d9b8b1,#e8d8cf 55%,#c9d7d9);content:''}
.landing-step-card{position:relative;min-width:0;min-height:204px;padding:0 17px 12px;text-align:center}
.landing-step-card:not(:last-child):after{position:absolute;top:75px;right:-6px;bottom:10px;border-right:1px solid #eadfda;content:''}
.landing-step-card.maroon{--step-accent:#803345;--step-wash:#f4e8eb}
.landing-step-card.orange{--step-accent:#bd663c;--step-wash:#faeee6}
.landing-step-card.blue{--step-accent:#557f92;--step-wash:#eaf1f5}
.landing-step-card.gold{--step-accent:#a27a32;--step-wash:#f8f1df}
.landing-step-number{position:relative;z-index:1;display:grid;width:42px;height:42px;place-items:center;margin:0 auto 12px;border:1px solid color-mix(in srgb,var(--step-accent) 25%,white);border-radius:15px 15px 15px 5px;background:var(--step-wash);color:var(--step-accent);font-size:11px;font-weight:800;letter-spacing:.5px}
.landing-step-card .landing-feature-icon{width:42px;height:42px;margin:0 auto}
.landing-step-card h3{display:flex;min-height:42px;align-items:center;justify-content:center;margin:12px 0 0;color:#4c2930;font-size:14px;line-height:1.4}
.landing-step-card p{margin:5px 0 0;color:#6b7378;font-size:11px;line-height:1.65}
.landing-benefits{width:100%;max-width:none;background:linear-gradient(180deg,#fffaf7,#f8f2ee)}
.landing-benefits-inner{display:grid;max-width:1136px;grid-template-columns:minmax(0,1fr) minmax(340px,.86fr);align-items:center;gap:50px;margin:0 auto}
.landing-benefits-copy h2{max-width:540px}
.landing-benefits-intro{max-width:620px;margin:11px 0 22px;color:var(--land-copy);font-size:14px;line-height:1.8}
.landing-benefit-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));align-items:stretch;column-gap:20px;margin-top:8px}
.landing-benefit-card{display:flex;min-height:112px;align-items:flex-start;gap:12px;padding:15px 8px 13px 0;border:0;border-bottom:1px solid #e5d8d2;border-radius:0;background:transparent}
.landing-benefit-card .landing-feature-icon{width:40px;height:40px;border-radius:13px 13px 13px 5px}
.landing-benefit-card>div{flex:1;min-width:0}
.landing-benefit-card h3{min-height:36px;margin:0;color:#4c2930;font-size:12px;line-height:1.45}
.landing-benefit-card p{margin:5px 0 0;color:#6b7378;font-size:10px;line-height:1.6}
.landing-benefits-visual{overflow:hidden;padding:18px;border:1px solid #eadbd5;border-radius:18px;background:linear-gradient(145deg,#fff,#fff9f5);box-shadow:0 14px 36px #50232d0d}
.landing-benefits-visual-heading{display:flex;align-items:center;gap:10px}
.landing-benefits-visual-heading>span{display:grid;width:38px;height:38px;place-items:center;border-radius:11px;background:#f4e8e8;color:#843242}
.landing-benefits-visual-heading>div{display:grid;gap:3px}
.landing-benefits-visual-heading b{color:#4c2930;font-size:12px}
.landing-benefits-visual-heading small{color:#8b7778;font-size:8px;font-weight:800;letter-spacing:.8px}
.landing-benefits-visual-map{position:relative;height:188px;overflow:hidden;margin-top:14px;border:1px solid #e8e6dd;border-radius:12px;background:linear-gradient(135deg,#edf1e8,#f6f1e7 56%,#e8eee8)}
.landing-benefits-visual-map:before,.landing-benefits-visual-map:after{position:absolute;border:1px solid #78977466;border-radius:45% 55% 52% 48%;content:''}
.landing-benefits-visual-map:before{inset:23px 15% 17px 18%;transform:rotate(-14deg)}
.landing-benefits-visual-map:after{inset:43px 28% 32px 32%;border-color:#b26c5666;transform:rotate(21deg)}
.visual-road{position:absolute;z-index:1;height:4px;border:1px solid #fff9;border-radius:4px;background:#d18b70}
.road-one{top:48%;left:-6%;width:115%;transform:rotate(-14deg)}
.road-two{top:38%;left:17%;width:75%;transform:rotate(35deg);background:#d5a77c}
.visual-location{position:absolute;z-index:2;width:11px;height:11px;border:2px solid #fff;border-radius:50%;background:#843242;box-shadow:0 2px 6px #39242b33}
.location-one{top:34%;left:34%}.location-two{top:58%;left:58%;background:#c46739}.location-three{top:29%;left:71%;background:#607d66}
.landing-benefit-visual-legend{display:flex;flex-wrap:wrap;gap:14px;margin-top:13px}
.landing-benefit-visual-legend span{display:flex;align-items:center;gap:6px;color:#70787b;font-size:9px}
.landing-benefit-visual-legend i{width:9px;height:9px;border-radius:50%;background:#843242}
.landing-benefit-visual-legend svg{color:#c46739}
.landing-benefits-visual>p{margin:12px 0 0;color:#879093;font-size:9px;line-height:1.5}
.landing-cta{display:flex;align-items:center;justify-content:space-between;gap:24px;padding:42px max(26px,calc((100% - 1188px)/2));background:linear-gradient(110deg,#5b202f,#82303e 65%,#a94840);color:#fff}
.landing-cta .landing-eyebrow{color:#f2cbb7}
.landing-cta .landing-eyebrow>span{background:#e9a86f}
.landing-cta h2{max-width:670px;margin:0;color:#fff;font-size:clamp(24px,3vw,34px);letter-spacing:-.7px;line-height:1.25}
.landing-cta p:not(.landing-eyebrow){max-width:720px;margin:8px 0 0;color:#f0dfe0;font-size:14px;line-height:1.8}
.landing-cta>a{display:inline-flex;min-height:46px;flex:none;align-items:center;gap:9px;padding:0 17px;border:1px solid #fff9;border-radius:9px;background:#fff;color:#682b38;font-size:13px;font-weight:800;text-decoration:none;transition:transform .18s ease,box-shadow .18s ease}
.landing-cta>a:hover{transform:translateY(-2px);box-shadow:0 9px 22px #2b0d1740}
:global(.public-site.dark-mode .public-landing){--land-ink:#e5ebf2;--land-copy:#b8c4cf;color:var(--land-ink)}
:global(.public-site.dark-mode .landing-hero){background:radial-gradient(ellipse at 85% 22%,rgba(166,58,69,.16) 0,transparent 46%),linear-gradient(125deg,#121a24 0%,#16202b 62%,#231922 100%)}
:global(.public-site.dark-mode .landing-hero:before){border-color:rgba(240,161,161,.1)}
:global(.public-site.dark-mode .landing-hero:after){border-color:rgba(240,161,161,.07)}
:global(.public-site.dark-mode .landing-eyebrow){color:#f0a1a1}
:global(.public-site.dark-mode .landing-hero h1),:global(.public-site.dark-mode .landing-section-heading h2),:global(.public-site.dark-mode .landing-overview-copy h2),:global(.public-site.dark-mode .landing-benefits-copy h2){color:#f2dfe0}
:global(.public-site.dark-mode .landing-hero h1 em){color:#f09195}
:global(.public-site.dark-mode .landing-hero-subtitle){color:#e6c4c7}
:global(.public-site.dark-mode .landing-hero-description),:global(.public-site.dark-mode .landing-trust-line),:global(.public-site.dark-mode .landing-section-heading>p:last-child),:global(.public-site.dark-mode .landing-overview-copy>p:not(.landing-eyebrow)),:global(.public-site.dark-mode .landing-feature-card p),:global(.public-site.dark-mode .landing-pillar-card p),:global(.public-site.dark-mode .landing-step-card p),:global(.public-site.dark-mode .landing-benefit-card p),:global(.public-site.dark-mode .landing-benefits-intro){color:#b8c4cf}
:global(.public-site.dark-mode .landing-map-card),:global(.public-site.dark-mode .landing-pillar-card),:global(.public-site.dark-mode .landing-feature-card),:global(.public-site.dark-mode .landing-step-card),:global(.public-site.dark-mode .landing-benefit-card),:global(.public-site.dark-mode .landing-benefits-visual){border-color:#34414f;background:#1a2530;box-shadow:0 9px 24px rgba(0,0,0,.24)}
:global(.public-site.dark-mode .landing-map-card-head b),:global(.public-site.dark-mode .landing-pillar-card h3),:global(.public-site.dark-mode .landing-feature-card h3),:global(.public-site.dark-mode .landing-step-card h3),:global(.public-site.dark-mode .landing-benefit-card h3),:global(.public-site.dark-mode .landing-benefits-visual-heading b){color:#eef2f7}
:global(.public-site.dark-mode .landing-map-card-head small),:global(.public-site.dark-mode .landing-map-privacy),:global(.public-site.dark-mode .landing-map-card-foot){color:#a8b5c2}
:global(.public-site.dark-mode .landing-map-canvas){filter:brightness(.9) contrast(1.04) saturate(.9)}
:global(.public-site.dark-mode .landing-map-status){border-color:#3e4d5c;background:rgba(26,37,48,.94);color:#dce4ec}
:global(.public-site.dark-mode .landing-map-privacy){color:#a8b5c2}
:global(.public-site.dark-mode .landing-hero-bottom){border-top-color:#2d3b49;color:#c4b7bc}
:global(.public-site.dark-mode .landing-pillar-card),:global(.public-site.dark-mode .landing-feature-card),:global(.public-site.dark-mode .landing-step-card),:global(.public-site.dark-mode .landing-benefit-card),:global(.public-site.dark-mode .landing-benefits-visual){background:#202c37}
:global(.public-site.dark-mode .landing-pillar-card.maroon){--pillar-accent:#89384b;--pillar-wash:#30232a}
:global(.public-site.dark-mode .landing-pillar-card.orange){--pillar-accent:#96512e;--pillar-wash:#302820}
:global(.public-site.dark-mode .landing-pillar-card.blue){--pillar-accent:#356679;--pillar-wash:#222f38}
:global(.public-site.dark-mode .landing-feature-card.maroon){--feature-accent:#e08a9b;--feature-wash:#30232a}
:global(.public-site.dark-mode .landing-feature-card.orange){--feature-accent:#e7a071;--feature-wash:#302820}
:global(.public-site.dark-mode .landing-feature-card.blue){--feature-accent:#91bfd1;--feature-wash:#222f38}
:global(.public-site.dark-mode .landing-feature-card.green){--feature-accent:#a1c88e;--feature-wash:#253027}
:global(.public-site.dark-mode .landing-feature-card.red){--feature-accent:#e99396;--feature-wash:#322326}
:global(.public-site.dark-mode .landing-feature-card.gold){--feature-accent:#e2c47a;--feature-wash:#302d22}
:global(.public-site.dark-mode .landing-feature-card){background:radial-gradient(circle at 100% 0,color-mix(in srgb,var(--feature-accent) 14%,transparent) 0 90px,transparent 91px),linear-gradient(145deg,#202c37 0%,color-mix(in srgb,var(--feature-wash) 45%,#202c37) 100%)}
:global(.public-site.dark-mode .landing-feature-access){background:color-mix(in srgb,var(--feature-accent) 15%,#202c37);color:var(--feature-accent)}
:global(.public-site.dark-mode .landing-feature-access.public){background:#293a30;color:#bed7ad}
:global(.public-site.dark-mode .landing-feature-carousel-controls>button){border-color:#3e4d5c;background:#202c37;color:#f0a1a1}
:global(.public-site.dark-mode .landing-feature-pagination button){background:#52616f}
:global(.public-site.dark-mode .landing-feature-pagination button.active){background:#f09195}
:global(.public-site.dark-mode .landing-feature-carousel-window:focus-visible){outline-color:#f09195}
:global(.public-site.dark-mode .landing-step-card.maroon){--step-accent:#e08a9b;--step-wash:#38272f}
:global(.public-site.dark-mode .landing-step-card.orange){--step-accent:#e7a071;--step-wash:#382d26}
:global(.public-site.dark-mode .landing-step-card.blue){--step-accent:#91bfd1;--step-wash:#273640}
:global(.public-site.dark-mode .landing-step-card.gold){--step-accent:#e2c47a;--step-wash:#383221}
:global(.public-site.dark-mode .landing-step-grid){border-color:#34414f;background:linear-gradient(120deg,#1c2630,#202a34 48%,#232b33)}
:global(.public-site.dark-mode .landing-step-card:not(:last-child):after){border-right-color:#3a4652}
:global(.public-site.dark-mode .landing-benefit-card){border-bottom-color:#364451;background:transparent}
:global(.public-site.dark-mode .landing-pillar-card .landing-pillar-visual .landing-feature-icon){border-color:#ffffff80;background:#ffffff25;color:#fff}
:global(.public-site.dark-mode .landing-features){background:#151f29}
:global(.public-site.dark-mode .landing-benefits){background:linear-gradient(180deg,#151f29,#0e141b)}
:global(.public-site.dark-mode .landing-feature-icon.maroon){background:#382228;color:#f3a8ab}
:global(.public-site.dark-mode .landing-feature-icon.orange){background:#3a2a20;color:#ffb484}
:global(.public-site.dark-mode .landing-feature-icon.blue){background:#1f3145;color:#a9ceff}
:global(.public-site.dark-mode .landing-feature-icon.green){background:#1e3528;color:#93e5ad}
:global(.public-site.dark-mode .landing-feature-icon.red){background:#3a2226;color:#ffadb1}
:global(.public-site.dark-mode .landing-feature-icon.gold){background:#38311d;color:#f1ce6b}
:global(.public-site.dark-mode .landing-text-link){color:#f2a5a6}
:global(.public-site.dark-mode .landing-secondary-button){border-color:#4b5c6e;background:#1c2732;color:#f1dfe0}
:global(.public-site.dark-mode .landing-primary-button){border-color:#a53a45;background:#96323e}
:global(.public-site.dark-mode .landing-map-status svg){color:#e39b8e}
:global(.public-site.dark-mode .landing-spinner){border-color:#34414f;border-top-color:#f09195}
:global(.public-site.dark-mode .landing-benefits-visual-heading>span){background:#382228;color:#f3a8ab}
:global(.public-site.dark-mode .landing-benefits-visual-heading small),:global(.public-site.dark-mode .landing-benefit-visual-legend span),:global(.public-site.dark-mode .landing-benefits-visual>p){color:#a8b5c2}
:global(.public-site.dark-mode .landing-benefits-visual-map){border-color:#44533f;background:linear-gradient(135deg,#26362d,#353229 56%,#25362d)}
:global(.public-site.dark-mode .landing-benefit-visual-legend svg){color:#f09195}
:global(.public-site.dark-mode .landing-feature-access){background:color-mix(in srgb,var(--feature-accent) 15%,#202c37);color:var(--feature-accent)}
:global(.public-site.dark-mode .landing-feature-access.public){background:#263b2d;color:#b1d49a}
:global(.public-site.dark-mode .landing-step-number){border-color:#4c3942;background:#202c37;color:#f0a1a1}
:global(.public-site.dark-mode .landing-step-grid:before){background:#4b3740}
:global(.public-site.dark-mode .landing-cta){background:linear-gradient(110deg,#3d1724,#652533 65%,#7c3430)}
@keyframes land-spin{to{transform:rotate(360deg)}}
@media(max-width:1100px){
  .landing-hero{padding-right:24px;padding-left:24px}
  .landing-hero-inner{grid-template-columns:minmax(0,1fr) minmax(320px,.9fr);gap:38px}
  .landing-section{padding-right:24px;padding-left:24px}
  .landing-cta{padding-right:24px;padding-left:24px}
}
@media(max-width:900px){
  .landing-hero-inner{grid-template-columns:minmax(0,1fr) minmax(290px,.9fr);gap:26px}
  .landing-hero h1{font-size:clamp(34px,4.4vw,47px)}
  .landing-map-canvas{height:270px}
  .landing-step-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .landing-step-grid:before{display:none}
  .landing-step-card:not(:last-child):after{display:none}
  .landing-benefits-inner{grid-template-columns:minmax(0,1fr) minmax(300px,.8fr);gap:28px}
  .landing-benefit-grid{grid-template-columns:1fr}
}
@media(max-width:760px){
  :global(html){scroll-padding-top:78px}
  .landing-hero{padding:38px 20px 0}
  .landing-hero-inner{grid-template-columns:1fr;gap:28px;margin-bottom:36px}
  .landing-hero-copy,.landing-map-card{max-width:620px;margin-right:auto;margin-left:auto}
  .landing-hero h1{max-width:620px;font-size:clamp(36px,8vw,48px)}
  .landing-map-canvas{height:255px}
  .landing-hero-bottom{gap:10px;font-size:9px;letter-spacing:1px}
  .landing-section{padding:54px 20px}
  .landing-benefits-inner{grid-template-columns:1fr;gap:28px}
  .landing-pillar-grid{grid-template-columns:1fr}
  .landing-step-grid{grid-template-columns:1fr;gap:12px}
  .landing-step-grid:before{position:absolute;top:24px;bottom:24px;left:49px;display:block;width:2px;height:auto;background:#ead8d3}
  .landing-step-card{display:grid;grid-template-columns:38px 42px minmax(0,1fr);align-items:center;column-gap:11px;padding:16px;text-align:left}
  .landing-step-number{grid-column:1;grid-row:1;width:36px;height:36px;margin:0}
  .landing-step-card .landing-feature-icon{grid-column:2;grid-row:1;width:38px;height:38px;margin:0}
  .landing-step-card h3{grid-column:3;grid-row:1;margin:0;font-size:14px}
  .landing-step-card p{grid-column:2 / -1;grid-row:2;margin:9px 0 0}
  .landing-cta{align-items:center;flex-direction:column;padding:34px 20px;text-align:center}
}
@media(max-width:520px){
  .landing-hero{padding-right:16px;padding-left:16px}
  .landing-hero h1{font-size:35px;letter-spacing:-1.15px}
  .landing-hero-subtitle{font-size:15px}
  .landing-hero-description{font-size:13px}
  .landing-hero-bottom{flex-wrap:wrap;justify-content:flex-start}
  .landing-map-canvas{height:220px}
  .landing-section{padding:46px 16px}
  .landing-section-heading{margin-bottom:22px;text-align:left}
  .landing-overview .landing-section-heading,.landing-features .landing-section-heading,.landing-workflow .landing-section-heading{margin-bottom:22px}
  .landing-benefit-grid{grid-template-columns:1fr}
  .landing-feature-carousel-window{height:310px}
  .landing-feature-slide{width:min(440px,calc(100% - 74px));height:240px}
  .landing-feature-card{min-height:240px}
  .landing-benefits-visual{padding:14px}
  .landing-benefits-visual-map{height:160px}
  .landing-cta{padding:30px 16px}
  .landing-hero-actions{align-items:stretch;flex-direction:column}
  .landing-hero-actions>a{width:100%}
}
@media(max-width:350px){
  .landing-feature-carousel-window{height:340px}
  .landing-feature-slide{height:270px}
  .landing-feature-card{min-height:270px}
}
@media(prefers-reduced-motion:reduce){
  :global(html){scroll-behavior:auto}
  .landing-section{opacity:1;transform:none;transition:none}
  .landing-spinner{animation:none}
  .landing-primary-button,.landing-secondary-button,.landing-pillar-card,.landing-feature-card,.landing-feature-slide,.landing-cta>a{transition:none}
}
</style>
