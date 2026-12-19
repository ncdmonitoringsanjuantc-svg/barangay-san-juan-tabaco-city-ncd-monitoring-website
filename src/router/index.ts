import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '../stores/auth'

const routes = [
  { path: '/login', name: 'login', component: () => import('../views/LoginView.vue') },
  { path: '/forgot-password', component: () => import('../views/ForgotPasswordView.vue') },
  { path: '/reset-password', component: () => import('../views/ResetPasswordView.vue') },
  {
    path: '/',
    component: () => import('../views/AppShell.vue'),
    meta: { requiresAuth: true },
    children: [
      { path: '', name: 'dashboard', component: () => import('../views/DashboardView.vue') },
      { path: 'health-map', name: 'map', component: () => import('../views/HealthMapView.vue') },
      { path: 'households', name: 'households', component: () => import('../views/HouseholdManagementView.vue') },
      { path: 'ncd-records', name: 'records', component: () => import('../views/NCDRecordManagementView.vue') },
      { path: 'analytics', name: 'analytics', component: () => import('../views/AnalyticsView.vue') },
      { path: 'ncd-information', name: 'information', component: () => import('../views/NCDInformationView.vue') },
      { path: 'announcements', name: 'announcements', component: () => import('../views/AnnouncementsView.vue') },
      { path: 'about', name: 'about', component: () => import('../views/AboutView.vue') },
      { path: 'contact', name: 'contact', component: () => import('../views/ContactView.vue') },
      { path: 'users', name: 'users', component: () => import('../views/UserManagementView.vue') },
      { path: 'activity', name: 'activity', component: () => import('../views/ActivityView.vue') },
      { path: 'profile', name: 'profile', component: () => import('../views/ProfileView.vue') },
      { path: 'settings', name: 'settings', component: () => import('../views/SettingsView.vue') },
    ],
  },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
})

router.beforeEach(async (to) => {
  const auth = useAuthStore()
  if (!auth.sessionReady) await auth.restore()
  if (to.meta.requiresAuth && !auth.isAuthenticated) return '/login'
  if (to.path === '/login' && auth.isAuthenticated) return '/'
})

export default router
