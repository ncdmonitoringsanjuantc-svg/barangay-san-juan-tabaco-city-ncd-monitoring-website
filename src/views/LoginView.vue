<script setup lang="ts">
import { ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Activity, Eye, EyeOff, LockKeyhole, Mail, MapPin } from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'

const router = useRouter()
const route = useRoute()
const auth = useAuthStore()
const email = ref('')
const password = ref('')
const showPassword = ref(false)
const error = ref(authCallbackError(route.query.auth_error))

watch(() => route.query.auth_error, (value) => {
  error.value = authCallbackError(value)
})

function authCallbackError(value: unknown): string {
  if (value === 'otp_expired') {
    return 'This invitation link has expired or was already used. If you already accepted it, use “Forgot password?” to set your password. Otherwise, ask an administrator to send a new invitation.'
  }
  if (value === 'access_denied') {
    return 'This authentication link could not be verified. Request a new invitation or password reset link.'
  }
  return typeof value === 'string' && value
    ? 'This authentication link is invalid or has expired. Request a new link and try again.'
    : ''
}

function getErrorMessage(value: unknown): string {
  if (value instanceof Error) return value.message
  if (typeof value === 'object' && value !== null && 'message' in value) {
    const message = value.message
    if (typeof message === 'string') return message
  }
  return 'Unable to sign in.'
}

async function login() {
  error.value = ''
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.value)) {
    error.value = 'Enter a valid email address.'
    return
  }
  if (password.value.length < 6) {
    error.value = 'Password must be at least 6 characters.'
    return
  }
  try {
    await auth.login(email.value, password.value)
    router.push('/')
  } catch (err) {
    error.value = getErrorMessage(err)
  }
}
</script>

<template>
  <main class="login-page">
    <section class="login-brand">
      <div class="brand-grid"></div>
      <div class="brand-content">
        <div class="brand-lockup">
          <span class="brand-mark"><Activity :size="30" /></span>
          <div><strong>San Juan</strong><small>NCD MONITORING SYSTEM</small></div>
        </div>
        <div class="brand-illustration" aria-hidden="true">
          <div class="map-rings ring-one"></div>
          <div class="map-rings ring-two"></div>
          <MapPin class="hero-pin pin-one" :size="34" />
          <MapPin class="hero-pin pin-two" :size="25" />
          <div class="pulse-card"><Activity :size="20" /><span><b>Healthy community</b><small>Data for action</small></span></div>
        </div>
        <div class="brand-copy">
          <p class="eyebrow">COMMUNITY HEALTH TECHNOLOGY</p>
          <h1>Building a healthier community through data and geographic insight.</h1>
          <p>An integrated platform for informed monitoring of non-communicable diseases in Barangay San Juan.</p>
        </div>
      </div>
    </section>
    <section class="login-panel">
      <form class="login-card" @submit.prevent="login">
        <div class="mobile-brand"><Activity :size="24" /><b>San Juan NCD</b></div>
        <p class="eyebrow">AUTHORIZED ACCESS</p>
        <h2>Welcome back</h2>
        <p class="muted">Sign in to continue to the health monitoring system.</p>
        <label>Email address
          <div class="input-wrap"><Mail :size="18" /><input v-model="email" type="email" placeholder="name@sanjuan.gov.ph" autocomplete="email" /></div>
        </label>
        <label>Password
          <div class="input-wrap"><LockKeyhole :size="18" /><input v-model="password" :type="showPassword ? 'text' : 'password'" placeholder="Enter your password" autocomplete="current-password" /><button type="button" class="icon-button" @click="showPassword = !showPassword"><Eye v-if="!showPassword" :size="18" /><EyeOff v-else :size="18" /></button></div>
        </label>
        <div class="form-row"><label class="check"><input type="checkbox" /> <span>Remember me</span></label><RouterLink to="/forgot-password">Forgot password?</RouterLink></div>
        <p v-if="error" class="error-message">{{ error }}</p>
        <button class="primary-button login-button" :disabled="auth.loading">{{ auth.loading ? 'Signing in...' : 'Sign in to dashboard' }}</button>
        <div v-if="auth.demoMode" class="demo-note"><b>Preview mode</b><span>Supabase is not configured. Any valid email and 6-character password opens the demo.</span></div>
      </form>
    </section>
  </main>
</template>
