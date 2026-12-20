<script setup lang="ts">
import { ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import {
  Activity, ArrowLeft, ArrowRight, Eye, EyeOff, HeartPulse, House,
  LockKeyhole, Mail, MapPin, MapPinned, Moon, ShieldCheck, Sun, Users,
} from 'lucide-vue-next'
import { canAccessRolePath } from '../roleAccess'
import { useAuthStore } from '../stores/auth'
import { useTheme } from '../composables/useTheme'

const router = useRouter()
const route = useRoute()
const auth = useAuthStore()
const { darkMode, toggleTheme } = useTheme()
const email = ref('')
const password = ref('')
const showPassword = ref(false)
const error = ref(authCallbackError(route.query.auth_error))

watch(() => route.query.auth_error, value => {
  error.value = authCallbackError(value)
})

function authCallbackError(value: unknown): string {
  if (value === 'otp_expired') {
    return 'This invitation link has expired or was already used. Ask an Administrator to send a new invitation.'
  }
  if (value === 'access_denied') {
    return 'This authentication link could not be verified. Ask an Administrator for a new invitation.'
  }
  return typeof value === 'string' && value
    ? 'This authentication link is invalid or has expired. Ask an Administrator for help.'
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

function destinationAfterLogin() {
  if (typeof route.query.redirect !== 'string') return '/app'
  const destination = router.resolve(route.query.redirect)
  const path = destination.path
  if ((path === '/app' || path.startsWith('/app/')) && canAccessRolePath(auth.profile.role, path)) {
    return destination.fullPath
  }
  return '/app'
}

async function login() {
  error.value = ''
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.value.trim())) {
    error.value = 'Enter a valid email address.'
    return
  }
  if (password.value.length < 6) {
    error.value = 'Password must be at least 6 characters.'
    return
  }
  try {
    await auth.login(email.value.trim(), password.value)
    await router.replace(destinationAfterLogin())
  } catch (loginError) {
    error.value = getErrorMessage(loginError)
  }
}
</script>

