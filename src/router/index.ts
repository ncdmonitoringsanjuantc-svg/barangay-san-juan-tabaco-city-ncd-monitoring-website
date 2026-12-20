import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '../stores/auth'
import { canAccessRolePath } from '../roleAccess'

const routes = [
  { path: '/login', name: 'login', component: () => import('../views/LoginView.vue') },
  { path: '/forgot-password', component: () => import('../views/ForgotPasswordView.vue') },
  { path: '/reset-password', component: () => import('../views/ResetPasswordView.vue') },
  {
    path: '/',
    component: () => import('../views/PublicSiteLayout.vue'),
    children: [
      { path: '', name: 'landing', component: () => import('../views/PublicLandingView.vue') },
      { path: 'about', name: 'public-about', component: () => import('../views/AboutView.vue') },
      { path: 'ncd-information', name: 'public-information', component: () => import('../views/NCDInformationView.vue') },
      { path: 'contact-support', name: 'public-contact', component: () => import('../views/ContactView.vue') },
    ],
  },
  { path: '/contact', redirect: '/contact-support' },
  { path: '/contact-public', redirect: '/contact-support' },
  {
    path: '/app',
    component: () => import('../views/AppShell.vue'),
    meta: { requiresAuth: true },
    children: [
      { path: '', name: 'dashboard', component: () => import('../views/DashboardView.vue') },
      { path: 'health-map', name: 'map', component: () => import('../views/HealthMapView.vue') },
      { path: 'households', redirect: '/app/ncd-records' },
      { path: 'ncd-records', name: 'records', component: () => import('../views/NCDRecordManagementView.vue') },
      { path: 'analytics', redirect: '/app' },
      { path: 'ncd-information', name: 'information', component: () => import('../views/NCDInformationView.vue') },
      { path: 'about', name: 'about', component: () => import('../views/AboutView.vue') },
      { path: 'contact-support', name: 'contact', component: () => import('../views/ContactView.vue') },
      { path: 'users', name: 'users', component: () => import('../views/UserManagementView.vue'), meta: { requiresAdmin: true } },
      { path: 'activity', name: 'activity', component: () => import('../views/ActivityView.vue') },
      { path: 'profile', name: 'profile', component: () => import('../views/ProfileView.vue') },
      { path: 'settings', name: 'settings', component: () => import('../views/SettingsView.vue') },
    ],
  },
  { path: '/dashboard', redirect: '/app' },
  { path: '/health-map', redirect: '/app/health-map' },
  { path: '/ncd-records', redirect: '/app/ncd-records' },
  { path: '/analytics', redirect: '/app/analytics' },
  { path: '/households', redirect: '/app/households' },
  { path: '/users', redirect: '/app/users' },
  { path: '/activity', redirect: '/app/activity' },
  { path: '/profile', redirect: '/app/profile' },
  { path: '/settings', redirect: '/app/settings' },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
  scrollBehavior(to, _from, savedPosition) {
    if (savedPosition) return savedPosition
    if (to.hash) {
      return {
        el: to.hash,
        behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth',
      }
    }
    return { top: 0 }
  },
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
  const requiresAuth = to.matched.some(record => record.meta.requiresAuth)
  const requiresAdmin = to.matched.some(record => record.meta.requiresAdmin)
  if ((requiresAuth || to.path === '/login') && !auth.sessionReady && !hasAuthErrorNotice) await auth.restore()
  if (requiresAuth && !auth.isAuthenticated) {
    return { path: '/login', query: { redirect: to.fullPath }, replace: true }
  }
  if (requiresAuth && auth.accountStatus !== 'active') {
    if (auth.isAuthenticated) await auth.logout()
    return { path: '/login', query: { redirect: to.fullPath }, replace: true }
  }
  if (requiresAdmin && (auth.demoMode || auth.accountStatus !== 'active' || auth.profile.role !== 'administrator')) return '/app'
  if (requiresAuth && !canAccessRolePath(auth.profile.role, to.path)) return '/app'
  if (to.path === '/login' && auth.isAuthenticated && auth.accountStatus === 'active') return '/app'
})

export default router
