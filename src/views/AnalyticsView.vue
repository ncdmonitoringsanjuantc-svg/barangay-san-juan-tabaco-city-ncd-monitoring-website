<script setup lang="ts">
import { Download, FileText, Filter } from 'lucide-vue-next'
const cards = [
  ['1,248', 'Registered households'], ['684', 'NCD cases'], ['73', 'High-risk records'], ['92%', 'Monitoring coverage'],
]
const zones = [
  ['Zone 1', 82], ['Zone 2', 64], ['Zone 3', 91], ['Zone 4', 58], ['Zone 5', 73],
]
</script>
<template>
  <div class="analytics-page">
    <div class="page-heading"><div><p class="eyebrow">DATA ANALYTICS</p><h2>Community health insights</h2></div><div class="heading-actions"><button class="secondary-button"><Filter :size="16" />Filters</button><button class="primary-button"><Download :size="16" />Export report</button></div></div>
    <div class="stat-grid analytics-stats"><article v-for="[value,label] in cards" :key="label" class="stat-card orange"><div class="stat-copy"><span>{{ label }}</span><strong>{{ value }}</strong></div></article></div>
    <div class="dashboard-grid">
      <article class="panel chart-panel"><div class="panel-head"><div><p class="eyebrow">GEOGRAPHIC COMPARISON</p><h3>Cases by zone</h3></div></div><div class="horizontal-bars"><div v-for="[zone,value] in zones" :key="String(zone)" class="hbar"><span>{{ zone }}</span><div><b :style="{ width: value + '%' }"></b></div><strong>{{ value }}</strong></div></div></article>
      <article class="panel"><div class="panel-head"><div><p class="eyebrow">RISK SUMMARY</p><h3>Risk-level distribution</h3></div></div><div class="risk-summary"><div><b>73</b><span>High</span></div><div><b>214</b><span>Moderate</span></div><div><b>397</b><span>Low</span></div></div></article>
    </div>
  </div>
</template>
