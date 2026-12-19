<script setup lang="ts">
const announcements = [
  { date: 'DEC 18', title: 'Free hypertension screening this weekend', text: 'Community health screening will be available at the Barangay Health Station.', tag: 'Health Service' },
  { date: 'DEC 12', title: 'Monthly NCD monitoring update', text: 'Barangay health workers will conduct scheduled household monitoring visits.', tag: 'Notice' },
]
</script>
<template><div><div class="page-heading"><div><p class="eyebrow">COMMUNITY UPDATES</p><h2>Announcements</h2></div></div><div class="announcement-list"><article v-for="item in announcements" :key="item.title"><time>{{ item.date }}</time><div><span>{{ item.tag }}</span><h3>{{ item.title }}</h3><p>{{ item.text }}</p></div></article></div></div></template>
