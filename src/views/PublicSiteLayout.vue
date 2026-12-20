<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import {
  Activity, ArrowUpRight, Clock3, Mail, MapPin, Menu, Moon, Phone, Sun, X,
} from 'lucide-vue-next'
import { projectDevelopers, projectProponent } from '../content/projectInfo'
import { fetchContactOffice, type ContactOffice } from '../services/contactDirectory'
import { useAuthStore } from '../stores/auth'
import { useTheme } from '../composables/useTheme'

const route = useRoute()
const auth = useAuthStore()
const menuOpen = ref(false)
const { darkMode, toggleTheme } = useTheme()
const activeSection = ref('home')
const office = ref<ContactOffice | null>(null)
const officeUnavailable = ref(false)
const isLanding = computed(() => route.path === '/')
const sections = [
  { label: 'Home', id: 'home', path: '/' },
  { label: 'About', id: 'about-preview', path: '/about' },
  { label: 'NCD Information', id: 'ncd-preview', path: '/ncd-information' },
  { label: 'Contact & Support', id: 'contact-preview', path: '/contact-support' },
]
let sectionObserver: IntersectionObserver | null = null

function closeMenu() {
  menuOpen.value = false
}

function navigateToSection(id: string) {
  closeMenu()
  activeSection.value = id === 'home' ? 'home' : id
  const behavior = window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth'
  document.getElementById(id)?.scrollIntoView({ behavior, block: 'start' })
}

function isActive(section: typeof sections[number]) {
  return isLanding.value
    ? activeSection.value === section.id
    : route.path === section.path
}

