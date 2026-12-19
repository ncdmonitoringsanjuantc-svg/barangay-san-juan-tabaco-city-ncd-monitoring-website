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
      { path: 'users', name: 'users', component: () => import('../views/UserManagementView.vue'), meta: { requiresAdmin: true } },
      { path: 'activity', name: 'activity', component: () => import('../views/ActivityView.vue'), meta: { requiresAdmin: true } },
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
  const hashParams = new URLSearchParams(to.hash.replace(/^#/, ''))
  const callbackError = hashParams.get('error_code')
    ?? hashParams.get('error')
    ?? (typeof to.query.error_code === 'string' ? to.query.error_code : null)
    ?? (typeof to.query.error === 'string' ? to.query.error : null)
  if (callbackError && (to.path !== '/login' || to.hash || to.query.auth_error !== callbackError)) {
    return { path: '/login', query: { auth_error: callbackError }, replace: true }
  }

  const authFlow = typeof to.query.type === 'string' ? to.query.type : hashParams.get('type')
  if (to.path !== '/reset-password' && ['invite', 'recovery', 'signup'].includes(authFlow ?? '')) {
    return { path: '/reset-password', query: to.query, hash: to.hash, replace: true }
  }

  const auth = useAuthStore()
  const hasAuthErrorNotice = typeof to.query.auth_error === 'string'
  if (!auth.sessionReady && !hasAuthErrorNotice) await auth.restore()
  if (to.meta.requiresAuth && !auth.isAuthenticated) return '/login'
  if (to.meta.requiresAuth && auth.accountStatus !== 'active') {
    if (auth.isAuthenticated) await auth.logout()
    return '/login'
  }
  if (to.meta.requiresAdmin && (auth.demoMode || auth.accountStatus !== 'active' || auth.profile.role !== 'administrator')) return '/'
  if (to.path === '/login' && auth.isAuthenticated && auth.accountStatus === 'active') return '/'
})

export default router
