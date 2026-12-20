<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import {
  Bell, BellRing, HeartPulse, Info, Mail, Moon, RefreshCw, Save,
  Settings, ShieldCheck, Sun,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import { getPersonalSettings, savePersonalSettings } from '../services/profile'

const auth = useAuthStore()
const settings = reactive({ email_notifications: true, health_alerts: true, theme: 'light' as 'light' | 'dark' })
const loading = ref(true)
const loaded = ref(false)
const saving = ref(false)
const error = ref('')
const notice = ref('')

async function loadSettings() {
  loading.value = true
  loaded.value = false
  error.value = ''
  try {
    Object.assign(settings, await getPersonalSettings(auth.userId))
    loaded.value = true
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load your settings.'
  } finally {
    loading.value = false
  }
}

async function saveSettings() {
  error.value = ''
  notice.value = ''
  saving.value = true
  try {
    await savePersonalSettings(auth.userId, { ...settings })
    notice.value = 'Your notification preferences were saved.'
  } catch (saveError) {
    error.value = saveError instanceof Error ? saveError.message : 'Could not save your settings.'
  } finally {
    saving.value = false
  }
}

onMounted(loadSettings)
</script>

<template>
  <div class="settings-page">
    <header class="settings-page-heading">
      <span class="settings-heading-icon"><Settings :size="21" /></span>
      <div>
        <p class="settings-eyebrow">PERSONAL PREFERENCES</p>
        <h2>Settings</h2>
        <p>Choose how you receive account and health updates.</p>
      </div>
      <span class="settings-private-label"><ShieldCheck :size="15" />Personal settings</span>
    </header>

    <p v-if="notice" class="settings-feedback success" role="status"><BellRing :size="16" />{{ notice }}</p>
    <p v-if="error && loaded" class="settings-feedback error" role="alert"><Info :size="16" />{{ error }}</p>

    <div class="settings-layout">
      <section class="settings-panel preferences-panel">
        <header class="settings-panel-heading">
          <span class="settings-panel-icon"><Bell :size="18" /></span>
          <div><h3>Notification preferences</h3><p>Manage your personal notification preferences.</p></div>
        </header>

        <div v-if="loading" class="settings-loading" role="status">
          <span class="settings-spinner"></span>
          <span><b>Loading preferences</b><small>Your saved settings are being retrieved.</small></span>
        </div>

        <div v-else-if="!loaded" class="settings-load-error">
          <span class="settings-load-error-icon"><Info :size="19" /></span>
          <strong>Preferences could not be loaded</strong>
          <p>{{ error || 'Your saved preferences are unavailable.' }}</p>
          <button type="button" class="settings-retry" :disabled="loading" @click="loadSettings"><RefreshCw :size="14" />Try again</button>
        </div>

        <form v-else class="settings-form" @submit.prevent="saveSettings">
          <label class="settings-preference-row">
            <span class="settings-preference-icon email"><Mail :size="18" /></span>
            <span class="settings-preference-copy">
              <b>Email notifications</b>
              <small>Preference saved for when email notification delivery is configured.</small>
            </span>
            <span class="settings-switch">
              <input v-model="settings.email_notifications" type="checkbox" aria-label="Enable email notifications" :disabled="auth.demoMode">
              <span class="settings-switch-track"></span>
            </span>
          </label>

          <label class="settings-preference-row">
            <span class="settings-preference-icon health"><HeartPulse :size="18" /></span>
            <span class="settings-preference-copy">
              <b>Health record alerts</b>
              <small>Show in-app notifications when your NCD submission is reviewed.</small>
            </span>
            <span class="settings-switch">
              <input v-model="settings.health_alerts" type="checkbox" aria-label="Enable health record alerts" :disabled="auth.demoMode">
              <span class="settings-switch-track"></span>
            </span>
          </label>

          <footer class="settings-form-footer">
            <span><ShieldCheck :size="14" />Preferences apply to your account only.</span>
            <button class="primary-button" type="submit" :disabled="saving || auth.demoMode">
              <Save :size="16" />{{ saving ? 'Saving…' : 'Save preferences' }}
            </button>
          </footer>
        </form>
      </section>

      <aside class="settings-aside">
        <section class="settings-panel appearance-panel">
          <header class="settings-panel-heading">
            <span class="settings-panel-icon appearance"><component :is="settings.theme === 'dark' ? Moon : Sun" :size="18" /></span>
            <div><h3>Appearance</h3><p>Your saved display preference.</p></div>
          </header>
          <div v-if="loaded" class="settings-theme-summary">
            <span class="settings-theme-preview"><component :is="settings.theme === 'dark' ? Moon : Sun" :size="18" /></span>
            <span><small>SAVED THEME PREFERENCE</small><b>{{ settings.theme === 'dark' ? 'Dark appearance' : 'Light appearance' }}</b></span>
          </div>
          <p class="settings-appearance-note">{{ loaded ? 'Use the theme control in the application header to switch the active display.' : loading ? 'Loading your saved appearance preference.' : 'Your saved appearance preference is unavailable.' }}</p>
        </section>

        <section class="settings-help-card">
          <span><ShieldCheck :size="18" /></span>
          <div><b>Private to your account</b><p>These preferences are saved to your staff account and are not shared with other users.</p></div>
        </section>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.settings-page{display:grid;gap:17px;max-width:1180px;margin:0 auto;color:#342b2d}
.settings-page-heading{display:flex;align-items:center;gap:13px}
.settings-heading-icon{display:grid;width:48px;height:48px;flex:none;place-items:center;border:1px solid #eadcda;border-radius:14px;background:#fff;color:#803340;box-shadow:0 5px 16px rgba(67,36,40,.04)}
.settings-eyebrow{margin:0 0 4px;color:#963846;font-size:9px;font-weight:800;letter-spacing:1.15px}
.settings-page-heading h2{margin:0;color:#38262b;font-size:24px;letter-spacing:-.5px}
.settings-page-heading>div>p:last-child{margin:4px 0 0;color:#75808a;font-size:11px}
.settings-private-label{display:inline-flex;align-items:center;gap:6px;margin-left:auto;padding:7px 10px;border:1px solid #e8dfd9;border-radius:20px;background:#fff;color:#65715f;font-size:9px;font-weight:700}
.settings-feedback{display:flex;align-items:flex-start;gap:8px;margin:0;padding:10px 12px;border:1px solid;border-radius:9px;font-size:11px;line-height:1.5}
.settings-feedback svg{flex:none;margin-top:1px}.settings-feedback.success{border-color:#cfe3d3;background:#f0f8f1;color:#356a43}.settings-feedback.error{border-color:#efcfcd;background:#fff4f2;color:#943b42}
.settings-layout{display:grid;grid-template-columns:minmax(0,1.3fr) minmax(270px,.7fr);align-items:start;gap:15px}
.settings-aside{display:grid;gap:15px;min-width:0}
.settings-panel{min-width:0;padding:20px;border:1px solid #e8e1de;border-radius:14px;background:#fff;box-shadow:0 6px 20px rgba(48,38,39,.035)}
.settings-panel-heading{display:flex;align-items:center;gap:10px;margin-bottom:16px}
.settings-panel-icon{display:grid;width:36px;height:36px;flex:none;place-items:center;border-radius:10px;background:#f7edef;color:#8e3542}
.settings-panel-icon.appearance{background:#fff1e3;color:#b66532}
.settings-panel-heading h3{margin:0;color:#38262b;font-size:13px}.settings-panel-heading p{margin:3px 0 0;color:#828a90;font-size:9px}
.settings-form{display:grid}
.settings-preference-row{display:flex;min-width:0;align-items:center;gap:12px;padding:15px 0;border-top:1px solid #f0eae7;cursor:pointer}
.settings-preference-icon{display:grid;width:38px;height:38px;flex:none;place-items:center;border-radius:11px}
.settings-preference-icon.email{background:#f2effa;color:#715d9a}.settings-preference-icon.health{background:#edf5ee;color:#4f805e}
.settings-preference-copy{display:grid;flex:1;gap:4px;min-width:0}.settings-preference-copy b{color:#3e3a40;font-size:11px}.settings-preference-copy small{color:#7a838b;font-size:9px;line-height:1.5}
.settings-switch{position:relative;display:inline-flex;width:43px;height:24px;flex:none;align-items:center}
.settings-switch input{position:absolute;width:1px;height:1px;opacity:0}
.settings-switch-track{position:relative;width:43px;height:24px;border:1px solid #d5d9dc;border-radius:20px;background:#e8ebed;transition:background .16s,border-color .16s}
.settings-switch-track:after{position:absolute;top:3px;left:3px;width:16px;height:16px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.2);content:"";transition:transform .16s}
.settings-switch input:checked+.settings-switch-track{border-color:#7c2d3b;background:#7c2d3b}
.settings-switch input:checked+.settings-switch-track:after{transform:translateX(19px)}
.settings-switch input:focus-visible+.settings-switch-track{outline:3px solid rgba(146,48,59,.25);outline-offset:2px}
.settings-switch input:disabled+.settings-switch-track{opacity:.55;cursor:not-allowed}
.settings-form-footer{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:9px;padding-top:14px;border-top:1px solid #f0eae7}
.settings-form-footer>span{display:flex;align-items:flex-start;gap:6px;color:#78838a;font-size:8px;line-height:1.5}.settings-form-footer>span svg{flex:none;color:#669072}
.settings-form-footer .primary-button{height:38px;flex:none;font-size:10px}
.settings-loading{display:flex;align-items:center;gap:12px;padding:25px 0;color:#6b747c}
.settings-spinner{width:24px;height:24px;flex:none;border:2px solid #eadbdd;border-top-color:#963846;border-radius:50%;animation:settings-spin .8s linear infinite}
.settings-loading>span:last-child{display:grid;gap:3px}.settings-loading b{color:#3c444b;font-size:10px}.settings-loading small{color:#808991;font-size:9px}
.settings-load-error{display:grid;justify-items:center;gap:8px;padding:20px 10px;text-align:center}
.settings-load-error-icon{display:grid;width:40px;height:40px;place-items:center;border-radius:50%;background:#fff1ef;color:#a44847}
.settings-load-error strong{color:#454147;font-size:11px}.settings-load-error p{max-width:420px;margin:0;color:#7b838a;font-size:9px;line-height:1.55}
.settings-retry{display:inline-flex;align-items:center;gap:6px;margin-top:3px;padding:7px 10px;border:1px solid #e6dcda;border-radius:8px;background:#fff;color:#74323d;font-size:9px;font-weight:700;cursor:pointer}
.settings-retry:disabled{opacity:.55;cursor:wait}
.settings-theme-summary{display:flex;align-items:center;gap:11px;padding:13px;border:1px solid #eee4df;border-radius:10px;background:#fcf9f7}
.settings-theme-preview{display:grid;width:37px;height:37px;flex:none;place-items:center;border-radius:10px;background:#f8e9e7;color:#853541}
.settings-theme-summary>span:last-child{display:grid;gap:4px}.settings-theme-summary small{color:#8e7c7d;font-size:7px;font-weight:800;letter-spacing:.8px}.settings-theme-summary b{color:#42383b;font-size:10px}
.settings-appearance-note{margin:11px 1px 0;color:#78828a;font-size:9px;line-height:1.6}
.settings-help-card{display:flex;align-items:flex-start;gap:10px;padding:14px;border:1px solid #e7e2d9;border-radius:12px;background:linear-gradient(120deg,#fffaf0,#fff)}
.settings-help-card>span{display:grid;width:32px;height:32px;flex:none;place-items:center;border-radius:9px;background:#fff0d6;color:#9b702a}
.settings-help-card b{color:#574a35;font-size:9px}.settings-help-card p{margin:4px 0 0;color:#81796c;font-size:8px;line-height:1.55}
@keyframes settings-spin{to{transform:rotate(360deg)}}

:global(.app-shell.dark-mode .settings-page){color:#e5ebf2}
:global(.app-shell.dark-mode .settings-heading-icon),:global(.app-shell.dark-mode .settings-private-label){border-color:#354350;background:#1a2530;color:#e3bac0}
:global(.app-shell.dark-mode .settings-eyebrow){color:#f1a4a5}
:global(.app-shell.dark-mode .settings-page-heading h2),:global(.app-shell.dark-mode .settings-panel-heading h3){color:#eef2f7}
:global(.app-shell.dark-mode .settings-page-heading>div>p:last-child),:global(.app-shell.dark-mode .settings-panel-heading p){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-panel){border-color:#354350;background:#18232d;box-shadow:0 6px 20px rgba(0,0,0,.1)}
:global(.app-shell.dark-mode .settings-panel-icon){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .settings-panel-icon.appearance){background:#3a2a20;color:#ffc18c}
:global(.app-shell.dark-mode .settings-preference-row),:global(.app-shell.dark-mode .settings-form-footer){border-color:#354350}
:global(.app-shell.dark-mode .settings-preference-copy b){color:#e4e9ed}
:global(.app-shell.dark-mode .settings-preference-copy small),:global(.app-shell.dark-mode .settings-form-footer>span){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-preference-icon.email){background:#302a3d;color:#c6b2df}
:global(.app-shell.dark-mode .settings-preference-icon.health){background:#20372d;color:#93d0a6}
:global(.app-shell.dark-mode .settings-switch-track){border-color:#52606b;background:#35414c}
:global(.app-shell.dark-mode .settings-switch input:checked+.settings-switch-track){border-color:#a74350;background:#a74350}
:global(.app-shell.dark-mode .settings-loading){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-loading b){color:#e2e8ed}
:global(.app-shell.dark-mode .settings-loading small),:global(.app-shell.dark-mode .settings-load-error p){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-load-error-icon){background:#3a252a;color:#ffb4b9}
:global(.app-shell.dark-mode .settings-load-error strong){color:#e5ebf2}
:global(.app-shell.dark-mode .settings-retry){border-color:#435363;background:#202e3a;color:#e3eaf0}
:global(.app-shell.dark-mode .settings-theme-summary){border-color:#354350;background:#202c37}
:global(.app-shell.dark-mode .settings-theme-preview){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .settings-theme-summary small),:global(.app-shell.dark-mode .settings-appearance-note){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-theme-summary b){color:#e2e8ed}
:global(.app-shell.dark-mode .settings-help-card){border-color:#4b4434;background:linear-gradient(120deg,#2c291e,#202a34)}
:global(.app-shell.dark-mode .settings-help-card>span){background:#3a3023;color:#f2c27e}
:global(.app-shell.dark-mode .settings-help-card b){color:#f0dfb8}
:global(.app-shell.dark-mode .settings-help-card p){color:#c3b9a2}

@media(max-width:850px){.settings-layout{grid-template-columns:minmax(0,1.2fr) minmax(240px,.8fr)}}
@media(max-width:700px){.settings-layout{grid-template-columns:1fr}.settings-aside{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:540px){
  .settings-page{gap:13px}.settings-heading-icon{width:41px;height:41px}.settings-page-heading h2{font-size:21px}
  .settings-page-heading>div>p:last-child{max-width:300px;font-size:10px}
  .settings-private-label{gap:4px;padding:6px 7px;font-size:0}.settings-private-label svg{width:16px;height:16px}
  .settings-panel{padding:15px}.settings-preference-row{gap:9px;padding:13px 0}
  .settings-preference-icon{width:33px;height:33px}.settings-preference-copy small{font-size:8px}
  .settings-form-footer{align-items:flex-end}.settings-form-footer>span{max-width:43%}
  .settings-aside{grid-template-columns:1fr}
}
@media(prefers-reduced-motion:reduce){.settings-spinner,.settings-switch-track,.settings-switch-track:after{animation:none;transition:none}}
</style>