function phoneHref(number?: string | null) {
  if (!number?.trim()) return ''
  const sanitized = number.trim().replace(/[^\d+*#;,]/g, '')
  return /\d/.test(sanitized) ? `tel:${sanitized}` : ''
}

function trackLandingSections() {
  sectionObserver?.disconnect()
  sectionObserver = null
  if (!isLanding.value || !('IntersectionObserver' in window)) return

  sectionObserver = new IntersectionObserver((entries) => {
    const visible = entries
      .filter(entry => entry.isIntersecting)
      .sort((left, right) => right.intersectionRatio - left.intersectionRatio)[0]
    if (visible?.target.id) activeSection.value = visible.target.id
  }, { rootMargin: '-24% 0px -58% 0px', threshold: [0, 0.15, 0.35, 0.6] })

  for (const section of sections) {
    const element = document.getElementById(section.id)
    if (element) sectionObserver.observe(element)
  }
}

async function loadOfficeDetails() {
  try {
    office.value = await fetchContactOffice()
    officeUnavailable.value = false
  } catch {
    office.value = null
    officeUnavailable.value = true
  }
}

watch(() => route.path, async () => {
  closeMenu()
  if (isLanding.value) activeSection.value = 'home'
  await nextTick()
  trackLandingSections()
})

onMounted(() => {
  void loadOfficeDetails()
  trackLandingSections()
})

onBeforeUnmount(() => sectionObserver?.disconnect())
</script>

<template>
  <div class="public-site" :class="{ 'dark-mode': darkMode }">
    <a class="skip-link" href="#public-main">Skip to content</a>
    <header class="public-header">
      <div class="public-header-inner">
        <RouterLink class="public-brand" to="/" aria-label="Barangay San Juan health system home" @click="closeMenu">
          <span class="public-brand-mark"><Activity :size="23" /></span>
          <span class="public-brand-copy"><b>Barangay San Juan</b><small>NCD MONITORING &amp; HEALTH MAPPING</small></span>
        </RouterLink>
        <div class="public-header-controls">
          <nav id="public-navigation" class="public-navigation" :class="{ open: menuOpen }" aria-label="Public navigation">
            <template v-for="section in sections" :key="section.id">
              <a v-if="isLanding" :href="`#${section.id}`" :class="{ active: isActive(section) }" :aria-current="isActive(section) ? 'page' : undefined" @click.prevent="navigateToSection(section.id)">{{ section.label }}</a>
              <RouterLink v-else :to="section.path" :class="{ active: isActive(section) }" :aria-current="isActive(section) ? 'page' : undefined" @click="closeMenu">{{ section.label }}</RouterLink>
            </template>
            <RouterLink v-if="auth.isAuthenticated" class="public-sign-in public-sign-in-mobile" to="/app" @click="closeMenu">Open system <ArrowUpRight :size="15" /></RouterLink>
            <RouterLink v-else class="public-sign-in public-sign-in-mobile" to="/login" @click="closeMenu">Sign In <ArrowUpRight :size="15" /></RouterLink>
          </nav>
          <button
            class="public-theme-toggle"
            type="button"
            :aria-label="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :title="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :aria-pressed="darkMode"
            @click="toggleTheme"
          >
            <Sun v-if="darkMode" :size="18" />
            <Moon v-else :size="18" />
          </button>
          <RouterLink v-if="auth.isAuthenticated" class="public-sign-in public-sign-in-desktop" to="/app" @click="closeMenu">Open system <ArrowUpRight :size="15" /></RouterLink>
          <RouterLink v-else class="public-sign-in public-sign-in-desktop" to="/login" @click="closeMenu">Sign In <ArrowUpRight :size="15" /></RouterLink>
          <button class="public-menu-toggle" type="button" :aria-expanded="menuOpen" aria-controls="public-navigation" :aria-label="menuOpen ? 'Close navigation menu' : 'Open navigation menu'" @click="menuOpen = !menuOpen">
            <X v-if="menuOpen" :size="21" /><Menu v-else :size="21" />
          </button>
        </div>
      </div>
    </header>

    <main id="public-main" class="public-main">
      <RouterView />
    </main>

    <footer class="public-footer">
      <div class="public-footer-main">
        <div class="public-footer-brand">
          <RouterLink class="public-footer-lockup" to="/">
            <span class="public-brand-mark"><Activity :size="22" /></span>
            <span><b>Barangay San Juan</b><small>NCD Monitoring &amp; Health Mapping System</small></span>
          </RouterLink>
          <p>A community health platform for organized NCD monitoring, geographic context, and accessible health education.</p>
        </div>
        <nav class="public-footer-links" aria-label="Quick links">
          <h2>Quick Links</h2>
          <RouterLink to="/">Home</RouterLink>
          <RouterLink to="/about">About the System</RouterLink>
          <RouterLink to="/ncd-information">NCD Information</RouterLink>
          <RouterLink to="/contact-support">Contact &amp; Health Support</RouterLink>
          <RouterLink to="/login">Sign In</RouterLink>
        </nav>
        <div class="public-footer-contact">
          <h2>Contact Information</h2>
          <p><MapPin :size="16" />Barangay San Juan, Tabaco City, Albay</p>
          <p v-if="office?.is_published && office.address"><MapPin :size="16" />{{ office.address }}</p>
          <a v-if="office?.is_published && phoneHref(office.contact_number)" :href="phoneHref(office.contact_number)"><Phone :size="16" />{{ office.contact_number }}</a>
          <a v-if="office?.is_published && office.email" :href="`mailto:${office.email}`"><Mail :size="16" />{{ office.email }}</a>
          <p v-if="office?.is_published && office.office_hours"><Clock3 :size="16" />{{ office.office_hours }}</p>
          <p v-if="!office?.is_published">{{ officeUnavailable ? 'Verified office details are temporarily unavailable.' : 'Official contact details will appear when verified and published.' }}</p>
        </div>
        <div class="public-footer-project">
          <h2>Project Team</h2>
          <p><b>Proponent</b>{{ projectProponent.name }}</p>
          <p><b>Developers</b>{{ projectDevelopers.map(person => person.name).join(' · ') }}</p>
        </div>
      </div>
      <div class="public-footer-bottom">
        <span>© 2026 Barangay San Juan NCD Monitoring and Health Mapping System. All rights reserved.</span>
        <span>Health information is educational and does not replace professional medical advice.</span>
      </div>
    </footer>
  </div>
</template>

<style scoped>
.public-site{min-height:100vh;background:#fbf9f7;color:#362a2c;font-family:Poppins,sans-serif}
.skip-link{position:fixed;z-index:120;top:-60px;left:16px;padding:10px 14px;border-radius:8px;background:#fff;color:#672533;box-shadow:0 6px 20px #0002}
.skip-link:focus{top:12px}
.public-header{position:sticky;z-index:50;top:0;border-bottom:1px solid #eee6e2;background:rgba(255,255,255,.94);backdrop-filter:blur(16px)}
.public-header-inner{display:flex;width:min(1240px,100%);height:78px;align-items:center;justify-content:space-between;gap:24px;margin:0 auto;padding:0 26px}
.public-brand,.public-footer-lockup{display:flex;align-items:center;gap:11px;color:inherit;text-decoration:none}
.public-brand-mark{display:grid;width:43px;height:43px;flex:none;place-items:center;border-radius:13px;background:linear-gradient(145deg,#702537,#a53a40);color:#fff}
.public-brand-copy,.public-footer-lockup>span:last-child{display:grid;gap:3px}
.public-brand-copy b,.public-footer-lockup b{color:#50212c;font-size:13px;font-weight:700}
.public-brand-copy small,.public-footer-lockup small{color:#8b7778;font-size:8px;font-weight:700;letter-spacing:1px}
.public-header-controls{display:flex;align-items:center;gap:14px}
.public-navigation{display:flex;align-items:center;gap:25px}
.public-navigation>a:not(.public-sign-in){position:relative;padding:11px 0;color:#66585a;font-size:11px;font-weight:600;text-decoration:none;transition:color .18s ease}
.public-navigation>a:not(.public-sign-in):hover,.public-navigation>a.active{color:#842d3c}
.public-navigation>a.active:after{position:absolute;right:0;bottom:2px;left:0;height:2px;border-radius:2px;background:#a43b43;content:''}
.public-theme-toggle{display:grid;width:40px;height:40px;flex:none;place-items:center;border:1px solid #e8ded9;border-radius:10px;background:#fff;color:#66585a;transition:background .18s ease,border-color .18s ease,color .18s ease,transform .18s ease}
.public-theme-toggle:hover{transform:translateY(-1px);border-color:#d4b4b0;background:#fff8f6;color:#762c3b}
.public-theme-toggle:focus-visible,.public-menu-toggle:focus-visible{outline:2px solid #a43b43;outline-offset:2px}
.public-sign-in{display:inline-flex;min-height:42px;align-items:center;justify-content:center;gap:8px;padding:0 17px;border:1px solid #762c3b;border-radius:9px;background:#762c3b;color:white;font-size:11px;font-weight:700;text-decoration:none;box-shadow:0 6px 16px #762c3b24;transition:transform .18s ease,background .18s ease}
.public-sign-in:hover{transform:translateY(-1px);background:#5e202e}
.public-sign-in-mobile{display:none}
.public-menu-toggle{display:none;width:42px;height:42px;place-items:center;border:1px solid #e8ded9;border-radius:10px;background:#fff;color:#702638}
.public-main{min-height:55vh}
.public-footer{background:#451a27;color:#fff}
.public-footer-main{display:grid;width:min(1240px,100%);grid-template-columns:1.35fr 1fr 1.2fr 1fr;gap:34px;margin:0 auto;padding:48px 26px 40px}
.public-footer-lockup .public-brand-mark{background:#fff;color:#762c3b}
.public-footer-lockup b{color:#fff}
.public-footer-lockup small{color:#dec3c7;font-size:8px;letter-spacing:.3px}
.public-footer-brand>p{max-width:320px;margin:17px 0 0;color:#e3cfd2;font-size:11px;line-height:1.8}
.public-footer h2{margin:0 0 14px;color:#fff;font-size:12px}
.public-footer-links,.public-footer-contact,.public-footer-project{display:flex;flex-direction:column;align-items:flex-start;gap:9px}
.public-footer-links a,.public-footer-contact a,.public-footer-contact p,.public-footer-project p{display:flex;align-items:flex-start;gap:8px;margin:0;color:#e3cfd2;font-size:10px;line-height:1.65;text-decoration:none}
.public-footer-links a:hover,.public-footer-contact a:hover{color:#fff}
.public-footer-contact svg{flex:none;margin-top:1px;color:#f0a580}
.public-footer-project p{display:grid;gap:2px}
.public-footer-project b{color:#fff;font-size:9px}
.public-footer-bottom{display:flex;width:min(1240px,100%);justify-content:space-between;gap:18px;margin:0 auto;padding:16px 26px 20px;border-top:1px solid #ffffff24;color:#cdb6ba;font-size:9px;line-height:1.6}
.public-brand-copy small,.public-footer-lockup small{font-size:10px}
.public-navigation>a:not(.public-sign-in),.public-sign-in{font-size:13px}
.public-footer-brand>p{font-size:13px}
.public-footer h2{font-size:14px}
.public-footer-links a,.public-footer-contact a,.public-footer-contact p,.public-footer-project p{font-size:12px}
.public-footer-project b{font-size:11px}
.public-footer-bottom{font-size:11px}
@media(max-width:980px){
  .public-navigation{gap:16px}
  .public-footer-main{grid-template-columns:repeat(2,minmax(0,1fr));gap:30px}
}
.public-site.dark-mode{color-scheme:dark;background:#0e141b;color:#e5ebf2}
.public-site.dark-mode .skip-link{background:#1c2732;color:#f3d2d3}
.public-site.dark-mode .public-header{border-bottom-color:#2c3948;background:rgba(21,29,38,.94)}
.public-site.dark-mode .public-brand-copy b{color:#eef2f7}
.public-site.dark-mode .public-brand-copy small{color:#a4b0bf}
.public-site.dark-mode .public-navigation>a:not(.public-sign-in){color:#c1cad5}
.public-site.dark-mode .public-navigation>a:not(.public-sign-in):hover,
.public-site.dark-mode .public-navigation>a.active{color:#f2a8a9}
.public-site.dark-mode .public-navigation>a.active:after{background:#ef6b70}
.public-site.dark-mode .public-theme-toggle,
.public-site.dark-mode .public-menu-toggle{border-color:#354252;background:#1c2732;color:#e5ebf2}
.public-site.dark-mode .public-theme-toggle:hover{border-color:#526377;background:#243240;color:#f7d09c}
.public-site.dark-mode .public-sign-in{border-color:#a53a45;background:#96323e;box-shadow:0 6px 16px rgba(0,0,0,.32)}
.public-site.dark-mode .public-sign-in:hover{background:#ab3c49}
.public-site.dark-mode .public-footer{background:#140e15;border-top:1px solid #2c3948}
.public-site.dark-mode .public-footer-bottom{border-top-color:#ffffff1a;color:#b2a4ab}
@media(max-width:1100px){
  .public-header-inner,.public-footer-main,.public-footer-bottom{padding-right:24px;padding-left:24px}
}
@media(max-width:760px){
  .public-header-inner{padding:0 20px}
  .public-footer-main{padding:36px 20px 30px}
  .public-footer-bottom{padding:15px 20px 18px}
}
@media(max-width:720px){
  .public-header-inner{height:68px;padding:0 20px}
  .public-header-controls{gap:8px}
  .public-brand-mark{width:39px;height:39px}
  .public-brand-copy b{font-size:13px}
  .public-brand-copy small{font-size:9px;letter-spacing:.65px}
  .public-menu-toggle{display:grid}
  .public-sign-in-desktop{display:none}
  .public-sign-in-mobile{display:inline-flex}
  .public-navigation{position:absolute;top:calc(100% + 1px);right:0;left:0;display:none;align-items:stretch;gap:3px;padding:12px 18px 17px;border-bottom:1px solid #eee6e2;background:#fff;box-shadow:0 14px 22px #35182112}
  .public-site.dark-mode .public-navigation{border-bottom-color:#2c3948;background:#151d26;box-shadow:0 14px 26px rgba(0,0,0,.4)}
  .public-navigation.open{display:flex;flex-direction:column}
  .public-navigation>a:not(.public-sign-in){padding:11px 8px}
  .public-navigation>a.active:after{right:auto;bottom:7px;left:8px;width:28px}
  .public-sign-in{margin-top:5px}
  .public-footer-main{gap:24px;padding:36px 20px 30px}
  .public-footer-bottom{flex-direction:column;padding:15px 20px 18px}
}
@media(max-width:520px){
  .public-header-inner{padding:0 16px}
  .public-footer-main{padding:32px 16px 26px}
  .public-footer-bottom{padding:14px 16px 18px}
}
@media(max-width:480px){
  .public-footer-main{grid-template-columns:1fr}
}
@media(prefers-reduced-motion:reduce){
  .public-sign-in,.public-theme-toggle,.public-navigation>a:not(.public-sign-in){transition:none}
}
</style>
