<script setup lang="ts">
import { Plus } from 'lucide-vue-next'
const users = [
  ['HA', 'Health Administrator', 'administrator', 'Active'],
  ['RN', 'Barangay Nurse', 'barangay_nurse', 'Active'],
  ['HW', 'Community Health Worker', 'barangay_health_worker', 'Active'],
]
</script>
<template><div><div class="page-heading"><div><p class="eyebrow">SYSTEM ADMINISTRATION</p><h2>User management</h2></div><button class="primary-button"><Plus :size="18" />Invite staff</button></div><section class="table-card"><div class="table-wrap"><table><thead><tr><th>User</th><th>Role</th><th>Status</th><th></th></tr></thead><tbody><tr v-for="row in users" :key="row[1]"><td><div class="user-cell"><span>{{ row[0] }}</span><b>{{ row[1] }}</b></div></td><td>{{ row[2] }}</td><td><span class="status active">{{ row[3] }}</span></td><td><button class="row-action">•••</button></td></tr></tbody></table></div></section></div></template>