<template>
  <main class="signin-page">
    <div class="signin-mobile-actions">
      <button
        class="signin-theme-toggle"
        type="button"
        :aria-label="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
        :title="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
        :aria-pressed="darkMode"
        @click="toggleTheme"
      >
        <Sun v-if="darkMode" :size="16" />
        <Moon v-else :size="16" />
      </button>
      <RouterLink to="/" class="signin-home-link"><ArrowLeft :size="15" />Back to Home</RouterLink>
    </div>
    <section class="signin-brand" aria-label="Barangay San Juan system introduction">
      <div class="signin-brand-grid" aria-hidden="true"></div>
      <div class="signin-brand-orbit orbit-one" aria-hidden="true"></div>
      <div class="signin-brand-orbit orbit-two" aria-hidden="true"></div>
      <div class="signin-brand-content">
        <RouterLink class="signin-brand-lockup" to="/" aria-label="Back to Barangay San Juan home">
          <span class="signin-logo"><Activity :size="25" /></span>
          <span><b>Barangay San Juan</b><small>NCD MONITORING &amp; HEALTH MAPPING</small></span>
        </RouterLink>
        <div class="signin-welcome">
          <p class="signin-kicker"><span></span>COMMUNITY HEALTH TECHNOLOGY</p>
          <h1>Better insight.<br><em>Healthier communities.</em></h1>
          <p>Sign in to access the Barangay San Juan health monitoring system and support informed community care.</p>
          <div class="signin-brand-facts">
            <span><ShieldCheck :size="16" />Protected health information</span>
            <span><MapPinned :size="16" />Geographic health context</span>
          </div>
        </div>
        <div class="signin-map-art" aria-hidden="true">
          <div class="signin-map-grid"></div>
          <div class="signin-map-shape shape-main"></div>
          <div class="signin-map-shape shape-secondary"></div>
          <span class="signin-map-road road-a"></span><span class="signin-map-road road-b"></span><span class="signin-map-road road-c"></span>
          <span class="signin-map-pin pin-a"><MapPin :size="17" fill="currentColor" /></span>
          <span class="signin-map-pin pin-b"><MapPin :size="17" fill="currentColor" /></span>
          <span class="signin-map-pin pin-c"><MapPin :size="17" fill="currentColor" /></span>
          <div class="signin-map-chip"><HeartPulse :size="17" /><span><b>San Juan</b><small>Community health</small></span></div>
          <div class="signin-map-home"><House :size="18" /></div>
          <div class="signin-map-team"><Users :size="18" /></div>
        </div>
        <p class="signin-brand-location"><MapPin :size="15" />Barangay San Juan · Tabaco City · Albay</p>
      </div>
    </section>

    <section class="signin-panel">
      <div class="signin-panel-top">
        <span>AUTHORIZED PERSONNEL</span>
        <div class="signin-panel-actions">
          <button
            class="signin-theme-toggle"
            type="button"
            :aria-label="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :title="darkMode ? 'Switch to light mode' : 'Switch to dark mode'"
            :aria-pressed="darkMode"
            @click="toggleTheme"
          >
            <Sun v-if="darkMode" :size="16" />
            <Moon v-else :size="16" />
          </button>
          <RouterLink to="/" class="signin-home-link"><ArrowLeft :size="15" />Back to Home</RouterLink>
        </div>
      </div>
      <div class="signin-card-wrap">
        <form class="signin-card" @submit.prevent="login" :aria-busy="auth.loading">
          <div class="signin-card-mark"><LockKeyhole :size="20" /></div>
          <p class="signin-kicker"><span></span>SECURE SYSTEM ACCESS</p>
          <h2>Welcome Back</h2>
          <p class="signin-card-subtitle">Sign in to access the Barangay Health Monitoring System.</p>
          <p v-if="auth.activityLogWarning" class="signin-audit-warning" role="status"><ShieldCheck :size="15" />{{ auth.activityLogWarning }}</p>

          <label class="signin-field">
            <span>Email address</span>
            <span class="signin-input-wrap">
              <Mail :size="17" />
              <input v-model.trim="email" type="email" name="email" placeholder="Enter your email address" autocomplete="username" required>
            </span>
          </label>

          <label class="signin-field">
            <span>Password</span>
            <span class="signin-input-wrap">
              <LockKeyhole :size="17" />
              <input v-model="password" :type="showPassword ? 'text' : 'password'" name="password" placeholder="Enter your password" autocomplete="current-password" minlength="6" required>
              <button class="signin-show-password" type="button" :aria-label="showPassword ? 'Hide password' : 'Show password'" :aria-pressed="showPassword" @click="showPassword = !showPassword"><EyeOff v-if="showPassword" :size="17" /><Eye v-else :size="17" /></button>
            </span>
          </label>

          <div class="signin-form-links">
            <span><ShieldCheck :size="14" />Authorized accounts only</span>
          </div>

          <p v-if="error" class="signin-error" role="alert">{{ error }}</p>
          <button class="signin-submit" type="submit" :disabled="auth.loading">
            <HeartPulse v-if="auth.loading" class="signin-heartbeat" :size="17" aria-hidden="true" />
            <span>{{ auth.loading ? 'Signing in…' : 'Sign In' }}</span>
            <ArrowRight v-if="!auth.loading" :size="17" />
          </button>

          <p class="signin-privacy"><ShieldCheck :size="15" />Your credentials are handled securely by Supabase Authentication.</p>
          <p v-if="auth.demoMode" class="signin-demo-note"><b>Preview mode</b><span>Supabase is not configured. A valid email and 6-character password opens the demo.</span></p>
        </form>
      </div>
      <div class="signin-panel-footer">Barangay San Juan NCD Monitoring and Health Mapping System <span>·</span> © 2026</div>
    </section>
  </main>
</template>

