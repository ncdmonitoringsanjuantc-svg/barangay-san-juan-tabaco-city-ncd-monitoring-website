<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import {
  Activity, BarChart3, Bell, ChevronLeft, ChevronRight, CircleHelp, ClipboardList,
  Contact, HeartPulse, House, Info, LogOut, MapPinned, Menu, Settings, UserCog, Users, X,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const canManageUsers = computed(() => !auth.demoMode && auth.accountStatus === 'active' && auth.profile.role === 'administrator')
const collapsed = ref(false)
const mobileOpen = ref(false)
const nav = [
  { label: 'Dashboard', path: '/', icon: Activity },
  { label: 'Health Map', path: '/health-map', icon: MapPinned },
  { label: 'Analytics', path: '/analytics', icon: BarChart3 },
  { label: 'Households', path: '/households', icon: House },
  { label: 'NCD Records', path: '/ncd-records', icon: ClipboardList },
  { label: 'NCD Information', path: '/ncd-information', icon: HeartPulse },
  { label: 'Announcements', path: '/announcements', icon: Bell },
  { label: 'About the System', path: '/about', icon: Info },
  { label: 'Contact & Support', path: '/contact', icon: CircleHelp },
]
const adminNav = [
  { label: 'User Management', path: '/users', icon: UserCog },
  { label: 'Activity History', path: '/activity', icon: Users },
]
const title = computed(() => nav.find(i => i.path === route.path)?.label || adminNav.find(i => i.path === route.path)?.label || 'Profile')
function navigate(path: string) { mobileOpen.value = false; router.push(path) }
async function logout() { await auth.logout(); router.push('/login') }
</script>

<template>
  <div class="app-shell" :class="{ collapsed }">
    <aside class="sidebar" :class="{ 'mobile-open': mobileOpen }">
      <div class="sidebar-head"><button class="brand-mark" @click="navigate('/')"><Activity :size="26" /></button><div class="brand-name"><strong>San Juan</strong><small>NCD MONITOR</small></div><button class="mobile-close" @click="mobileOpen=false"><X :size="20" /></button></div>
      <nav>
        <button v-for="item in nav" :key="item.path" class="nav-item" :class="{ active: route.path === item.path }" :title="collapsed ? item.label : ''" @click="navigate(item.path)">
          <component :is="item.icon" :size="19" /><span>{{ item.label }}</span>
        </button>
        <template v-if="canManageUsers">
          <p class="nav-label">MANAGEMENT</p>
          <button v-for="item in adminNav" :key="item.path" class="nav-item" :class="{ active: route.path === item.path }" :title="collapsed ? item.label : ''" @click="navigate(item.path)">
            <component :is="item.icon" :size="19" /><span>{{ item.label }}</span>
          </button>
        </template>
      </nav>
      <div class="sidebar-footer">
        <button class="nav-item" @click="navigate('/settings')"><Settings :size="19" /><span>Settings</span></button>
        <button class="nav-item logout" @click="logout"><LogOut :size="19" /><span>Logout</span></button>
      </div>
    </aside>
    <div v-if="mobileOpen" class="drawer-backdrop" @click="mobileOpen=false"></div>
    <main class="main-area">
      <header class="topbar">
        <div class="topbar-left"><button class="menu-button" @click="mobileOpen=true"><Menu :size="21" /></button><button class="collapse-button" @click="collapsed=!collapsed"><ChevronLeft v-if="!collapsed" :size="18" /><ChevronRight v-else :size="18" /></button><div><small>Barangay Health Portal</small><h1>{{ title }}</h1></div></div>
        <div class="topbar-right"><button class="notification-button"><Bell :size="19" /><span></span></button><button class="profile-button" @click="navigate('/profile')"><span class="avatar">HA</span><span class="profile-copy"><b>{{ auth.profile.full_name }}</b><small>{{ auth.profile.role }}</small></span></button></div>
      </header>
      <div v-if="auth.demoMode" class="demo-banner">Preview mode: connected Supabase operations will replace demonstration data after setup.</div>
      <section class="page-content"><RouterView /></section>
    </main>
  </div>
</template>
