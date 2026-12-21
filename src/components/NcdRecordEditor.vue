<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import { Activity, CalendarDays, ChevronDown, Droplet, Heart, Info, Stethoscope, X } from 'lucide-vue-next'
import type { NcdDiseaseCategory, NcdRecord, NcdRecordInput } from '../services/healthRecords'
import { validateNcdRecordInput } from '../services/healthRecords'
import { fetchAuthorizedHouseholdMapPoints, type HouseholdMapPoint } from '../services/mapService'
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
  disease_categories: [] as NcdDiseaseCategory[],
  other_disease_category: '',
  purok: '' as NcdRecordInput['purok'] | '',
  maintenance: '',
})
const formError = ref('')
const birthdateDisplay = ref('')
const birthdatePicker = ref('')
const datePickerInput = ref<HTMLInputElement | null>(null)
const categoryDropdown = ref<HTMLDivElement | null>(null)
const categoryToggle = ref<HTMLButtonElement | null>(null)
const categoryDropdownOpen = ref(false)
const householdPoints = ref<HouseholdMapPoint[]>([])
const householdPointsLoading = ref(false)
const householdPointsError = ref('')
const submissionPending = ref(false)

const diseaseChoices: { value: NcdDiseaseCategory; label: string; icon: typeof Heart }[] = [
  { value: 'hypertension', label: 'Hypertension', icon: Heart },
  { value: 'diabetes', label: 'Diabetes', icon: Droplet },
  { value: 'cardiovascular', label: 'Cardiovascular', icon: Activity },
  { value: 'other', label: 'Other NCD', icon: Stethoscope },
]
const selectedDiseaseChoices = computed(() =>
  diseaseChoices.filter(choice => form.disease_categories.includes(choice.value)),
)
const normalizedHouseholdReference = computed(() => normalizeHouseholdReference(form.household_reference))
const matchedHousehold = computed(() => householdPoints.value.find(point =>
  point.reference_no.toUpperCase() === normalizedHouseholdReference.value,
))
const existingUnmappedHousehold = computed(() =>
  Boolean(
    props.record
    && !matchedHousehold.value
    && normalizedHouseholdReference.value
    && normalizeHouseholdReference(props.record.household_reference) === normalizedHouseholdReference.value,
  ),
)
const householdStatus = computed(() => {
  const entered = form.household_reference.trim()
  if (householdPointsLoading.value) return { text: 'Checking authorized household map points…', tone: 'pending' }
  if (householdPointsError.value) return { text: `Could not verify household numbers: ${householdPointsError.value}`, tone: 'error' }
  if (entered && existingUnmappedHousehold.value) return { text: 'This existing record has no matching authorized map point.', tone: 'pending' }
  if (!householdPoints.value.length) return { text: 'No authorized household map points are available.', tone: 'error' }
  if (!entered) return { text: `${householdPoints.value.length} authorized household numbers available.`, tone: 'neutral' }
  if (!normalizedHouseholdReference.value) return { text: 'Enter a number (for example 1) or an identifier such as H-01.', tone: 'error' }
  if (matchedHousehold.value) return { text: `${matchedHousehold.value.reference_no} matches an authorized household.`, tone: 'success' }
  return { text: `${normalizedHouseholdReference.value} was not found among the authorized household map points.`, tone: 'error' }
})
const canSaveHousehold = computed(() => Boolean(matchedHousehold.value || existingUnmappedHousehold.value))

function normalizeHouseholdReference(value: string): string {
  const match = /^(?:H-)?(\d+)$/i.exec(value.trim())
  if (!match) return ''
  const number = match[1].replace(/^0+(?=\d)/, '')
  if (number === '0') return ''
  return `H-${number.padStart(2, '0')}`
}

