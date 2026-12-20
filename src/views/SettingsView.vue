<script setup lang="ts">
import { Check, Moon, Settings, ShieldCheck, Sun } from 'lucide-vue-next'
import { useTheme } from '../composables/useTheme'

const { darkMode, toggleTheme } = useTheme()

function setAppearance(appearance: 'light' | 'dark') {
  if (darkMode.value !== (appearance === 'dark')) toggleTheme()
}
</script>

<template>
  <div class="settings-page">
    <header class="settings-page-heading">
      <span class="settings-heading-icon"><Settings :size="21" /></span>
      <div>
        <p class="settings-eyebrow">PERSONAL PREFERENCES</p>
        <h2>Settings</h2>
        <p>Choose the appearance that works best for you.</p>
      </div>
      <span class="settings-private-label"><ShieldCheck :size="15" />Personal settings</span>
    </header>

    <div class="settings-layout settings-layout-single">
      <aside class="settings-aside">
        <section class="settings-panel appearance-panel">
          <header class="settings-panel-heading">
            <span class="settings-panel-icon appearance"><component :is="darkMode ? Moon : Sun" :size="18" /></span>
            <div><h3>Appearance</h3><p>Switch between light and dark mode.</p></div>
          </header>
          <div class="settings-theme-options" role="group" aria-label="Appearance">
            <button
              type="button"
              class="settings-theme-choice"
              :class="{ selected: !darkMode }"
              :aria-pressed="!darkMode"
              @click="setAppearance('light')"
            >
              <Sun :size="18" />
              <span>Light mode</span>
              <Check v-if="!darkMode" :size="16" class="settings-theme-check" />
            </button>
            <button
              type="button"
              class="settings-theme-choice"
              :class="{ selected: darkMode }"
              :aria-pressed="darkMode"
              @click="setAppearance('dark')"
            >
              <Moon :size="18" />
              <span>Dark mode</span>
              <Check v-if="darkMode" :size="16" class="settings-theme-check" />
            </button>
          </div>
          <p class="settings-appearance-note">{{ darkMode ? 'Dark mode is active.' : 'Light mode is active.' }} Your choice is saved in this browser.</p>
        </section>

        <section class="settings-help-card">
          <span><ShieldCheck :size="18" /></span>
          <div><b>Your preference is remembered</b><p>Your light or dark mode choice is saved in this browser.</p></div>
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
.settings-layout{display:grid;grid-template-columns:minmax(0,1fr);align-items:start;gap:15px}
.settings-aside{display:grid;gap:15px;min-width:0}
.settings-panel{min-width:0;padding:20px;border:1px solid #e8e1de;border-radius:14px;background:#fff;box-shadow:0 6px 20px rgba(48,38,39,.035)}
.settings-panel-heading{display:flex;align-items:center;gap:10px;margin-bottom:16px}
.settings-panel-icon{display:grid;width:36px;height:36px;flex:none;place-items:center;border-radius:10px;background:#f7edef;color:#8e3542}
.settings-panel-icon.appearance{background:#fff1e3;color:#b66532}
.settings-panel-heading h3{margin:0;color:#38262b;font-size:13px}.settings-panel-heading p{margin:3px 0 0;color:#828a90;font-size:9px}
.settings-theme-options{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
.settings-theme-choice{display:flex;min-width:0;align-items:center;gap:9px;padding:12px;border:1px solid #e8dfdc;border-radius:10px;background:#fff;color:#65715f;font:inherit;font-size:10px;font-weight:700;text-align:left;cursor:pointer}
.settings-theme-choice:hover{border-color:#cfaa9c;background:#fffaf7}
.settings-theme-choice.selected{border-color:#9c4a52;background:#f8eceb;color:#7c2d3b;box-shadow:0 0 0 2px rgba(156,74,82,.08)}
.settings-theme-choice>span{flex:1}
.settings-theme-check{flex:none}
.settings-appearance-note{margin:11px 1px 0;color:#78828a;font-size:9px;line-height:1.6}
.settings-help-card{display:flex;align-items:flex-start;gap:10px;padding:14px;border:1px solid #e7e2d9;border-radius:12px;background:linear-gradient(120deg,#fffaf0,#fff)}
.settings-help-card>span{display:grid;width:32px;height:32px;flex:none;place-items:center;border-radius:9px;background:#fff0d6;color:#9b702a}
.settings-help-card b{color:#574a35;font-size:9px}.settings-help-card p{margin:4px 0 0;color:#81796c;font-size:8px;line-height:1.55}


:global(.app-shell.dark-mode .settings-page){color:#e5ebf2}
:global(.app-shell.dark-mode .settings-heading-icon),:global(.app-shell.dark-mode .settings-private-label){border-color:#354350;background:#1a2530;color:#e3bac0}
:global(.app-shell.dark-mode .settings-eyebrow){color:#f1a4a5}
:global(.app-shell.dark-mode .settings-page-heading h2),:global(.app-shell.dark-mode .settings-panel-heading h3){color:#eef2f7}
:global(.app-shell.dark-mode .settings-page-heading>div>p:last-child),:global(.app-shell.dark-mode .settings-panel-heading p){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-panel){border-color:#354350;background:#18232d;box-shadow:0 6px 20px rgba(0,0,0,.1)}
:global(.app-shell.dark-mode .settings-panel-icon){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .settings-panel-icon.appearance){background:#3a2a20;color:#ffc18c}
:global(html.dark-mode button.settings-theme-choice){border-color:#3b4a58;background:#1b2631;color:#d4dee8}
:global(html.dark-mode button.settings-theme-choice:hover){border-color:#68798a;background:#263543}
:global(html.dark-mode button.settings-theme-choice.selected){border-color:#be6571;background:#422730;color:#ffe1e2;box-shadow:0 0 0 2px rgba(190,101,113,.14)}
:global(html.dark-mode .settings-appearance-note){color:#a8b5c2}
:global(.app-shell.dark-mode .settings-help-card){border-color:#4b4434;background:linear-gradient(120deg,#2c291e,#202a34)}
:global(.app-shell.dark-mode .settings-help-card>span){background:#3a3023;color:#f2c27e}
:global(.app-shell.dark-mode .settings-help-card b){color:#f0dfb8}
:global(.app-shell.dark-mode .settings-help-card p){color:#c3b9a2}

@media(max-width:700px){.settings-aside{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:540px){
  .settings-page{gap:13px}.settings-heading-icon{width:41px;height:41px}.settings-page-heading h2{font-size:21px}
  .settings-page-heading>div>p:last-child{max-width:300px;font-size:10px}
  .settings-private-label{gap:4px;padding:6px 7px;font-size:0}.settings-private-label svg{width:16px;height:16px}
  .settings-panel{padding:15px}
  .settings-aside{grid-template-columns:1fr}
}
</style>
