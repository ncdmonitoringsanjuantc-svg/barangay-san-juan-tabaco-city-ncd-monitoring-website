<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { Activity, ArrowUpRight, Home, HeartPulse, MapPinOff, ShieldAlert, TrendingUp, Users } from 'lucide-vue-next'

const router = useRouter()
const date = new Intl.DateTimeFormat('en-PH', { weekday: 'long', month: 'long', day: 'numeric', year: 'numeric' }).format(new Date())
const stats = [
  { label: 'Registered households', value: '1,248', change: '+3.8%', icon: Home, tone: 'red' },
  { label: 'Active households', value: '1,196', change: '+2.4%', icon: Users, tone: 'orange' },
  { label: 'Recorded NCD cases', value: '684', change: '+5.1%', icon: HeartPulse, tone: 'yellow' },
  { label: 'Hypertension', value: '412', change: '+4.2%', icon: Activity, tone: 'blue' },
  { label: 'Diabetes', value: '189', change: '+2.7%', icon: TrendingUp, tone: 'green' },
  { label: 'High-risk records', value: '73', change: '+1.9%', icon: ShieldAlert, tone: 'red' },
]
const bars = [42, 58, 48, 72, 64, 82, 76, 88, 68, 92, 84, 96]
const diseaseData = [{ name: 'Hypertension', value: 412, color: '#C40C0C' }, { name: 'Diabetes', value: 189, color: '#FF6500' }, { name: 'Cardiac', value: 53, color: '#F6CE71' }, { name: 'Other', value: 30, color: '#737373' }]
const activities = [
  { title: 'Household profile updated', detail: 'Zone 3 · HH-02318', time: '12 min ago', tone: 'red' },
  { title: 'NCD record registered', detail: 'Hypertension monitoring', time: '38 min ago', tone: 'orange' },
  { title: 'Monthly report generated', detail: 'December health summary', time: '2 hr ago', tone: 'yellow' },
]
const pieBackground = computed(() => 'conic-gradient(#C40C0C 0 60%, #FF6500 60% 88%, #F6CE71 88% 96%, #737373 96% 100%)')
</script>

<template>
  <div class="dashboard">
    <section class="welcome-panel">
      <div><p class="eyebrow">HEALTH OPERATIONS OVERVIEW</p><h2>Good day, Health Administrator</h2><p>{{ date }} · Barangay San Juan, Tabaco City</p></div>
      <div class="quick-actions"><button @click="router.push('/health-map')"><MapPinOff :size="18" />Explore map</button><button @click="router.push('/households')"><Home :size="18" />Register household</button><button class="bright" @click="router.push('/ncd-records')"><HeartPulse :size="18" />Add NCD record</button></div>
    </section>
    <div class="stat-grid">
      <article v-for="stat in stats" :key="stat.label" class="stat-card" :class="stat.tone"><div class="stat-icon"><component :is="stat.icon" :size="20" /></div><div class="stat-copy"><span>{{ stat.label }}</span><strong>{{ stat.value }}</strong></div><small><ArrowUpRight :size="13" />{{ stat.change }}</small></article>
    </div>
    <div class="dashboard-grid">
      <article class="panel chart-panel"><div class="panel-head"><div><p class="eyebrow">MONITORING TREND</p><h3>Monthly case registrations</h3></div><button class="filter-button">2026⌄</button></div><div class="line-chart"><div v-for="(height, i) in bars" :key="i" class="line-bar" :style="{ height: height + '%' }"><span v-if="i === bars.length - 1"></span></div></div><div class="axis"><span>Jan</span><span>Mar</span><span>May</span><span>Jul</span><span>Sep</span><span>Nov</span><span>Dec</span></div></article>
      <article class="panel"><div class="panel-head"><div><p class="eyebrow">CASE DISTRIBUTION</p><h3>NCD categories</h3></div></div><div class="donut-layout"><div class="donut" :style="{ background: pieBackground }"><div><strong>684</strong><small>total cases</small></div></div><div class="legend"><div v-for="item in diseaseData" :key="item.name"><span :style="{ background: item.color }"></span><p>{{ item.name }}<b>{{ item.value }}</b></p></div></div></div></article>
      <article class="panel activity-panel"><div class="panel-head"><div><p class="eyebrow">RECENT ACTIVITY</p><h3>Latest updates</h3></div><button @click="router.push('/activity')" class="text-button">View all</button></div><div class="activity-list"><div v-for="item in activities" :key="item.title" class="activity-item"><span :class="item.tone"></span><div><b>{{ item.title }}</b><small>{{ item.detail }}</small></div><time>{{ item.time }}</time></div></div></article>
    </div>
  </div>
</template>
