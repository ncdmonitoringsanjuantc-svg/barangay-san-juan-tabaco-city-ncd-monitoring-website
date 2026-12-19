<script setup lang="ts">
const items = [
  ['Health Administrator', 'Updated a household profile', 'Household management', '12 minutes ago'],
  ['Barangay Nurse', 'Created an NCD record', 'NCD records', '38 minutes ago'],
  ['Health Administrator', 'Generated a monthly report', 'Analytics', '2 hours ago'],
]
</script>
<template><div><div class="page-heading"><div><p class="eyebrow">SECURITY AND ACCOUNTABILITY</p><h2>Activity history</h2></div></div><section class="activity-log"><div v-for="item in items" :key="item[1]" class="activity-item"><span class="red"></span><div><b>{{ item[1] }}</b><small>{{ item[0] }} · {{ item[2] }}</small></div><time>{{ item[3] }}</time></div></section></div></template>
