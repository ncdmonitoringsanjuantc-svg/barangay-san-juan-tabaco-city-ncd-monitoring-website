<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import {
  Activity, ChevronLeft, ChevronRight, CircleHelp, ClipboardList,
  HeartPulse, Info, LogOut, MapPinned, Menu, Moon, Settings, Sun, UserCog, UserRound, X,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import { useTheme } from '../composables/useTheme'
import { getPersonalAvatarUrl } from '../services/profile'
import { canAccessRolePath, roleNavigation } from '../roleAccess'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const canManageUsers = computed(() => !auth.demoMode && auth.accountStatus === 'active' && canAccessRolePath(auth.profile.role, '/app/users'))
const collapsed = ref(false)
const mobileOpen = ref(false)
const { darkMode, toggleTheme } = useTheme()
const now = ref(new Date())
const profilePictureUrl = ref('')
const profilePictureError = ref('')
let clockTimer = 0
let profilePictureRequest = 0
const dateFormatter = new Intl.DateTimeFormat(undefined, { month: 'short', day: 'numeric', year: 'numeric' })
const timeFormatter = new Intl.DateTimeFormat(undefined, { hour: 'numeric', minute: '2-digit', second: '2-digit' })
const formattedDate = computed(() => dateFormatter.format(now.value))
const formattedTime = computed(() => timeFormatter.format(now.value))
const navItems = [
  { label: 'Dashboard', path: '/app', icon: Activity },
  { label: 'Health Map', path: '/app/health-map', icon: MapPinned },
  { label: 'NCD Records', path: '/app/ncd-records', icon: ClipboardList },
  { label: 'NCD Information', path: '/app/ncd-information', icon: HeartPulse },
  { label: 'About', path: '/app/about', icon: Info },
  { label: 'Contact & Support', path: '/app/contact-support', icon: CircleHelp },
  { label: 'Profile', path: '/app/profile', icon: UserRound },
]
const activityNavItem = { label: 'Activity Log', path: '/app/activity', icon: ClipboardList }
const footerNavItems = computed(() => [
  { label: 'Dashboard', path: '/app' },
  { label: 'Health Map', path: '/app/health-map' },
  { label: 'NCD Records', path: '/app/ncd-records' },
  { label: 'NCD Information', path: '/app/ncd-information' },
  { label: 'About', path: '/app/about' },
  { label: 'Contact & Support', path: '/app/contact-support' },
  { label: 'Profile', path: '/app/profile' },
  { label: 'Activity Log', path: '/app/activity' },
  { label: 'Settings', path: '/app/settings' },
].filter(item => canAccessRolePath(auth.profile.role, item.path)))
const adminNav = [
  { label: 'User Management', path: '/app/users', icon: UserCog },
  activityNavItem,
]
const visibleNav = computed(() => {
  const allowed = roleNavigation[auth.profile.role] ?? []
  return navItems.filter(item => allowed.includes(item.path))
})
const title = computed(() => navItems.find(i => i.path === route.path)?.label || adminNav.find(i => i.path === route.path)?.label || 'Settings')
const avatarInitials = computed(() => auth.profile.full_name.split(/\s+/).filter(Boolean).slice(0, 2).map(part => part[0]).join('').toUpperCase())
const roleLabel = computed(() => auth.profile.role.replace(/_/g, ' '))
function navigate(path: string) { mobileOpen.value = false; router.push(path) }
async function logout() { await auth.logout(); router.push('/login') }

async function loadProfilePicture() {
  const request = ++profilePictureRequest
  const path = auth.profile.avatar_url
  profilePictureUrl.value = ''
  profilePictureError.value = ''
  if (!auth.isAuthenticated || !auth.userId || auth.demoMode || !path) return

  try {
    const url = await getPersonalAvatarUrl(path)
    if (request === profilePictureRequest && path === auth.profile.avatar_url) {
      profilePictureUrl.value = url
    }
  } catch (error) {
    if (request === profilePictureRequest) {
      profilePictureError.value = error instanceof Error
        ? error.message
        : 'The profile picture could not be loaded.'
    }
  }
}

function handleProfilePictureError() {
  profilePictureUrl.value = ''
  profilePictureError.value = 'The saved profile picture could not be displayed.'
}

watch(() => [auth.userId, auth.profile.avatar_url, auth.isAuthenticated], () => { void loadProfilePicture() }, { immediate: true })
onMounted(() => {
  clockTimer = window.setInterval(() => { now.value = new Date() }, 1000)
})
onBeforeUnmount(() => window.clearInterval(clockTimer))
</script>

<template>
  <div class="app-shell" :class="{ collapsed, 'dark-mode': darkMode }">
    <aside class="sidebar" :class="{ 'mobile-open': mobileOpen }">
      <div class="sidebar-head"><button class="brand-mark" @click="navigate('/app')"><Activity :size="26" /></button><div class="brand-name"><strong>San Juan</strong><small>NCD MONITOR</small></div><button class="mobile-close" @click="mobileOpen=false"><X :size="20" /></button></div>
      <nav>
        <button v-for="item in visibleNav" :key="item.path" class="nav-item" :class="{ active: route.path === item.path }" :title="collapsed ? item.label : ''" @click="navigate(item.path)">
          <component :is="item.icon" :size="19" /><span>{{ item.label }}</span>
        </button>
        <button
          v-if="auth.profile.role === 'barangay_nurse' && canAccessRolePath(auth.profile.role, activityNavItem.path)"
          class="nav-item"
          :class="{ active: route.path === activityNavItem.path }"
          :title="collapsed ? activityNavItem.label : ''"
          @click="navigate(activityNavItem.path)"
        >
          <component :is="activityNavItem.icon" :size="19" /><span>{{ activityNavItem.label }}</span>
        </button>
        <template v-if="canManageUsers">
          <p class="nav-label">MANAGEMENT</p>
          <button v-for="item in adminNav" :key="item.path" class="nav-item" :class="{ active: route.path === item.path }" :title="collapsed ? item.label : ''" @click="navigate(item.path)">
            <component :is="item.icon" :size="19" /><span>{{ item.label }}</span>
          </button>
        </template>
      </nav>
      <div class="sidebar-footer">
        <button v-if="canAccessRolePath(auth.profile.role, '/app/settings')" class="nav-item" :class="{ active: route.path === '/app/settings' }" @click="navigate('/app/settings')"><Settings :size="19" /><span>Settings</span></button>
        <button class="nav-item logout" @click="logout"><LogOut :size="19" /><span>Logout</span></button>
      </div>
    </aside>
    <div v-if="mobileOpen" class="drawer-backdrop" @click="mobileOpen=false"></div>
    <main class="main-area">
      <header class="topbar">
        <div class="topbar-left"><button class="menu-button" @click="mobileOpen=true"><Menu :size="21" /></button><button class="collapse-button" @click="collapsed=!collapsed"><ChevronLeft v-if="!collapsed" :size="18" /><ChevronRight v-else :size="18" /></button><div><small>Barangay Health Portal</small><h1>{{ title }}</h1></div></div>
        <div class="topbar-right">
          <time class="live-clock" :datetime="now.toISOString()" aria-label="Current local date and time" aria-live="off">
            <span class="live-clock-date">{{ formattedDate }}</span>
            <span class="live-clock-time">{{ formattedTime }}</span>
          </time>
          <button
            class="theme-toggle"
            type="button"
            :aria-label="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :title="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :aria-pressed="darkMode"
            @click="toggleTheme"
          >
            <Sun v-if="darkMode" :size="19" />
            <Moon v-else :size="19" />
          </button>
          <button
            class="profile-button"
            :title="profilePictureError ? `Profile picture unavailable: ${profilePictureError}` : auth.profile.full_name"
            @click="navigate('/app/profile')"
          >
            <img v-if="profilePictureUrl" class="avatar avatar-picture" :src="profilePictureUrl" alt="" @error="handleProfilePictureError">
            <span v-else class="avatar">{{ avatarInitials }}</span>
            <span class="profile-copy"><b>{{ auth.profile.full_name }}</b><small>{{ roleLabel }}</small></span>
          </button>
        </div>
      </header>
      <div v-if="auth.demoMode" class="demo-banner">Preview mode: connected Supabase operations will replace demonstration data after setup.</div>
      <div v-if="auth.activityLogWarning" class="activity-log-warning" role="status">
        <Info :size="16" /><span>{{ auth.activityLogWarning }}</span>
        <button type="button" aria-label="Dismiss activity logging warning" @click="auth.activityLogWarning = ''"><X :size="15" /></button>
      </div>
      <section class="page-content"><RouterView /></section>
      <footer class="app-footer">
        <div class="app-footer-main">
          <RouterLink class="app-footer-brand" to="/app" aria-label="San Juan NCD MONITOR dashboard">
            <span class="app-footer-mark"><Activity :size="21" /></span>
            <span><b>San Juan</b><small>NCD MONITOR</small></span>
          </RouterLink>
          <p class="app-footer-description">Community health monitoring and mapping for Barangay San Juan, Tabaco City.</p>
          <nav class="app-footer-links" aria-label="Application footer navigation">
            <RouterLink v-for="item in footerNavItems" :key="item.path" :to="item.path">{{ item.label }}</RouterLink>
          </nav>
        </div>
        <div class="app-footer-bottom">
          <span>© {{ new Date().getFullYear() }} San Juan NCD MONITOR</span>
          <span>Barangay San Juan · Tabaco City, Albay</span>
        </div>
      </footer>
    </main>
  </div>
</template>

<style scoped>
.main-area{display:flex;flex-direction:column}
.page-content{flex:1}
.app-footer{width:100%;margin-top:auto;padding:21px 28px 13px;border-top:1px solid var(--border);background:#fff}
.app-footer-main{display:grid;grid-template-columns:minmax(150px,.8fr) minmax(170px,1fr) minmax(300px,2fr);align-items:start;gap:14px 24px}
.app-footer-brand{display:flex;align-items:center;gap:10px;width:max-content;color:#472b33;text-decoration:none}
.app-footer-mark{display:grid;width:38px;height:38px;place-items:center;border-radius:11px;background:#782738;color:#fff}
.app-footer-brand>span:last-child{display:grid;gap:3px}
.app-footer-brand b{font-size:11px}
.app-footer-brand small{color:#69747c;font-size:8px;font-weight:700;letter-spacing:1.1px}
.app-footer-description{margin:0;color:#5c666d;font-size:10px;line-height:1.7}
.app-footer-links{display:flex;flex-wrap:wrap;align-content:center;gap:9px 15px}
.app-footer-links a{color:#6b3b40;font-size:10px;font-weight:700;text-decoration:none}
.app-footer-links a:hover{text-decoration:underline}
.app-footer-bottom{display:flex;justify-content:space-between;gap:12px;margin-top:16px;padding-top:11px;border-top:1px solid #e8dfdc;color:#737b80;font-size:9px}
.app-shell.dark-mode .app-footer{border-color:#35414d;background:#17222c}
.app-shell.dark-mode .app-footer-brand{color:#f0e2e2}
.app-shell.dark-mode .app-footer-brand small,.app-shell.dark-mode .app-footer-description,.app-shell.dark-mode .app-footer-bottom{color:#b4c0c9}
.app-shell.dark-mode .app-footer-links a{color:#f1a4a5}
.live-clock{display:grid;gap:2px;text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}
.live-clock-date{color:var(--gray);font-size:9px;line-height:1.2}
.live-clock-time{color:#364152;font-size:12px;font-weight:700;line-height:1.2}
.app-shell.dark-mode .live-clock-date{color:#aab7c4}
.app-shell.dark-mode .live-clock-time{color:#e5ebf2}
@media(max-width:960px){
  .app-footer-main{grid-template-columns:minmax(140px,.8fr) minmax(150px,1fr)}
  .app-footer-links{grid-column:1/-1}
}
@media(max-width:900px){
  .app-footer{padding:18px 16px 12px}
}
@media(max-width:600px){
  .app-footer-main{grid-template-columns:1fr;gap:10px}
  .app-footer-links{grid-column:auto;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
  .app-footer-bottom{flex-direction:column;gap:6px}
}
.avatar-picture{object-fit:cover;border:1px solid var(--border)}
.activity-log-warning{display:flex;align-items:center;gap:9px;margin:12px 20px 0;padding:10px 12px;border:1px solid #e8cfaa;border-radius:9px;background:#fff8e9;color:#75582c;font-size:11px}
.activity-log-warning span{flex:1}
.activity-log-warning button{display:grid;width:27px;height:27px;place-items:center;border:0;border-radius:6px;background:transparent;color:inherit;cursor:pointer}
.app-shell.dark-mode .activity-log-warning{border-color:#5b4b30;background:#2b2618;color:#e4cfa0}
@media(max-width:600px){
  .topbar-left{min-width:0;gap:8px}
  .topbar-left>div{min-width:0}
  .topbar h1{overflow:hidden;font-size:13px;text-overflow:ellipsis;white-space:nowrap}
  .topbar-right{flex-shrink:0}
  .live-clock-date{font-size:8px}
  .live-clock-time{font-size:10px}
}
</style>