async function loadHouseholdPoints() {
  householdPointsLoading.value = true
  householdPointsError.value = ''
  try {
    householdPoints.value = await fetchAuthorizedHouseholdMapPoints()
  } catch (error) {
    householdPointsError.value = error instanceof Error
      ? error.message
      : 'Could not load authorized household map points.'
  } finally {
    householdPointsLoading.value = false
  }
}

function resetForm() {
  const record = props.record
  const storedCategories = (record?.disease_category ?? '')
    .split(',')
    .map(category => category.trim())
    .filter(Boolean)
  const knownCategories: NcdDiseaseCategory[] = ['hypertension', 'diabetes', 'cardiovascular']
  const selectedCategories = knownCategories.filter(category =>
    storedCategories.some(stored => stored.toLowerCase() === category),
  )
  const otherValues = storedCategories.filter(stored =>
    !knownCategories.includes(stored.toLowerCase() as NcdDiseaseCategory),
  )
  if (otherValues.length) selectedCategories.push('other')

  Object.assign(form, {
    household_reference: record?.household_reference === 'Unavailable'
      ? ''
      : record?.household_reference ?? props.initialHouseholdReference ?? '',
    first_name: record?.first_name ?? '',
    last_name: record?.last_name ?? '',
    disease_categories: selectedCategories,
    other_disease_category: otherValues.length
      ? otherValues.map(value => value.toLowerCase() === 'other' ? 'Other NCD' : value).join(', ')
      : '',
    purok: record?.purok as NcdRecordInput['purok'] | null ?? '',
    maintenance: record?.maintenance ?? '',
  })
  birthdateDisplay.value = record?.birth_date ? formatBirthdate(record.birth_date) : ''
  birthdatePicker.value = record?.birth_date ?? ''
  formError.value = ''
  submissionPending.value = false
  categoryDropdownOpen.value = false
}

function normalizeHouseholdInput() {
  const normalized = normalizeHouseholdReference(form.household_reference)
  if (normalized) form.household_reference = normalized
}

function openBirthdatePicker() {
  const picker = datePickerInput.value
  if (!picker) return
  if (typeof picker.showPicker === 'function') picker.showPicker()
  else picker.click()
}

function updateBirthdateFromPicker(event: Event) {
  const value = (event.target as HTMLInputElement).value
  birthdatePicker.value = value
  birthdateDisplay.value = value ? formatBirthdate(value) : ''
}

function updateBirthdatePickerFromText() {
  birthdatePicker.value = parseBirthdateInput(birthdateDisplay.value) ?? ''
}

function closeCategoryDropdown(restoreFocus = false) {
  if (!categoryDropdownOpen.value) return
  categoryDropdownOpen.value = false
  if (restoreFocus) categoryToggle.value?.focus()
}

function closeCategoryDropdownOnOutsideClick(event: PointerEvent) {
  if (event.target instanceof Node && !categoryDropdown.value?.contains(event.target)) {
    closeCategoryDropdown()
  }
}

function toggleCategoryDropdown() {
  categoryDropdownOpen.value = !categoryDropdownOpen.value
}

function removeDiseaseCategory(category: NcdDiseaseCategory) {
  form.disease_categories = form.disease_categories.filter(selected => selected !== category)
  if (category === 'other') form.other_disease_category = ''
}

function closeEditor() {
  if (!props.saving && !submissionPending.value) emit('cancel')
}

function submit() {
  if (props.saving || submissionPending.value) return
  formError.value = ''
  normalizeHouseholdInput()
  if (householdPointsLoading.value) {
    formError.value = 'Wait for household verification to finish.'
    return
  }
  if (householdPointsError.value) {
    formError.value = 'Household numbers could not be verified. Try again before saving.'
    return
  }
  if (!canSaveHousehold.value) {
    formError.value = householdStatus.value.tone === 'error'
      ? householdStatus.value.text
      : 'Select an authorized household map point.'
    return
  }
  if (!form.disease_categories.length) {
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
    household_reference: normalizedHouseholdReference.value,
    first_name: form.first_name,
    last_name: form.last_name,
    disease_categories: [...form.disease_categories],
    other_disease_category: form.other_disease_category,
    purok: form.purok,
    birth_date: birthDate,
    maintenance: form.maintenance,
  }
  formError.value = validateNcdRecordInput(input)
  if (!formError.value) {
    submissionPending.value = true
    emit('save', input)
  }
}

