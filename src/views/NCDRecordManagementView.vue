<script setup lang="ts">
import { ref } from 'vue'
import { Plus, Search, SlidersHorizontal } from 'lucide-vue-next'

const showModal = ref(false)
const form = ref({
  purok: '',
  patientName: '',
  birthDate: '',
  hasHypertension: null as boolean | null,
  hasDiabetes: null as boolean | null,
  maintenance: '',
  householdNo: '',
})
</script>

<template>
  <div class="crud-page">
    <div class="page-heading">
      <div>
        <p class="eyebrow">CLINICAL MONITORING</p>
        <h2>NCD patient registry</h2>
      </div>
      <button class="primary-button" @click="showModal = true">
        <Plus :size="18" /> Add patient record
      </button>
    </div>

    <section class="table-card">
      <div class="table-toolbar">
        <div class="search-box">
          <Search :size="17" />
          <input placeholder="Search name, Purok, or household number" />
        </div>
        <button class="filter-button"><SlidersHorizontal :size="16" />Filters</button>
      </div>
      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Purok</th>
              <th>Name</th>
              <th>Birthdate</th>
              <th>HPN</th>
              <th>DM</th>
              <th>Maintenance</th>
              <th>Household number</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td colspan="7" class="empty-state">
                Patient records will appear here after this registry is connected to Supabase.
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div v-if="showModal" class="modal-backdrop" @click.self="showModal = false">
      <form class="modal" @submit.prevent>
        <div class="modal-head">
          <div>
            <p class="eyebrow">NEW PATIENT RECORD</p>
            <h3>Add NCD patient</h3>
          </div>
          <button type="button" aria-label="Close" @click="showModal = false">×</button>
        </div>

        <div class="form-grid">
          <label>Purok<input v-model.trim="form.purok" required /></label>
          <label>Name<input v-model.trim="form.patientName" required /></label>
          <label>Birthdate<input v-model="form.birthDate" type="date" /></label>
          <label>Household number<input v-model.trim="form.householdNo" required /></label>
          <label>
            HPN
            <select v-model="form.hasHypertension" required>
              <option :value="null" disabled>Select status</option>
              <option :value="true">Yes</option>
              <option :value="false">No</option>
            </select>
          </label>
          <label>
            DM
            <select v-model="form.hasDiabetes" required>
              <option :value="null" disabled>Select status</option>
              <option :value="true">Yes</option>
              <option :value="false">No</option>
            </select>
          </label>
          <label class="full">Maintenance<textarea v-model.trim="form.maintenance" rows="3" /></label>
        </div>

        <p class="form-note">
          These fields match the provided register. This form is not connected to Supabase yet;
          do not enter real patient information until saving and access controls are implemented.
        </p>
        <div class="modal-actions">
          <button type="button" class="secondary-button" @click="showModal = false">Close</button>
          <button type="button" class="primary-button" disabled>Save after Supabase integration</button>
        </div>
      </form>
    </div>
  </div>
</template>
