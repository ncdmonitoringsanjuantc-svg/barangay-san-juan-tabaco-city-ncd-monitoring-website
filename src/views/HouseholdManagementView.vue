<script setup lang="ts">
import { ref } from 'vue'
import { Plus, Search, SlidersHorizontal, MapPin } from 'lucide-vue-next'

const showModal = ref(false)
const households = [
  { id: 'HH-02318', head: 'Maria Santos', zone: 'Zone 1', members: 5, status: 'Active' },
  { id: 'HH-02317', head: 'Pedro Cruz', zone: 'Zone 2', members: 4, status: 'Active' },
  { id: 'HH-02316', head: 'Ana Reyes', zone: 'Zone 3', members: 6, status: 'Monitoring' },
]
const form = ref({ householdId: '', head: '', zone: '', address: '' })
</script>
<template>
  <div class="crud-page">
    <div class="page-heading"><div><p class="eyebrow">COMMUNITY REGISTRY</p><h2>Household management</h2></div><button class="primary-button" @click="showModal=true"><Plus :size="18" />Register household</button></div>
    <section class="table-card"><div class="table-toolbar"><div class="search-box"><Search :size="17" /><input placeholder="Search household, head, or zone" /></div><button class="filter-button"><SlidersHorizontal :size="16" />Filters</button></div>
      <div class="table-wrap"><table><thead><tr><th>Household ID</th><th>Household head</th><th>Zone</th><th>Members</th><th>Status</th><th></th></tr></thead><tbody><tr v-for="row in households" :key="row.id"><td><b>{{ row.id }}</b></td><td>{{ row.head }}</td><td><MapPin :size="14" /> {{ row.zone }}</td><td>{{ row.members }}</td><td><span class="status" :class="row.status.toLowerCase()">{{ row.status }}</span></td><td><button class="row-action">•••</button></td></tr></tbody></table></div>
    </section>
    <div v-if="showModal" class="modal-backdrop" @click.self="showModal=false"><form class="modal" @submit.prevent="showModal=false"><div class="modal-head"><div><p class="eyebrow">NEW RECORD</p><h3>Register household</h3></div><button type="button" @click="showModal=false">×</button></div><div class="form-grid"><label>Household ID<input v-model="form.householdId" required /></label><label>Household head<input v-model="form.head" required /></label><label>Geographic zone<select v-model="form.zone"><option value="">Select zone</option><option>Zone 1</option><option>Zone 2</option><option>Zone 3</option></select></label><label class="full">Complete address<input v-model="form.address" required /></label></div><p class="form-note">This is a preview form. Configure Supabase and RLS before saving personal or health data.</p><div class="modal-actions"><button type="button" class="secondary-button" @click="showModal=false">Cancel</button><button class="primary-button">Save household</button></div></form></div>
  </div>
</template>