watch(() => [props.record, props.initialHouseholdReference], resetForm, { immediate: true })
watch(() => props.saving, (saving, wasSaving) => {
  if (wasSaving && !saving) submissionPending.value = false
})
onMounted(() => {
  void loadHouseholdPoints()
  document.addEventListener('pointerdown', closeCategoryDropdownOnOutsideClick)
})
onBeforeUnmount(() => {
  document.removeEventListener('pointerdown', closeCategoryDropdownOnOutsideClick)
})
</script>

<template>
  <div class="modal-backdrop ncd-editor-backdrop" @click.self="closeEditor">
    <form
      class="modal ncd-editor"
      role="dialog"
      aria-modal="true"
      aria-labelledby="ncd-editor-title"
      :aria-busy="saving || submissionPending"
      @submit.prevent="submit"
    >
      <header class="editor-header">
        <div>
          <p class="eyebrow">{{ record ? 'UPDATE RECORD' : 'NCD PATIENT REGISTRY' }}</p>
          <h2 id="ncd-editor-title">{{ record ? 'Edit NCD Record' : 'Add NCD Record' }}</h2>
          <p class="editor-subtitle">Enter household details and health information.</p>
        </div>
        <button class="editor-close" type="button" aria-label="Close form" :disabled="saving || submissionPending" @click="closeEditor">
          <X :size="18" />
        </button>
      </header>

      <div class="editor-body" :class="{ 'has-open-category': categoryDropdownOpen }">
        <fieldset class="editor-section">
          <legend>Household Information</legend>
          <div class="section-grid">
            <label class="editor-field full">
              <span class="field-label">Household Number <span class="required-mark">*</span></span>
              <input
                v-model="form.household_reference"
                type="text"
                inputmode="text"
                autocomplete="off"
                placeholder="Enter a number or H-01"
                required
                :aria-invalid="householdStatus.tone === 'error' && !!form.household_reference"
                @blur="normalizeHouseholdInput"
              >
              <span class="household-status" :class="`is-${householdStatus.tone}`" aria-live="polite">
                {{ householdStatus.text }}
                <button v-if="householdPointsError" type="button" class="retry-lookup" :disabled="householdPointsLoading" @click="loadHouseholdPoints">
                  {{ householdPointsLoading ? 'Retrying…' : 'Try again' }}
                </button>
              </span>
            </label>
            <label class="editor-field">
              <span class="field-label">First Name <span class="required-mark">*</span></span>
              <input v-model.trim="form.first_name" required maxlength="100" autocomplete="given-name" placeholder="First name">
            </label>
            <label class="editor-field">
              <span class="field-label">Last Name <span class="required-mark">*</span></span>
              <input v-model.trim="form.last_name" required maxlength="100" autocomplete="family-name" placeholder="Last name">
            </label>
          </div>
        </fieldset>

        <fieldset class="editor-section">
          <legend>Health Information</legend>
          <div class="section-grid">
            <div class="category-field full">
              <span class="field-label">Disease Categories <span class="required-mark">*</span> <Info class="category-info" :size="13" aria-label="Select all conditions that apply" /></span>
              <div
                ref="categoryDropdown"
                class="category-dropdown"
                :class="{ 'is-open': categoryDropdownOpen }"
                @keydown.esc.prevent.stop="closeCategoryDropdown(true)"
              >
                <div class="category-value">
                  <button
                    v-for="choice in selectedDiseaseChoices"
                    :key="choice.value"
                    type="button"
                    class="category-chip"
                    :class="`tone-${choice.value}`"
                    :aria-label="`Remove ${choice.label}`"
                    :disabled="saving || submissionPending"
                    @click="removeDiseaseCategory(choice.value)"
                  >
                    <component :is="choice.icon" class="category-icon" :size="14" aria-hidden="true" />
                    <span>{{ choice.label }}</span>
                    <X :size="13" aria-hidden="true" />
                  </button>
                  <button
                    v-if="!selectedDiseaseChoices.length"
                    type="button"
                    class="category-placeholder"
                    aria-label="Select one or more disease categories"
                    :aria-expanded="categoryDropdownOpen"
                    aria-controls="ncd-category-options"
                    :disabled="saving || submissionPending"
                    @click="toggleCategoryDropdown"
                  >
                    Select one or more categories
                  </button>
                  <button
                    ref="categoryToggle"
                    type="button"
                    class="category-toggle"
                    :aria-label="categoryDropdownOpen ? 'Close disease categories' : 'Open disease categories'"
                    :aria-expanded="categoryDropdownOpen"
                    aria-controls="ncd-category-options"
                    :disabled="saving || submissionPending"
                    @click="toggleCategoryDropdown"
                  >
                    <ChevronDown :size="18" aria-hidden="true" />
                  </button>
                </div>
                <div v-if="categoryDropdownOpen" id="ncd-category-options" class="category-menu">
                  <label
                    v-for="choice in diseaseChoices"
                    :key="choice.value"
                    class="disease-choice"
                    :class="[{ 'is-checked': form.disease_categories.includes(choice.value) }, `tone-${choice.value}`]"
                  >
                    <input v-model="form.disease_categories" type="checkbox" :value="choice.value" :disabled="saving || submissionPending">
                    <component :is="choice.icon" :size="15" aria-hidden="true" />
                    <span>{{ choice.label }}</span>
                  </label>
                </div>
              </div>
              <small class="field-hint">Select all that apply.</small>
            </div>

            <label v-if="form.disease_categories.includes('other')" class="editor-field full">
              <span class="field-label">Specify Other NCD <span class="required-mark">*</span></span>
              <input v-model.trim="form.other_disease_category" required maxlength="100" placeholder="Enter disease category">
            </label>

            <label class="editor-field">
              <span class="field-label">Purok <span class="required-mark">*</span></span>
              <select v-model="form.purok" required>
                <option value="" disabled>Select purok</option>
                <option v-for="number in 6" :key="number" :value="`Purok ${number}`">Purok {{ number }}</option>
              </select>
            </label>
            <label class="editor-field">
              <span class="field-label">Birthdate <span class="required-mark">*</span></span>
              <span class="birthdate-control">
                <input
                  v-model.trim="birthdateDisplay"
                  type="text"
                  placeholder="MM/DD/YYYY"
                  maxlength="10"
                  autocomplete="bday"
                  required
                  @input="updateBirthdatePickerFromText"
                >
                <button type="button" class="calendar-button" aria-label="Choose birthdate from calendar" @click="openBirthdatePicker">
                  <CalendarDays :size="17" />
                </button>
                <input
                  ref="datePickerInput"
                  v-model="birthdatePicker"
                  class="date-picker-input"
                  type="date"
                  tabindex="-1"
                  aria-hidden="true"
                  @change="updateBirthdateFromPicker"
                >
              </span>
              <small class="field-hint">Type a date or use the calendar.</small>
            </label>
            <label class="editor-field full">
              <span class="field-label">Maintenance <span class="required-mark">*</span></span>
              <input v-model.trim="form.maintenance" required maxlength="500" placeholder="Enter maintenance details">
            </label>
          </div>
        </fieldset>

        <p v-if="formError || error" class="editor-error" role="alert">{{ formError || error }}</p>
      </div>

      <footer class="editor-footer">
        <button type="button" class="cancel-button" :disabled="saving || submissionPending" @click="closeEditor">Cancel</button>
        <button class="save-button" type="submit" :disabled="saving || submissionPending">
          {{ saving || submissionPending ? 'Saving…' : record ? 'Save Changes' : 'Save Record' }}
        </button>
      </footer>
    </form>
  </div>
