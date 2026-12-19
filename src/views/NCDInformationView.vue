<script setup lang="ts">
import { Activity, HeartPulse, Droplets, Dumbbell, Apple } from 'lucide-vue-next'
const diseases = [
  { title: 'Hypertension', text: 'Persistent elevated blood pressure requiring regular monitoring and professional care.', icon: Activity, color: 'red' },
  { title: 'Diabetes', text: 'A metabolic condition that affects blood sugar management and long-term health.', icon: Droplets, color: 'orange' },
  { title: 'Cardiovascular disease', text: 'Conditions affecting the heart and blood vessels that require preventive care.', icon: HeartPulse, color: 'yellow' },
]
</script>
<template>
  <div><div class="page-heading"><div><p class="eyebrow">HEALTH EDUCATION</p><h2>Understanding non-communicable diseases</h2></div></div>
    <section class="education-hero"><div><p class="eyebrow">PREVENTION FIRST</p><h3>Small daily choices create healthier communities.</h3><p>Use reliable information to support early screening, monitoring, and healthy habits.</p></div><div class="education-icons"><span><Apple :size="28" /></span><span><Dumbbell :size="28" /></span><span><HeartPulse :size="28" /></span></div></section>
    <div class="education-grid"><article v-for="item in diseases" :key="item.title" class="education-card" :class="item.color"><span class="education-icon"><component :is="item.icon" :size="24" /></span><h3>{{ item.title }}</h3><p>{{ item.text }}</p><button class="text-button">Learn more →</button></article></div>
  </div>
</template>
