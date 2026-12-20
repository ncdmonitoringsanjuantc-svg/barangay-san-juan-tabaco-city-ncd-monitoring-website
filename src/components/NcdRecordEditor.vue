<script setup lang="ts">
import { reactive, ref, watch } from 'vue'
import type { NcdRecord, NcdRecordInput } from '../services/healthRecords'
import { validateNcdRecordInput } from '../services/healthRecords'
import { formatBirthdate, parseBirthdateInput } from '../utils/dateFormatting'

const props = defineProps<{
  record?: NcdRecord | null
  initialHouseholdReference?: string
  saving?: boolean
  error?: string
}>()
const emit = defineEmits<{
  save: [input: NcdRecordInput]
  cancel: []
}>()

const form = reactive({
  household_reference: '',
  first_name: '',
  last_name: '',
  disease_category: '' as NcdRecordInput['disease_category'] | '',
  purok: '' as NcdRecordInput['purok'] | '',
  maintenance: '',
})
const formError = ref('')
const birthdateDisplay = ref('')

function resetForm() {
  const record = props.record
  Object.assign(form, {
    household_reference: record?.household_reference === 'Unavailable'
      ? ''
      : record?.household_reference ?? props.initialHouseholdReference ?? '',
    first_name: record?.first_name ?? '',
    last_name: record?.last_name ?? '',
    disease_category: record?.disease_category as NcdRecordInput['disease_category'] | undefined ?? '',
    purok: record?.purok as NcdRecordInput['purok'] | null ?? '',
    maintenance: record?.maintenance ?? '',
  })
  birthdateDisplay.value = record?.birth_date ? formatBirthdate(record.birth_date) : ''
  formError.value = ''
}

function formatHouseholdReference(event: Event) {
  const input = event.target as HTMLInputElement
  const digits = input.value.replace(/\D/g, '').replace(/^0+(?=\d)/, '')
  if (!digits) {
    form.household_reference = ''
    return
  }
  form.household_reference = `H-${digits.padStart(2, '0')}`
}

function submit() {
  formError.value = ''
  if (!form.disease_category) {
    formError.value = 'Select a disease category.'
    return
  }
  if (!form.purok) {
    formError.value = 'Select a purok.'
    return
  }

  const birthDate = parseBirthdateInput(birthdateDisplay.value)
  if (!birthDate) {
    formError.value = 'Enter a valid birthdate in MM/DD/YYYY format.'
    return
  }

  const input: NcdRecordInput = {
    household_reference: form.household_reference,
    first_name: form.first_name,
    last_name: form.last_name,
    disease_category: form.disease_category,
    purok: form.purok,
    birth_date: birthDate,
    maintenance: form.maintenance,
  }
  formError.value = validateNcdRecordInput(input)
  if (!formError.value) emit('save', input)
}

watch(() => [props.record, props.initialHouseholdReference], resetForm, { immediate: true })
</script>

<template>
  <div class="modal-backdrop ncd-editor-backdrop" @click.self="emit('cancel')">
    <form class="modal ncd-editor" @submit.prevent="submit">
      <div class="modal-head">
        <div><p class="eyebrow">{{ record ? 'UPDATE RECORD' : 'ADD RECORD' }}</p><h3>{{ record ? 'Edit NCD Record' : 'Add NCD Record' }}</h3></div>
        <button type="button" aria-label="Close form" :disabled="saving" @click="emit('cancel')">×</button>
      </div>
      <div class="form-grid">
        <label class="full">
          Household Number
          <input
            :value="form.household_reference"
            type="text"
            inputmode="numeric"
            autocomplete="off"
            placeholder="1 or H-01"
            required
            @input="formatHouseholdReference"
          >
          <small>Enter any positive household number. It will link to a map point when one exists.</small>
        </label>
        <fieldset class="full name-fields">
          <legend>Name</legend>
          <label>First Name<input v-model.trim="form.first_name" required maxlength="100" autocomplete="given-name"></label>
          <label>Last Name<input v-model.trim="form.last_name" required maxlength="100" autocomplete="family-name"></label>
        </fieldset>
        <label>Disease Category
          <select v-model="form.disease_category" required>
            <option value="" disabled>Select disease</option>
            <option value="hypertension">Hypertension</option>
            <option value="diabetes">Diabetes</option>
            <option value="cardiovascular">Cardiovascular</option>
            <option value="other">Other NCD</option>
          </select>
        </label>
        <label>Purok
          <select v-model="form.purok" required>
            <option value="" disabled>Select purok</option>
            <option v-for="number in 6" :key="number" :value="`Purok ${number}`">Purok {{ number }}</option>
          </select>
        </label>
        <label>Birthdate (MM/DD/YYYY)<input v-model.trim="birthdateDisplay" type="text" placeholder="MM/DD/YYYY" maxlength="10" autocomplete="bday" required></label>
        <label>Maintenance<input v-model.trim="form.maintenance" required maxlength="500" placeholder="Enter maintenance details"></label>
      </div>
      <p v-if="formError || error" class="error-message" role="alert">{{ formError || error }}</p>
      <div class="modal-actions">
        <button type="button" class="secondary-button" :disabled="saving" @click="emit('cancel')">Cancel</button>
        <button class="primary-button" :disabled="saving">{{ saving ? 'Saving…' : record ? 'Save changes' : 'Save record' }}</button>
      </div>
    </form>
  </div>
</template>

<style scoped>
.ncd-editor-backdrop{z-index:1200}
.ncd-editor{max-height:92vh;overflow:auto}
.ncd-editor label small{display:block;margin-top:5px;color:var(--gray);font-size:9px}
.name-fields{display:grid;grid-template-columns:1fr 1fr;gap:4px 14px;min-width:0;margin:0;padding:0;border:0}
.name-fields legend{padding:0 0 6px;font-size:10px;color:#444}
.name-fields label{font-size:10px;color:#444}
@media(max-width:600px){.name-fields{grid-template-columns:1fr}}
</style>