</template>

<style scoped>
.ncd-editor-backdrop{z-index:1200;padding:20px;background:rgba(38,20,24,.46);backdrop-filter:blur(3px)}
.ncd-editor{display:flex;flex-direction:column;width:min(700px,100%);max-height:min(760px,calc(100dvh - 40px));padding:0;overflow:hidden;border:1px solid rgba(255,255,255,.82);border-radius:18px;background:#fff;box-shadow:0 28px 80px rgba(37,20,23,.28);color:#342b2d}
.editor-header{display:flex;flex:none;align-items:flex-start;justify-content:space-between;gap:16px;padding:20px 24px 16px;border-bottom:1px solid #eee7e3;background:linear-gradient(120deg,#fff 68%,#fff8f2)}
.editor-header .eyebrow{margin:0 0 5px;color:var(--red);font-size:9px;letter-spacing:1.35px}
.editor-header h2{margin:0;color:#3b252b;font-size:20px;font-weight:600;letter-spacing:-.3px;line-height:1.35}
.editor-subtitle{margin:4px 0 0;color:#746b6b;font-size:11px;line-height:1.5}
.editor-close{display:grid;flex:none;width:34px;height:34px;place-items:center;border:1px solid #eee4df;border-radius:9px;background:#fff;color:#65595a;transition:background .15s,border-color .15s,color .15s}
.editor-close:hover:not(:disabled){border-color:#e3c9c4;background:#fff6f4;color:var(--red)}
.editor-body{min-height:0;padding:14px 24px 16px;overflow-y:auto;overscroll-behavior:contain}
.editor-section{min-width:0;margin:0;padding:0;border:0}
.editor-section+ .editor-section{margin-top:17px;padding-top:15px;border-top:1px solid #f0e9e5}
.editor-section legend{margin:0 0 10px;padding:0;color:#4e3037;font-size:12px;font-weight:700}
.section-grid{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px 16px}
.full{grid-column:1/-1}
.ncd-editor .editor-field{display:flex;min-width:0;flex-direction:column;gap:6px;margin:0;color:#4d4243;font-size:11px;font-weight:600}
.field-label{display:block;color:#4d4243;font-size:10px;font-weight:600}
.required-mark{color:var(--orange)}
.editor-field>input,.editor-field>select,.birthdate-control{width:100%;height:38px;border:1px solid #e3d9d4;border-radius:8px;background:#fff;color:#352d2e;font-size:11px;transition:border-color .15s,box-shadow .15s}
.editor-field>input,.editor-field>select{padding:0 11px}
.editor-field input::placeholder{color:#aaa1a0}
.editor-field>input:focus,.editor-field>select:focus,.birthdate-control:focus-within{border-color:var(--orange);outline:0;box-shadow:0 0 0 3px rgba(184,86,50,.11)}
.editor-field>select{appearance:auto}
.household-status,.field-hint{display:block;color:#777071;font-size:9px;font-weight:400;line-height:1.45}
.household-status.is-success{color:#34734c}
.household-status.is-error{color:#a73535}
.household-status.is-pending{color:#8b6527}
.retry-lookup{margin-left:5px;padding:0;border:0;background:none;color:var(--red);font-size:9px;font-weight:600;text-decoration:underline}
.category-field{display:flex;min-width:0;flex-direction:column;gap:6px}
.category-dropdown{min-width:0}
.category-info{margin-left:3px;vertical-align:-2px;color:#9b8585}
.category-dropdown{position:relative;min-width:0}
.category-dropdown.is-open{z-index:3}
.category-value{display:flex;min-height:40px;flex-wrap:wrap;align-items:center;gap:5px;padding:4px 7px;border:1px solid #dfcfcb;border-radius:9px;background:#fff;transition:border-color .15s,box-shadow .15s}
.category-value:focus-within,.category-dropdown.is-open .category-value{border-color:var(--red);box-shadow:0 0 0 3px rgba(118,44,59,.08)}
.category-chip{display:inline-flex;min-width:0;height:27px;align-items:center;gap:5px;padding:0 7px;border:1px solid #efd0cf;border-radius:7px;background:#fae8e8;color:#702b36;font-family:inherit;font-size:10px;font-weight:500;white-space:nowrap;transition:background .12s,border-color .12s}
.category-chip:hover:not(:disabled){border-color:#e4b7b7;background:#f8dede}
.category-chip>span{overflow:hidden;text-overflow:ellipsis}
.category-chip>svg:last-child{flex:none;color:#a86a70}
.category-chip:disabled{cursor:not-allowed;opacity:.6}
.category-placeholder{min-width:0;flex:1;padding:5px 5px;border:0;background:transparent;color:#786e6f;font-family:inherit;font-size:11px;text-align:left}
.category-placeholder:focus-visible,.category-toggle:focus-visible,.category-chip:focus-visible{outline:2px solid rgba(184,86,50,.35);outline-offset:1px}
.category-toggle{display:grid;width:29px;height:28px;flex:none;place-items:center;margin-left:auto;border:0;border-radius:6px;background:transparent;color:#624c50;transition:background .12s,color .12s,transform .15s}
.category-toggle:hover:not(:disabled){background:#f8efec;color:var(--red)}
.category-dropdown.is-open .category-toggle svg{transform:rotate(180deg)}
.category-menu{position:absolute;top:calc(100% + 5px);right:0;left:0;z-index:5;display:grid;max-height:200px;gap:2px;overflow-y:auto;padding:5px;border:1px solid #e4d7d2;border-radius:10px;background:#fff;box-shadow:0 12px 26px rgba(53,34,36,.16)}
.ncd-editor .disease-choice{display:flex;min-height:36px;flex-direction:row;align-items:center;justify-content:flex-start;gap:9px;margin:0;padding:0 9px;border-radius:7px;color:#45383a;font-size:11px;font-weight:500;text-align:left;cursor:pointer;transition:background .12s,color .12s}
.disease-choice:hover{background:#fbf1ef;color:#552a34}
.disease-choice.is-checked{background:#f9eded;color:#642b37;font-weight:600}
.disease-choice input{width:15px;height:15px;flex:none;margin:0;accent-color:var(--red)}
.disease-choice input:disabled{opacity:.6}
.disease-choice svg{flex:none}
.disease-choice.tone-hypertension svg,.category-chip.tone-hypertension .category-icon{color:#bb3845}
.disease-choice.tone-diabetes svg{color:#d25c3d}
.disease-choice.tone-cardiovascular svg{color:#8e4050}
.disease-choice.tone-other svg,.category-chip.tone-other .category-icon{color:#79566c}
.category-chip.tone-diabetes .category-icon{color:#d25c3d}
.category-chip.tone-cardiovascular .category-icon{color:#8e4050}
.editor-body.has-open-category{padding-bottom:205px}
.field-hint{color:#8a8080}
.birthdate-control{display:flex;align-items:center;overflow:hidden}
.birthdate-control>input[type="text"]{width:100%;min-width:0;height:100%;padding:0 11px;border:0;background:transparent;color:#352d2e;font-size:11px;outline:0}
.calendar-button{display:grid;width:38px;height:100%;flex:none;place-items:center;border:0;border-left:1px solid #eee5e0;background:#fff;color:var(--red);transition:background .15s}
.calendar-button:hover{background:#fbf2ee}
.date-picker-input{position:fixed;width:1px;height:1px;opacity:0;pointer-events:none}
.editor-error{margin:13px 0 0;padding:9px 11px;border:1px solid #f1d0ce;border-radius:8px;background:#fff5f4;color:#9d3030;font-size:10px;line-height:1.5}
.editor-footer{display:flex;flex:none;justify-content:flex-end;gap:9px;padding:12px 24px 16px;border-top:1px solid #eee7e3;background:#fff}
.cancel-button,.save-button{display:inline-flex;min-width:100px;height:38px;align-items:center;justify-content:center;padding:0 15px;border-radius:8px;font-family:inherit;font-size:11px;font-weight:600;transition:background .15s,border-color .15s,transform .15s}
.cancel-button{border:1px solid #ddd4cf;background:#fff;color:#554b4b}
.cancel-button:hover:not(:disabled){border-color:#bdb0aa;background:#faf8f7}
.save-button{border:1px solid var(--red);background:var(--red);color:#fff;box-shadow:0 4px 10px rgba(118,44,59,.16)}
.save-button:hover:not(:disabled){transform:translateY(-1px);background:#5e202e}
.cancel-button:disabled,.save-button:disabled,.editor-close:disabled{cursor:not-allowed;opacity:.58}
:global(html.dark-mode .ncd-editor){border-color:#354252;background:#18212b;color:#e5ebf2}
:global(html.dark-mode .ncd-editor .editor-header){border-color:#354350;background:linear-gradient(120deg,#1b2631 68%,#28242a)}
:global(html.dark-mode .ncd-editor .editor-header .eyebrow){color:#f1a4a5}
:global(html.dark-mode .ncd-editor .editor-header h2){color:#eef2f7}
:global(html.dark-mode .ncd-editor .editor-subtitle){color:#a8b5c2}
:global(html.dark-mode .ncd-editor .editor-close){border-color:#435363;background:#202e3a;color:#dce4ed}
:global(html.dark-mode .ncd-editor .editor-close:hover:not(:disabled)){border-color:#75515b;background:#38232d;color:#f2a8a9}
:global(html.dark-mode .ncd-editor .editor-section+ .editor-section){border-color:#354350}
:global(html.dark-mode .ncd-editor .editor-section legend){color:#f0c4c6}
:global(html.dark-mode .ncd-editor .field-label),
:global(html.dark-mode .ncd-editor .editor-field){color:#dce4ed}
:global(html.dark-mode .ncd-editor .editor-field>input),
:global(html.dark-mode .ncd-editor .editor-field>select){border-color:#354252;background:#10171f;color:#e5ebf2;color-scheme:dark}
:global(html.dark-mode .ncd-editor .editor-field>input::placeholder){color:#8492a2}
:global(html.dark-mode .ncd-editor .editor-field>input:focus),
:global(html.dark-mode .ncd-editor .editor-field>select:focus),
:global(html.dark-mode .ncd-editor .birthdate-control:focus-within){border-color:#e5946d;box-shadow:0 0 0 3px rgba(229,148,109,.15)}
:global(html.dark-mode .ncd-editor .household-status),
:global(html.dark-mode .ncd-editor .field-hint){color:#a8b5c2}
:global(html.dark-mode .ncd-editor .household-status.is-success){color:#93d4a7}
:global(html.dark-mode .ncd-editor .household-status.is-error){color:#ffb4b9}
:global(html.dark-mode .ncd-editor .household-status.is-pending){color:#f1ce6b}
:global(html.dark-mode .ncd-editor .retry-lookup){color:#f1a4a5}
:global(html.dark-mode .ncd-editor .category-info){color:#a8b5c2}
:global(html.dark-mode .ncd-editor .category-value){border-color:#435363;background:#10171f}
:global(html.dark-mode .ncd-editor .category-value:focus-within),
:global(html.dark-mode .ncd-editor .category-dropdown.is-open .category-value){border-color:#e07b80;box-shadow:0 0 0 3px rgba(224,123,128,.14)}
:global(html.dark-mode .ncd-editor .category-chip){border-color:#603b40;background:#38232d;color:#f2c5c8}
:global(html.dark-mode .ncd-editor .category-chip:hover:not(:disabled)){border-color:#87535c;background:#493039}
:global(html.dark-mode .ncd-editor .category-chip>svg:last-child){color:#d69ba1}
:global(html.dark-mode .ncd-editor .category-placeholder){color:#a8b5c2}
:global(html.dark-mode .ncd-editor .category-toggle){color:#dce4ed}
:global(html.dark-mode .ncd-editor .category-toggle:hover:not(:disabled)){background:#38232d;color:#f2a8a9}
:global(html.dark-mode .ncd-editor .category-menu){border-color:#435363;background:#1b2631;box-shadow:0 12px 26px rgba(0,0,0,.4)}
:global(html.dark-mode .ncd-editor .disease-choice){color:#dce4ed}
:global(html.dark-mode .ncd-editor .disease-choice:hover){background:#263341;color:#fff}
:global(html.dark-mode .ncd-editor .disease-choice.is-checked){background:#38232d;color:#f2c5c8}
:global(html.dark-mode .ncd-editor .disease-choice.tone-hypertension svg),
:global(html.dark-mode .ncd-editor .category-chip.tone-hypertension .category-icon){color:#f08b94}
:global(html.dark-mode .ncd-editor .disease-choice.tone-diabetes svg),
:global(html.dark-mode .ncd-editor .category-chip.tone-diabetes .category-icon){color:#f39a75}
:global(html.dark-mode .ncd-editor .disease-choice.tone-cardiovascular svg),
:global(html.dark-mode .ncd-editor .category-chip.tone-cardiovascular .category-icon){color:#d997a8}
:global(html.dark-mode .ncd-editor .disease-choice.tone-other svg),
:global(html.dark-mode .ncd-editor .category-chip.tone-other .category-icon){color:#c6a3d1}
:global(html.dark-mode .ncd-editor .birthdate-control){border-color:#354252;background:#10171f}
:global(html.dark-mode .ncd-editor .birthdate-control>input[type="text"]){color:#e5ebf2}
:global(html.dark-mode .ncd-editor .calendar-button){border-color:#354252;background:#202e3a;color:#f1a4a5}
:global(html.dark-mode .ncd-editor .calendar-button:hover){background:#38232d}
:global(html.dark-mode .ncd-editor .editor-error){border-color:#6e3239;background:#351c22;color:#ffb4b9}
:global(html.dark-mode .ncd-editor .editor-footer){border-color:#354350;background:#1b2631}
:global(html.dark-mode .ncd-editor .cancel-button){border-color:#435363;background:#202e3a;color:#dce4ed}
:global(html.dark-mode .ncd-editor .cancel-button:hover:not(:disabled)){border-color:#586b7c;background:#293746}
:global(html.dark-mode .ncd-editor .save-button){border-color:#96323e;background:#96323e;color:#fff;box-shadow:0 4px 10px rgba(0,0,0,.2)}
:global(html.dark-mode .ncd-editor .save-button:hover:not(:disabled)){border-color:#ab3c49;background:#ab3c49}
@media(max-width:640px){
  .ncd-editor-backdrop{place-items:center;padding:10px}
  .ncd-editor{width:100%;max-height:calc(100dvh - 20px);border-radius:15px}
  .editor-header{padding:16px 17px 13px}
  .editor-header h2{font-size:18px}
  .editor-body{padding:13px 17px 14px}
  .editor-body.has-open-category{padding-bottom:205px}
  .section-grid{grid-template-columns:minmax(0,1fr);gap:11px}
  .full{grid-column:1}
  .editor-section+ .editor-section{margin-top:14px;padding-top:13px}
  .editor-footer{padding:11px 17px 14px}
}
</style>