<style scoped>
.signin-page{display:grid;min-height:100vh;grid-template-columns:minmax(0,1.05fr) minmax(420px,.95fr);background:#fbf9f7;color:#332b2e;font-family:Poppins,sans-serif}
.signin-page *{box-sizing:border-box}
.signin-mobile-actions{display:none}
.signin-brand{position:relative;display:flex;min-height:100vh;overflow:hidden;background:linear-gradient(145deg,#4c1c2a 0%,#712838 52%,#963d3e 100%);color:#fff}
.signin-brand-grid{position:absolute;inset:0;opacity:.08;background-image:linear-gradient(#fff 1px,transparent 1px),linear-gradient(90deg,#fff 1px,transparent 1px);background-size:48px 48px;mask-image:linear-gradient(135deg,#000,transparent 74%)}
.signin-brand-orbit{position:absolute;width:480px;height:480px;border:1px solid #fff1;border-radius:50%}
.orbit-one{right:-85px;bottom:-165px}
.orbit-two{right:-29px;bottom:-109px;width:365px;height:365px}
.signin-brand-content{position:relative;z-index:1;display:flex;width:min(760px,100%);flex-direction:column;justify-content:space-between;margin:0 auto;padding:34px clamp(28px,6vw,82px) 25px}
.signin-brand-lockup{display:inline-flex;align-items:center;gap:12px;color:#fff;text-decoration:none}
.signin-logo{display:grid;width:44px;height:44px;place-items:center;border:1px solid #fff5;border-radius:13px;background:#ffffff16;color:#ffdfc6}
.signin-brand-lockup>span:last-child{display:grid;gap:4px}
.signin-brand-lockup b{font-size:14px}
.signin-brand-lockup small{color:#e8cdd0;font-size:8px;font-weight:700;letter-spacing:1px}
.signin-welcome{position:relative;z-index:2;max-width:560px;margin-top:55px}
.signin-kicker{display:flex;align-items:center;gap:8px;margin:0 0 12px;color:#9a6d6a;font-size:8px;font-weight:800;letter-spacing:1.45px}
.signin-kicker>span{width:7px;height:7px;border-radius:50%;background:#c87655;box-shadow:0 0 0 4px #c8765520}
.signin-welcome .signin-kicker{color:#f2cdbd}
.signin-welcome h1{margin:0;color:#fff;font-size:clamp(35px,4.2vw,55px);font-weight:700;letter-spacing:-1.6px;line-height:1.13}
.signin-welcome h1 em{color:#f6cbb3;font-style:normal}
.signin-welcome>p:not(.signin-kicker){max-width:470px;margin:16px 0 0;color:#e8d4d5;font-size:12px;line-height:1.8}
.signin-brand-facts{display:grid;gap:9px;margin-top:23px}
.signin-brand-facts span{display:inline-flex;align-items:center;gap:8px;color:#f3e5e3;font-size:9px}
.signin-brand-facts svg{color:#f2b68e}
.signin-map-art{position:absolute;right:4%;bottom:80px;width:min(440px,65%);height:250px;overflow:hidden;border:1px solid #ffffff20;border-radius:22px;background:linear-gradient(145deg,#ffffff12,#35121e44);box-shadow:0 22px 55px #240e1a33;transform:rotate(-4deg)}
.signin-map-grid{position:absolute;inset:0;opacity:.19;background-image:linear-gradient(#fff5 1px,transparent 1px),linear-gradient(90deg,#fff5 1px,transparent 1px);background-size:28px 28px}
.signin-map-shape{position:absolute;border:1px solid #ffd4be88;background:#e6ad8230;clip-path:polygon(15% 0,85% 4%,100% 34%,80% 60%,92% 91%,40% 100%,0 76%,8% 30%)}
.shape-main{top:25px;left:64px;width:240px;height:183px}
.shape-secondary{top:70px;right:18px;width:115px;height:100px;border-color:#ffc8a177;background:#e6ad8217;transform:rotate(21deg)}
.signin-map-road{position:absolute;z-index:1;display:block;height:2px;background:#f7d8c6a6;transform-origin:left center}
.road-a{top:42px;left:10px;width:400px;transform:rotate(24deg)}
.road-b{top:192px;left:28px;width:390px;transform:rotate(-29deg)}
.road-c{top:0;left:205px;width:225px;transform:rotate(88deg)}
.signin-map-pin{position:absolute;z-index:2;display:grid;width:31px;height:31px;place-items:center;border:1px solid #fff7;border-radius:50% 50% 50% 5px;background:#fff;color:#8e3441;box-shadow:0 5px 16px #2c101a45;transform:rotate(-45deg)}
.signin-map-pin svg{transform:rotate(45deg)}
.pin-a{top:69px;left:141px}
.pin-b{top:135px;left:248px}
.pin-c{top:58px;right:54px}
.signin-map-chip,.signin-map-home,.signin-map-team{position:absolute;z-index:3;display:flex;align-items:center;gap:8px;border:1px solid #ffffff55;border-radius:10px;background:#51212edc;color:#ffe2cc;box-shadow:0 8px 18px #30101c35}
.signin-map-chip{top:15px;left:16px;padding:8px 10px}
.signin-map-chip>span{display:grid;gap:2px}
.signin-map-chip b{font-size:8px}
.signin-map-chip small{color:#e6c5c6;font-size:6px}
.signin-map-home,.signin-map-team{display:grid;width:32px;height:32px;place-items:center;background:#fff;color:#833241}
.signin-map-home{right:25px;bottom:25px}
.signin-map-team{bottom:42px;left:26px}
.signin-brand-location{position:relative;z-index:2;display:flex;align-items:center;gap:7px;margin:0;color:#e1c5c9;font-size:8px}
.signin-brand-location svg{color:#f2b68e}
.signin-panel{position:relative;display:flex;min-height:100vh;flex-direction:column;padding:26px clamp(24px,5vw,68px) 19px}
.signin-panel-top{display:flex;align-items:center;justify-content:space-between;gap:12px;color:#947c7a;font-size:8px;font-weight:800;letter-spacing:1px}
.signin-panel-actions{display:flex;align-items:center;gap:10px}
.signin-theme-toggle{display:grid;width:36px;height:36px;flex:none;place-items:center;border:1px solid #e5dcda;border-radius:9px;background:#fff;color:#66585a;transition:background .15s,border-color .15s,color .15s}
.signin-theme-toggle:hover{border-color:#d4b4b0;background:#fff8f6;color:#762c3b}
.signin-home-link{display:inline-flex;align-items:center;gap:6px;color:#813140;font-size:9px;font-weight:700;letter-spacing:0;text-decoration:none}
.signin-home-link:hover{color:#ae4846}
.signin-card-wrap{display:grid;flex:1;place-items:center;padding:35px 0}
.signin-card{width:min(410px,100%);padding:36px;border:1px solid #eee4df;border-radius:18px;background:#fff;box-shadow:0 20px 60px #48252b12}
.signin-card-mark{display:grid;width:43px;height:43px;margin-bottom:20px;place-items:center;border-radius:12px;background:#f5e9e7;color:#813240}
.signin-card h2{margin:0;color:#48232c;font-size:30px;letter-spacing:-.7px}
.signin-card-subtitle{margin:8px 0 24px;color:#737b7f;font-size:11px;line-height:1.7}
.signin-field{display:grid;gap:7px;margin-top:15px;color:#514649;font-size:9px;font-weight:700}
.signin-input-wrap{display:flex;min-height:48px;align-items:center;gap:10px;padding:0 12px;border:1px solid #e5dcda;border-radius:9px;background:#fff;color:#987b78;transition:border-color .15s,box-shadow .15s}
.signin-input-wrap:focus-within{border-color:#9e4c54;box-shadow:0 0 0 3px rgba(167,92,97,.22)}
.signin-input-wrap>svg{flex:none}
.signin-input-wrap input{width:100%;min-width:0;height:46px;border:0;outline:0;background:transparent;color:#372e31;font:inherit;font-size:11px}
.signin-input-wrap input:focus,.signin-input-wrap input:focus-visible{outline:none;box-shadow:none}
.signin-input-wrap input::placeholder{color:#a7a1a1}
.signin-show-password{display:grid;width:30px;height:30px;flex:none;place-items:center;border:0;border-radius:6px;background:transparent;color:#8c7779}
.signin-show-password:hover{background:#f8f2f0;color:#762d3d}
.signin-form-links{display:flex;align-items:center;justify-content:space-between;gap:10px;margin:14px 0 20px}
.signin-form-links>span{display:flex;align-items:center;gap:5px;color:#777e80;font-size:8px}
.signin-form-links>span svg{color:#7b956f}
.signin-form-links a{color:#843241;font-size:9px;font-weight:700;text-decoration:none}
.signin-error{margin:0 0 12px;padding:10px 11px;border:1px solid #f0d7d4;border-radius:8px;background:#fff5f3;color:#9c3440;font-size:9px;line-height:1.6}
.signin-submit{display:flex;width:100%;min-height:47px;align-items:center;justify-content:center;gap:9px;border:0;border-radius:9px;background:linear-gradient(100deg,#702737,#963744);color:#fff;font-size:11px;font-weight:700;box-shadow:0 8px 18px #742a3925;transition:transform .15s,box-shadow .15s}
.signin-submit:hover:not(:disabled){transform:translateY(-1px);box-shadow:0 11px 22px #742a3933}
.signin-submit:disabled{opacity:.68;cursor:wait}
.signin-heartbeat{flex:none;animation:signin-heartbeat .9s ease-in-out infinite;transform-origin:center}
.signin-privacy{display:flex;align-items:flex-start;gap:7px;margin:17px 0 0;color:#808688;font-size:8px;line-height:1.6}
.signin-privacy svg{flex:none;color:#718a6c}
.signin-demo-note{display:grid;gap:3px;margin:13px 0 0;padding:10px;border:1px solid #eddfbc;border-radius:8px;background:#fff9e9;color:#75633f;font-size:8px;line-height:1.55}
.signin-demo-note b{color:#8e6e2f}
.signin-audit-warning{display:flex;align-items:flex-start;gap:7px;margin:0 0 14px;padding:9px 10px;border:1px solid #e8cfaa;border-radius:8px;background:#fff8e9;color:#75582c;font-size:9px;line-height:1.55}
.signin-audit-warning svg{flex:none}
.signin-panel-footer{color:#a29695;font-size:8px;text-align:center}
.signin-panel-footer span{padding:0 4px;color:#c0aaa6}
.signin-page a:focus-visible,.signin-page button:focus-visible{outline:3px solid #aa5a5a55;outline-offset:3px}
:global(html.dark-mode .signin-page){background:#0e141b;color:#e5ebf2}
:global(html.dark-mode .signin-mobile-actions){border-color:#34414f;background:#0e141b}
:global(html.dark-mode .signin-brand){background:linear-gradient(145deg,#25111b 0%,#461925 52%,#63282a 100%)}
:global(html.dark-mode .signin-panel-top){color:#b0a3a8}
:global(html.dark-mode .signin-theme-toggle){border-color:#354252;background:#1c2732;color:#e5ebf2}
:global(html.dark-mode .signin-theme-toggle:hover){border-color:#526377;background:#243240;color:#f7d09c}
:global(html.dark-mode .signin-home-link){color:#f2a8a9}
:global(html.dark-mode .signin-home-link:hover){color:#ffc4c5}
:global(html.dark-mode .signin-card){border-color:#34414f;background:#1a2530;box-shadow:0 20px 60px rgba(0,0,0,.35)}
:global(html.dark-mode .signin-card-mark){background:#352229;color:#f2a8a9}
:global(html.dark-mode .signin-kicker){color:#f0a1a1}
:global(html.dark-mode .signin-card h2){color:#eef2f7}
:global(html.dark-mode .signin-card-subtitle){color:#b8c4cf}
:global(html.dark-mode .signin-field){color:#dce4ec}
:global(html.dark-mode .signin-input-wrap){border-color:#3f4f60;background:#131c25;color:#a8b5c2}
:global(html.dark-mode .signin-input-wrap:focus-within){border-color:#e07b80;box-shadow:0 0 0 3px rgba(224,123,128,.24)}
:global(html.dark-mode .signin-input-wrap input){color:#eef2f7}
:global(html.dark-mode .signin-input-wrap input::placeholder){color:#8393a3}
:global(html.dark-mode .signin-show-password){color:#b8c4cf}
:global(html.dark-mode .signin-show-password:hover){background:#23303d;color:#f2a8a9}
:global(html.dark-mode .signin-form-links>span),
:global(html.dark-mode .signin-privacy){color:#b0bcc8}
:global(html.dark-mode .signin-form-links>span svg),
:global(html.dark-mode .signin-privacy svg){color:#8cc89c}
:global(html.dark-mode .signin-error){border-color:#6e3239;background:#351c22;color:#ffb4b9}
:global(html.dark-mode .signin-submit){background:linear-gradient(100deg,#8f2c3c,#b23d4c);box-shadow:0 8px 18px rgba(0,0,0,.35)}
:global(html.dark-mode .signin-demo-note){border-color:#61502e;background:#2b2618;color:#e4cfa0}
:global(html.dark-mode .signin-demo-note b){color:#ffd982}
:global(html.dark-mode .signin-audit-warning){border-color:#61502e;background:#2b2618;color:#e4cfa0}
:global(html.dark-mode .signin-panel-footer){color:#9ca8b4}
:global(html.dark-mode .signin-panel-footer span){color:#6f7d8b}
@keyframes signin-heartbeat{0%,55%,100%{opacity:.82;transform:scale(1)}15%{opacity:1;transform:scale(1.18)}30%{transform:scale(1)}42%{opacity:1;transform:scale(1.12)}}
@media(max-width:900px){
  .signin-page{grid-template-columns:minmax(0,1fr) minmax(390px,.9fr)}
  .signin-brand-content{padding-right:34px;padding-left:34px}
  .signin-map-art{right:6%;width:79%;height:220px}
  .signin-card{padding:30px}
}
@media(max-width:700px){
  .signin-page{grid-template-columns:1fr}
  .signin-mobile-actions{display:flex;min-height:52px;align-items:center;justify-content:flex-end;gap:12px;padding:8px 22px;border-bottom:1px solid #eee4df;background:#fbf9f7}
  .signin-panel-top{display:none}
  .signin-brand{min-height:300px}
  .signin-brand-content{min-height:300px;padding:20px 22px 19px}
  .signin-logo{width:38px;height:38px}
  .signin-brand-lockup b{font-size:12px}
  .signin-brand-lockup small{font-size:7px}
  .signin-welcome{max-width:440px;margin:30px 0 18px}
  .signin-welcome h1{font-size:clamp(27px,7vw,37px)}
  .signin-welcome>p:not(.signin-kicker){max-width:420px;margin-top:8px;font-size:10px}
  .signin-welcome .signin-kicker{margin-bottom:7px;font-size:7px}
  .signin-brand-facts{grid-template-columns:1fr 1fr;gap:7px;margin-top:12px}
  .signin-brand-facts span{font-size:7px}
  .signin-map-art{right:-48px;bottom:-38px;width:250px;height:150px;opacity:.2;transform:rotate(-5deg)}
  .signin-brand-location{font-size:7px}
  .signin-panel{min-height:calc(100vh - 352px);padding:18px 22px 15px}
  .signin-card-wrap{padding:25px 0}
  .signin-card{max-width:440px;padding:26px}
  .signin-card h2{font-size:27px}
}
@media(max-width:420px){
  .signin-brand{min-height:275px}
  .signin-brand-content{min-height:275px;padding-right:17px;padding-left:17px}
  .signin-welcome{margin-top:24px}
  .signin-welcome h1{font-size:29px}
  .signin-brand-facts{grid-template-columns:1fr}
  .signin-mobile-actions{padding-right:16px;padding-left:16px}
  .signin-panel{min-height:calc(100vh - 327px);padding-right:16px;padding-left:16px}
  .signin-card{padding:22px 19px}
}
@media(prefers-reduced-motion:reduce){
  .signin-heartbeat{animation:none}
  .signin-input-wrap,.signin-submit{transition:none}
}
</style>
