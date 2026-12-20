<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref } from 'vue'
import type { Component } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import {
  Activity, ArrowRight, Building2, CalendarDays, Check, ChevronRight,
  Clock3, Eye, HeartPulse, Info, Mail, MapPin, MapPinned, Pencil, Phone,
  Plus, Search, ShieldCheck, Stethoscope, Upload, UserRound, Users, X,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import {
  fetchContactOffice,
  fetchContactPeople,
  saveContactOffice,
  saveContactPerson,
  setContactPersonStatus,
  type ContactOffice,
  type ContactOfficeInput,
  type ContactPerson,
  type ContactPersonInput,
  type ContactPosition,
} from '../services/contactDirectory'

const auth = useAuthStore()
const route = useRoute()
const isPublicRoute = computed(() => !route.path.startsWith('/app/'))
const isAdministrator = computed(() => auth.isAuthenticated
  && auth.accountStatus === 'active'
  && auth.profile.role === 'administrator'
  && !auth.demoMode)
const loading = ref(true)
const saving = ref(false)
const error = ref('')
const notice = ref('')
const people = ref<ContactPerson[]>([])
const office = ref<ContactOffice | null>(null)
const manageDirectory = ref(false)
const managerTab = ref<'people' | 'office'>('people')
const officePreviewMode = ref(false)
const directorySearch = ref('')
const positionFilter = ref<'all' | ContactPosition>('all')
const serviceAreaFilter = ref('all')
const photoErrors = ref(new Set<number>())
const personModalOpen = ref(false)
const previewMode = ref(false)
const editingPerson = ref<ContactPerson | null>(null)
const selectedPhoto = ref<File | null>(null)
const localPhotoUrl = ref<string | null>(null)
const removeCurrentPhoto = ref(false)

const positionLabels: Record<ContactPosition, string> = {
  barangay_captain: 'Barangay Captain',
  barangay_nurse: 'Barangay Nurse',
  barangay_health_worker: 'Barangay Health Worker',
}

const personForm = reactive({
  position: 'barangay_health_worker' as ContactPosition,
  full_name: '',
  service_area: '',
  contact_number: '',
  email: '',
  office_location: '',
  directions_url: '',
  office_hours: '',
  consultation_schedule: '',
  display_order: 0,
  is_active: false,
  is_published: false,
})

const officeForm = reactive<ContactOfficeInput>({
  barangay_name: 'Barangay San Juan',
  city: 'Tabaco City',
  province: 'Albay',
  address: '',
  office_hours: '',
  contact_number: '',
  email: '',
  directions_url: '',
  is_published: false,
})

interface HelpService {
  title: string
  description: string
  icon: Component
  primaryContact: ContactPosition
  secondaryContact?: ContactPosition
  accent: string
}

const helpServices: HelpService[] = [
  {
    title: 'NCD monitoring support',
    description: 'Get assistance with hypertension, diabetes, and other non-communicable disease monitoring.',
    icon: HeartPulse,
    primaryContact: 'barangay_nurse',
    accent: 'rose',
  },
  {
    title: 'Health checkups',
    description: 'Ask about community health checkups, monitoring schedules, and available services.',
    icon: Stethoscope,
    primaryContact: 'barangay_nurse',
    secondaryContact: 'barangay_health_worker',
    accent: 'orange',
  },
  {
    title: 'Household health information',
    description: 'Get help with household health monitoring and recorded information.',
    icon: Building2,
    primaryContact: 'barangay_nurse',
    accent: 'blue',
  },
  {
    title: 'Community health programs',
    description: 'Find out about barangay health activities, awareness campaigns, and community programs.',
    icon: Users,
    primaryContact: 'barangay_nurse',
    secondaryContact: 'barangay_health_worker',
    accent: 'green',
  },
  {
    title: 'Barangay assistance',
    description: 'Connect with barangay leadership for general administrative concerns and assistance.',
    icon: ShieldCheck,
    primaryContact: 'barangay_captain',
    accent: 'gold',
  },
]

const publicPeople = computed(() => people.value
  .filter(person => person.is_active && person.is_published)
  .sort((left, right) => left.display_order - right.display_order || left.full_name.localeCompare(right.full_name)))

const captain = computed(() => publicPeople.value.find(person => person.position === 'barangay_captain') ?? null)
const nurse = computed(() => publicPeople.value.find(person => person.position === 'barangay_nurse') ?? null)
const healthWorkers = computed(() => publicPeople.value.filter(person => person.position === 'barangay_health_worker'))
const publicOffice = computed(() => office.value?.is_published ? office.value : null)

const serviceAreas = computed(() => Array.from(new Set(
  healthWorkers.value.map(person => person.service_area?.trim()).filter((area): area is string => Boolean(area)),
)).sort((left, right) => left.localeCompare(right)))

const filteredPeople = computed(() => {
  const search = directorySearch.value.trim().toLocaleLowerCase()
  return publicPeople.value.filter(person => {
    if (positionFilter.value !== 'all' && person.position !== positionFilter.value) return false
    if (serviceAreaFilter.value !== 'all' && person.service_area !== serviceAreaFilter.value) return false
    return !search || [
      person.full_name,
      positionLabels[person.position],
      person.service_area,
      person.contact_number,
      person.office_location,
    ].some(value => value?.toLocaleLowerCase().includes(search))
  })
})

const hasDirectoryFilters = computed(() => Boolean(
  directorySearch.value.trim() || positionFilter.value !== 'all' || serviceAreaFilter.value !== 'all',
))

const photoPreviewUrl = computed(() => {
  if (removeCurrentPhoto.value) return null
  return localPhotoUrl.value || editingPerson.value?.image_url || null
})

const officeMapEmbedUrl = computed(() => {
  if (!publicOffice.value?.address) return ''
  const address = [
    publicOffice.value.address,
    publicOffice.value.barangay_name,
    publicOffice.value.city,
    publicOffice.value.province,
  ].filter(Boolean).join(', ')
  return `https://maps.google.com/maps?q=${encodeURIComponent(address)}&output=embed`
})

function positionLabel(position: ContactPosition) {
  return positionLabels[position]
}

function initials(name?: string | null) {
  if (!name?.trim()) return ''
  return name.trim().split(/\s+/).slice(0, 2).map(part => part[0]).join('').toLocaleUpperCase()
}

function phoneHref(number?: string | null) {
  if (!number?.trim()) return ''
  const sanitized = number.trim().replace(/[^\d+*#;,]/g, '')
  return /\d/.test(sanitized) ? `tel:${sanitized}` : ''
}

function emailHref(email?: string | null) {
  return email?.trim() ? `mailto:${email.trim()}` : ''
}

function personPhotoAvailable(person: ContactPerson) {
  return Boolean(person.image_url && !photoErrors.value.has(person.id))
}

function markPhotoError(personId: number) {
  photoErrors.value.add(personId)
}

function locationFor(person: ContactPerson | null) {
  return person?.office_location || publicOffice.value?.address || ''
}

function hoursFor(person: ContactPerson | null) {
  return person?.office_hours || publicOffice.value?.office_hours || ''
}

function contactFor(position: ContactPosition) {
  if (position === 'barangay_captain') return captain.value
  if (position === 'barangay_nurse') return nurse.value
  return healthWorkers.value[0] ?? null
}

function serviceContactHref(position: ContactPosition) {
  const number = phoneHref(contactFor(position)?.contact_number)
  return number || '#contact-directory'
}

function serviceContactLabel(position: ContactPosition) {
  const contact = contactFor(position)
  return phoneHref(contact?.contact_number) ? `Call ${position === 'barangay_health_worker' ? 'a BHW' : position === 'barangay_nurse' ? 'the Nurse' : 'the Captain'}` : `Find ${position === 'barangay_health_worker' ? 'a BHW' : position === 'barangay_nurse' ? 'the Nurse' : 'the Captain'}`
}

function clearDirectoryFilters() {
  directorySearch.value = ''
  positionFilter.value = 'all'
  serviceAreaFilter.value = 'all'
}

function syncOfficeForm(record: ContactOffice | null) {
  Object.assign(officeForm, {
    barangay_name: record?.barangay_name ?? 'Barangay San Juan',
    city: record?.city ?? 'Tabaco City',
    province: record?.province ?? 'Albay',
    address: record?.address ?? '',
    office_hours: record?.office_hours ?? '',
    contact_number: record?.contact_number ?? '',
    email: record?.email ?? '',
    directions_url: record?.directions_url ?? '',
    is_published: record?.is_published ?? false,
  })
}

async function loadDirectory() {
  loading.value = true
  error.value = ''
  try {
    const [personRows, officeRow] = await Promise.all([fetchContactPeople(), fetchContactOffice()])
    people.value = personRows
    photoErrors.value = new Set()
    office.value = officeRow
    if (!saving.value) syncOfficeForm(officeRow)
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load the contact directory.'
  } finally {
    loading.value = false
  }
}

function openPersonEditor(person: ContactPerson | null = null) {
  releaseLocalPhoto()
  editingPerson.value = person
  selectedPhoto.value = null
  removeCurrentPhoto.value = false
  previewMode.value = false
  Object.assign(personForm, {
    position: person?.position ?? 'barangay_health_worker',
    full_name: person?.full_name ?? '',
    service_area: person?.service_area ?? '',
    contact_number: person?.contact_number ?? '',
    email: person?.email ?? '',
    office_location: person?.office_location ?? '',
    directions_url: person?.directions_url ?? '',
    office_hours: person?.office_hours ?? '',
    consultation_schedule: person?.consultation_schedule ?? '',
    display_order: person?.display_order ?? 0,
    is_active: person?.is_active ?? false,
    is_published: person?.is_published ?? false,
  })
  error.value = ''
  personModalOpen.value = true
}

function closePersonEditor() {
  personModalOpen.value = false
  releaseLocalPhoto()
  selectedPhoto.value = null
}

function releaseLocalPhoto() {
  if (localPhotoUrl.value) URL.revokeObjectURL(localPhotoUrl.value)
  localPhotoUrl.value = null
}

function handlePhotoSelect(event: Event) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0]
  input.value = ''
  if (!file) return
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
    error.value = 'Choose a JPG, PNG, or WebP profile photo.'
    return
  }
  if (file.size > 5 * 1024 * 1024) {
    error.value = 'Choose a profile photo smaller than 5 MB.'
    return
  }
  error.value = ''
  releaseLocalPhoto()
  selectedPhoto.value = file
  localPhotoUrl.value = URL.createObjectURL(file)
  removeCurrentPhoto.value = false
}

function personInput(): ContactPersonInput {
  return {
    ...personForm,
    full_name: personForm.full_name.trim(),
    service_area: personForm.service_area.trim(),
    contact_number: personForm.contact_number.trim(),
    email: personForm.email.trim(),
    office_location: personForm.office_location.trim(),
    directions_url: personForm.position === 'barangay_nurse' ? personForm.directions_url.trim() : '',
    office_hours: personForm.office_hours.trim(),
    consultation_schedule: personForm.consultation_schedule.trim(),
    display_order: Number(personForm.display_order) || 0,
    image_file: selectedPhoto.value,
    remove_image: removeCurrentPhoto.value,
    previous_image_path: editingPerson.value?.image_path ?? null,
  }
}

async function savePerson() {
  error.value = ''
  notice.value = ''
  if (!personForm.full_name.trim()) {
    error.value = 'Enter the official’s or health worker’s full name.'
    return
  }
  saving.value = true
  try {
    const result = await saveContactPerson(personInput(), editingPerson.value?.id)
    notice.value = editingPerson.value ? 'Contact profile updated.' : 'Contact profile added.'
    if (result.warning) notice.value += ` ${result.warning}`
    closePersonEditor()
    await loadDirectory()
  } catch (saveError) {
    error.value = saveError instanceof Error ? saveError.message : 'Could not save this contact profile.'
  } finally {
    saving.value = false
  }
}

async function updatePersonStatus(person: ContactPerson, active: boolean) {
  error.value = ''
  notice.value = ''
  saving.value = true
  try {
    await setContactPersonStatus(person.id, { is_active: active, is_published: person.is_published })
    notice.value = active ? 'Contact profile activated.' : 'Contact profile deactivated.'
    await loadDirectory()
  } catch (statusError) {
    error.value = statusError instanceof Error ? statusError.message : 'Could not update this contact profile.'
  } finally {
    saving.value = false
  }
}

async function saveOffice() {
  error.value = ''
  notice.value = ''
  if (!officeForm.barangay_name.trim() || !officeForm.city.trim() || !officeForm.province.trim()) {
    error.value = 'Enter the barangay, city, and province.'
    return
  }
  saving.value = true
  try {
    await saveContactOffice(officeForm)
    notice.value = 'Barangay office information updated.'
    await loadDirectory()
  } catch (officeError) {
    error.value = officeError instanceof Error ? officeError.message : 'Could not save the office information.'
  } finally {
    saving.value = false
  }
}

function toggleManager() {
  manageDirectory.value = !manageDirectory.value
  officePreviewMode.value = false
  error.value = ''
  notice.value = ''
}

onMounted(loadDirectory)
onBeforeUnmount(releaseLocalPhoto)
</script>

<template>
  <main class="contact-page" :class="{ 'contact-page-standalone': isPublicRoute }">
    <header class="contact-page-heading">
      <div>
        <p class="contact-eyebrow"><span></span>BARANGAY SAN JUAN · TABACO CITY</p>
        <h2>Contact &amp; Health Support</h2>
        <p>Connect with your local barangay officials and healthcare personnel for community assistance, health-related concerns, and support services.</p>
      </div>
      <div class="contact-heading-actions">
        <RouterLink v-if="isPublicRoute && auth.isAuthenticated" to="/app" class="contact-outline-button">Return to system</RouterLink>
        <RouterLink v-else-if="isPublicRoute" to="/login" class="contact-outline-button">Staff sign in</RouterLink>
        <button v-if="isAdministrator" class="contact-outline-button" type="button" @click="toggleManager">
          <Pencil :size="16" />{{ manageDirectory ? 'View directory' : 'Manage directory' }}
        </button>
        <button class="contact-outline-button" type="button" :disabled="loading" @click="loadDirectory">
          <Activity :size="16" />Refresh
        </button>
      </div>
    </header>

    <p v-if="notice" class="contact-feedback success" role="status"><Check :size="16" />{{ notice }}</p>
    <p v-if="error && !personModalOpen" class="contact-feedback failure" role="alert"><Info :size="16" />{{ error }}</p>

    <div v-if="loading" class="contact-loading" role="status">
      <span class="contact-spinner"></span>Loading contact information…
    </div>

    <section v-else-if="manageDirectory && isAdministrator" class="contact-manager">
      <header class="contact-manager-heading">
        <div><p class="contact-eyebrow"><span></span>ADMINISTRATOR WORKSPACE</p><h3>Contact directory management</h3><p>Only active, published directory information is shown to visitors.</p></div>
        <button v-if="managerTab === 'people'" class="contact-primary-button" type="button" @click="openPersonEditor()"><Plus :size="16" />Add contact</button>
      </header>
      <div class="contact-manager-tabs" role="tablist" aria-label="Contact management sections">
        <button type="button" role="tab" :aria-selected="managerTab === 'people'" :class="{ active: managerTab === 'people' }" @click="managerTab = 'people'"><Users :size="16" />People <span>{{ people.length }}</span></button>
        <button type="button" role="tab" :aria-selected="managerTab === 'office'" :class="{ active: managerTab === 'office' }" @click="managerTab = 'office'; officePreviewMode = false"><Building2 :size="16" />Office information</button>
      </div>

      <section v-if="managerTab === 'people'" class="contact-manager-panel">
        <div v-if="!people.length" class="contact-empty manager-empty"><Users :size="27" /><strong>No contacts have been added</strong><span>Add verified personnel information to begin the directory.</span><button class="contact-primary-button" type="button" @click="openPersonEditor()"><Plus :size="15" />Add first contact</button></div>
        <div v-else class="contact-table-wrap">
          <table class="contact-table">
            <thead><tr><th>Person</th><th>Position / area</th><th>Contact</th><th>Display status</th><th>Actions</th></tr></thead>
            <tbody>
              <tr v-for="person in people" :key="person.id">
                <td><div class="contact-table-person"><span>{{ initials(person.full_name) }}</span><b>{{ person.full_name }}</b></div></td>
                <td>{{ positionLabel(person.position) }}<small v-if="person.service_area">{{ person.service_area }}</small></td>
                <td>{{ person.contact_number || 'Not provided' }}<small>{{ person.email || 'No email listed' }}</small></td>
                <td><span class="contact-status" :class="{ active: person.is_active && person.is_published }">{{ !person.is_active ? 'Inactive' : person.is_published ? 'Published' : 'Unpublished' }}</span></td>
                <td><div class="contact-table-actions">
                  <button class="contact-icon-button" type="button" :aria-label="`Edit ${person.full_name}`" @click="openPersonEditor(person)"><Pencil :size="15" /></button>
                  <button class="contact-text-button" type="button" :disabled="saving" @click="updatePersonStatus(person, !person.is_active)">{{ person.is_active ? 'Deactivate' : 'Activate' }}</button>
                </div></td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <div v-else-if="officePreviewMode" class="contact-office-editor contact-office-preview">
        <div class="contact-office-editor-head"><div><p class="contact-eyebrow"><span></span>OFFICE DETAILS PREVIEW</p><h4>{{ officeForm.barangay_name || 'Barangay office' }}</h4><p>Review these details before saving or publishing them.</p></div><Eye :size="24" /></div>
        <div class="contact-office-preview-details">
          <div><small>LOCATION</small><b>{{ [officeForm.address, officeForm.city, officeForm.province].filter(Boolean).join(', ') || 'No address entered' }}</b></div>
          <div><small>OFFICE HOURS</small><b>{{ officeForm.office_hours || 'Not provided' }}</b></div>
          <div><small>CONTACT NUMBER</small><b>{{ officeForm.contact_number || 'Not provided' }}</b></div>
          <div><small>EMAIL</small><b>{{ officeForm.email || 'Not provided' }}</b></div>
          <div><small>DIRECTIONS URL</small><b>{{ officeForm.directions_url || 'Not provided' }}</b></div>
        </div>
        <p class="contact-preview-warning"><ShieldCheck :size="16" />{{ officeForm.is_published ? 'These office details will be visible after they are saved.' : 'These office details remain unpublished until an administrator publishes them.' }}</p>
        <button class="contact-outline-button" type="button" @click="officePreviewMode = false">Back to editing</button>
      </div>
      <form v-else class="contact-office-editor" @submit.prevent="saveOffice">
        <div class="contact-office-editor-head"><div><p class="contact-eyebrow"><span></span>VERIFIED OFFICE DETAILS</p><h4>Barangay office information</h4><p>Only enter an address, schedule, and directions link after they have been verified.</p></div><button class="contact-text-button" type="button" @click="officePreviewMode = true"><Eye :size="15" />Preview changes</button></div>
        <div class="contact-form-grid">
          <label>Barangay name<input v-model.trim="officeForm.barangay_name" required maxlength="120"></label>
          <label>City<input v-model.trim="officeForm.city" required maxlength="120"></label>
          <label>Province<input v-model.trim="officeForm.province" required maxlength="120"></label>
          <label>Official contact number<input v-model.trim="officeForm.contact_number" type="tel" placeholder="Leave blank if unavailable"></label>
          <label class="full">Complete office address<textarea v-model.trim="officeForm.address" rows="2" placeholder="Enter a verified office address"></textarea></label>
          <label>Office operating hours<textarea v-model.trim="officeForm.office_hours" rows="2" placeholder="Enter verified office hours"></textarea></label>
          <label>Official email<input v-model.trim="officeForm.email" type="email" placeholder="Leave blank if unavailable"></label>
          <label class="full">Verified map / directions URL<input v-model.trim="officeForm.directions_url" type="url" placeholder="https://…"></label>
        </div>
        <label class="contact-check"><input v-model="officeForm.is_published" type="checkbox"><span><b>Publish office information</b><small>Visitors can see this information once it is verified.</small></span></label>
        <p v-if="error" class="contact-feedback failure" role="alert"><Info :size="16" />{{ error }}</p>
        <button class="contact-primary-button" type="submit" :disabled="saving"><Check :size="16" />{{ saving ? 'Saving…' : 'Save office information' }}</button>
      </form>
    </section>

    <template v-else>
      <section class="contact-hero">
        <div class="contact-hero-copy">
          <span class="contact-hero-kicker"><HeartPulse :size="15" />HERE FOR OUR COMMUNITY</span>
          <h1>Local support.<br><em>People you can reach.</em></h1>
          <p>Find the right barangay contact for health services, community programs, and general assistance. Contact details appear here once they are verified and published.</p>
          <a href="#contact-directory" class="contact-hero-link">Find a contact <ArrowRight :size="16" /></a>
          <div class="contact-hero-location"><MapPin :size="17" /><span><b>{{ publicOffice?.barangay_name || 'Barangay San Juan' }}</b><small>{{ publicOffice?.city || 'Tabaco City' }}, {{ publicOffice?.province || 'Albay' }}<template v-if="publicOffice?.address"> · {{ publicOffice.address }}</template></small></span></div>
          <div class="contact-hero-promise"><ShieldCheck :size="17" /><span>Published contact details are shown only after verification.</span></div>
        </div>
        <div class="contact-hero-art" aria-hidden="true">
          <div class="contact-art-orbit orbit-a"></div><div class="contact-art-orbit orbit-b"></div>
          <div class="contact-art-center"><HeartPulse :size="57" /></div>
          <div class="contact-art-node node-a"><Stethoscope :size="21" /></div>
          <div class="contact-art-node node-b"><Users :size="21" /></div>
          <div class="contact-art-node node-c"><MapPin :size="21" /></div>
          <div class="contact-art-caption"><span></span><b>Barangay health support</b></div>
        </div>
      </section>

      <section id="directory" class="contact-personnel-section">
        <div class="contact-section-heading">
          <div><p class="contact-eyebrow"><span></span>YOUR LOCAL SUPPORT TEAM</p><h2>Meet Your Barangay Officials and Health Personnel</h2></div>
          <p>Choose the right contact for your concern. Call and email actions are available when verified details have been published.</p>
        </div>
        <div class="contact-lead-grid">
          <article class="contact-profile-card captain-card">
            <div class="contact-profile-top">
              <div v-if="captain && personPhotoAvailable(captain)" class="contact-person-photo captain-photo"><img :src="captain.image_url ?? ''" :alt="`Photo of ${captain.full_name}`" @error="markPhotoError(captain.id)"></div>
              <div v-else class="contact-person-photo captain-photo photo-placeholder"><UserRound :size="34" /><span>{{ initials(captain?.full_name) || '—' }}</span></div>
              <span class="contact-role-label leadership-label"><ShieldCheck :size="14" />BARANGAY LEADERSHIP</span>
            </div>
            <div class="contact-profile-body">
              <p class="contact-profile-kicker">PRIMARY BARANGAY CONTACT</p>
              <h3>{{ captain?.full_name || 'Barangay Captain' }}</h3>
              <p class="contact-profile-position">Barangay Captain, Barangay San Juan</p>
              <div class="contact-profile-meta">
                <span><MapPin :size="15" />{{ locationFor(captain) || 'Office location not yet provided' }}</span>
                <span><Clock3 :size="15" />{{ hoursFor(captain) || 'Office hours not yet provided' }}</span>
                <span><Phone :size="15" />{{ captain?.contact_number || 'Contact number not yet available' }}</span>
                <span v-if="captain?.email"><Mail :size="15" />{{ captain.email }}</span>
              </div>
              <p v-if="!captain" class="contact-profile-empty">Verified captain details will appear here when published by the administrator.</p>
              <div class="contact-profile-actions">
                <a v-if="phoneHref(captain?.contact_number)" class="contact-call-button" :href="phoneHref(captain?.contact_number)"><Phone :size="15" />Call Now</a>
                <a v-if="emailHref(captain?.email)" class="contact-email-button" :href="emailHref(captain?.email)"><Mail :size="15" />Send Email</a>
                <a v-if="publicOffice?.directions_url" class="contact-link-button" :href="publicOffice.directions_url" target="_blank" rel="noopener noreferrer"><MapPinned :size="15" />View Office Location</a>
                <span v-if="!phoneHref(captain?.contact_number) && !emailHref(captain?.email) && !publicOffice?.directions_url" class="contact-action-unavailable">Contact actions will appear when details are verified.</span>
              </div>
            </div>
          </article>

          <article class="contact-profile-card nurse-card">
            <div class="contact-profile-top nurse-top">
              <div v-if="nurse && personPhotoAvailable(nurse)" class="contact-person-photo"><img :src="nurse.image_url ?? ''" :alt="`Photo of ${nurse.full_name}`" @error="markPhotoError(nurse.id)"></div>
              <div v-else class="contact-person-photo photo-placeholder"><Stethoscope :size="31" /><span>{{ initials(nurse?.full_name) || '—' }}</span></div>
              <span class="contact-role-label health-label"><HeartPulse :size="14" />HEALTH PERSONNEL</span>
            </div>
            <div class="contact-profile-body">
              <p class="contact-profile-kicker">COMMUNITY HEALTH CONTACT</p>
              <h3>{{ nurse?.full_name || 'Barangay Nurse' }}</h3>
              <p class="contact-profile-position">Barangay Nurse</p>
              <p class="contact-nurse-description">For NCD-related concerns, health monitoring, medication maintenance questions, and other community health assistance, residents can contact the Barangay Nurse.</p>
              <div class="contact-profile-meta">
                <span><MapPin :size="15" />{{ locationFor(nurse) || 'Health center location not yet provided' }}</span>
                <span><CalendarDays :size="15" />{{ nurse?.consultation_schedule || 'Consultation schedule not yet provided' }}</span>
                <span><Phone :size="15" />{{ nurse?.contact_number || 'Contact number not yet available' }}</span>
                <span v-if="nurse?.email"><Mail :size="15" />{{ nurse.email }}</span>
              </div>
              <p v-if="!nurse" class="contact-profile-empty">Verified nurse details will appear here when published by the administrator.</p>
              <div class="contact-profile-actions">
                <a v-if="phoneHref(nurse?.contact_number)" class="contact-call-button" :href="phoneHref(nurse?.contact_number)"><Phone :size="15" />Call Nurse</a>
                <a v-if="emailHref(nurse?.email)" class="contact-email-button" :href="emailHref(nurse?.email)"><Mail :size="15" />Send Email</a>
                <a v-if="nurse?.directions_url" class="contact-link-button" :href="nurse.directions_url" target="_blank" rel="noopener noreferrer"><MapPinned :size="15" />View Health Center</a>
                <span v-if="!phoneHref(nurse?.contact_number) && !emailHref(nurse?.email) && !nurse?.directions_url" class="contact-action-unavailable">Contact actions will appear when details are verified.</span>
              </div>
            </div>
          </article>
        </div>

        <div class="contact-bhw-heading">
        <div><p class="contact-eyebrow"><span></span>NEIGHBORHOOD HEALTH SUPPORT</p><h3>Barangay Health Workers</h3></div>
          <span>{{ healthWorkers.length }} {{ healthWorkers.length === 1 ? 'published worker' : 'published workers' }}</span>
        </div>
        <div v-if="healthWorkers.length" class="contact-bhw-grid">
          <article v-for="worker in healthWorkers" :key="worker.id" class="contact-bhw-card">
            <div class="contact-bhw-photo">
              <img v-if="personPhotoAvailable(worker)" :src="worker.image_url ?? ''" :alt="`Photo of ${worker.full_name}`" @error="markPhotoError(worker.id)">
              <div v-else class="photo-placeholder"><UserRound :size="29" /><span>{{ initials(worker.full_name) }}</span></div>
            </div>
            <div class="contact-bhw-copy"><p class="contact-profile-kicker">BARANGAY HEALTH WORKER</p><h4>{{ worker.full_name }}</h4><p>{{ worker.service_area || 'Service area not provided' }}</p></div>
            <div class="contact-bhw-footer">
              <span><Phone :size="14" />{{ worker.contact_number || 'Contact number not available' }}</span>
              <div>
                <a v-if="phoneHref(worker.contact_number)" :href="phoneHref(worker.contact_number)" :aria-label="`Call ${worker.full_name}`"><Phone :size="15" />Call</a>
                <a v-if="emailHref(worker.email)" :href="emailHref(worker.email)" :aria-label="`Email ${worker.full_name}`"><Mail :size="15" />Email</a>
                <span v-if="!phoneHref(worker.contact_number) && !emailHref(worker.email)" class="bhw-no-call">No contact method listed</span>
              </div>
            </div>
          </article>
        </div>
        <div v-else class="contact-empty contact-bhw-empty">
          <Users :size="25" /><strong>Barangay Health Worker contacts are not available yet</strong>
          <span>Verified names, assigned service areas, and contact methods will appear here when published.</span>
        </div>
      </section>

      <section class="contact-office-section">
        <div class="contact-office-copy">
          <p class="contact-eyebrow"><span></span>IN-PERSON ASSISTANCE</p>
          <h2>Visit Our Barangay Office</h2>
          <p class="contact-office-lead">For barangay services and in-person assistance, use the verified office details below.</p>
          <div class="contact-office-facts">
            <div><span class="office-fact-icon"><Building2 :size="17" /></span><span><small>BARANGAY</small><b>{{ publicOffice?.barangay_name || 'Barangay San Juan' }}</b></span></div>
            <div><span class="office-fact-icon"><MapPin :size="17" /></span><span><small>LOCATION</small><b>{{ [publicOffice?.address, publicOffice?.city || 'Tabaco City', publicOffice?.province || 'Albay'].filter(Boolean).join(', ') || 'Complete office address not yet provided' }}</b></span></div>
            <div><span class="office-fact-icon"><Clock3 :size="17" /></span><span><small>OFFICE HOURS</small><b>{{ publicOffice?.office_hours || 'Operating hours not yet provided' }}</b></span></div>
            <div><span class="office-fact-icon"><Phone :size="17" /></span><span><small>OFFICIAL CONTACT</small><b>{{ publicOffice?.contact_number || 'Office number not yet available' }}</b></span></div>
          </div>
          <div class="contact-office-actions">
            <a v-if="publicOffice?.directions_url" class="contact-call-button" :href="publicOffice.directions_url" target="_blank" rel="noopener noreferrer"><MapPinned :size="16" />Get Directions</a>
            <span v-else class="contact-action-unavailable"><MapPinned :size="15" />Verified directions link not yet available</span>
            <a v-if="phoneHref(publicOffice?.contact_number)" class="contact-link-button" :href="phoneHref(publicOffice?.contact_number)"><Phone :size="15" />Call Barangay Office</a>
            <a v-if="emailHref(publicOffice?.email)" class="contact-link-button" :href="emailHref(publicOffice?.email)"><Mail :size="15" />Email Barangay Office</a>
          </div>
          <p v-if="!publicOffice" class="contact-office-unpublished">Office details will be displayed here after an administrator verifies and publishes them.</p>
        </div>
        <div class="contact-office-map">
          <iframe v-if="officeMapEmbedUrl" :src="officeMapEmbedUrl" title="Map of the published Barangay San Juan office address" loading="lazy" referrerpolicy="no-referrer-when-downgrade"></iframe>
          <div v-else class="contact-map-placeholder"><span><MapPinned :size="34" /></span><b>Office map coming soon</b><p>A map will appear after a verified office address is published.</p></div>
          <a v-if="publicOffice?.directions_url" class="contact-map-directions" :href="publicOffice.directions_url" target="_blank" rel="noopener noreferrer">Open verified directions <ArrowRight :size="14" /></a>
        </div>
      </section>

      <section class="contact-services-section">
        <div class="contact-section-heading">
          <div><p class="contact-eyebrow"><span></span>FIND THE RIGHT SUPPORT</p><h2>How Can We Help You?</h2></div>
          <p>Start with the contact best suited to your question. If a number is not listed, use the directory to find an available person.</p>
        </div>
        <div class="contact-services-grid">
          <article v-for="(service, index) in helpServices" :key="service.title" class="contact-service-card">
            <span class="contact-service-index">0{{ index + 1 }}</span>
            <span class="contact-service-icon" :class="service.accent"><component :is="service.icon" :size="22" /></span>
            <div class="contact-service-copy"><h3>{{ service.title }}</h3><p>{{ service.description }}</p></div>
            <div class="contact-service-actions">
              <a :href="serviceContactHref(service.primaryContact)" :class="{ 'directory-action': serviceContactHref(service.primaryContact) === '#contact-directory' }">
                <Phone v-if="serviceContactHref(service.primaryContact) !== '#contact-directory'" :size="14" />
                <Search v-else :size="14" />{{ serviceContactLabel(service.primaryContact) }}
              </a>
              <a v-if="service.secondaryContact" href="#contact-directory">{{ service.secondaryContact === 'barangay_health_worker' ? 'Find a BHW' : `Find ${positionLabel(service.secondaryContact)}` }}</a>
            </div>
          </article>
        </div>
      </section>

      <section id="contact-directory" class="contact-directory-section">
        <div class="contact-section-heading">
          <div><p class="contact-eyebrow"><span></span>QUICK CONTACT LOOKUP</p><h2>Contact Directory</h2></div>
          <p>Search published officials and health personnel by name, position, or service area.</p>
        </div>
        <div class="contact-directory-filters">
          <label class="contact-search"><Search :size="18" /><input v-model="directorySearch" type="search" placeholder="Search by name, phone, or area" aria-label="Search contact directory"><button v-if="directorySearch" type="button" aria-label="Clear search" @click="directorySearch = ''"><X :size="15" /></button></label>
          <label class="contact-filter"><span>Position</span><select v-model="positionFilter" aria-label="Filter by position"><option value="all">All positions</option><option value="barangay_captain">Barangay Captain</option><option value="barangay_nurse">Barangay Nurse</option><option value="barangay_health_worker">Barangay Health Worker</option></select></label>
          <label class="contact-filter"><span>Assigned Purok / area</span><select v-model="serviceAreaFilter" aria-label="Filter by assigned Purok or service area"><option value="all">All service areas</option><option v-for="area in serviceAreas" :key="area" :value="area">{{ area }}</option></select></label>
          <button v-if="hasDirectoryFilters" class="contact-clear-filter" type="button" @click="clearDirectoryFilters"><X :size="14" />Clear filters</button>
        </div>
        <div v-if="filteredPeople.length" class="contact-directory-grid">
          <article v-for="person in filteredPeople" :key="person.id" class="contact-directory-card">
            <div class="contact-directory-avatar">
              <img v-if="personPhotoAvailable(person)" :src="person.image_url ?? ''" :alt="`Photo of ${person.full_name}`" @error="markPhotoError(person.id)">
              <div v-else class="photo-placeholder"><UserRound :size="25" /><span>{{ initials(person.full_name) }}</span></div>
            </div>
            <div class="contact-directory-details">
              <span class="contact-directory-role">{{ positionLabel(person.position) }}</span>
              <h3>{{ person.full_name }}</h3>
              <p v-if="person.service_area"><MapPin :size="14" />{{ person.service_area }}</p>
              <p><Phone :size="14" />{{ person.contact_number || 'Contact number not available' }}</p>
              <p v-if="person.email"><Mail :size="14" />{{ person.email }}</p>
            </div>
            <div class="contact-directory-actions">
              <a v-if="phoneHref(person.contact_number)" class="contact-directory-call" :href="phoneHref(person.contact_number)"><Phone :size="15" />Call</a>
              <a v-if="emailHref(person.email)" class="contact-directory-email" :href="emailHref(person.email)"><Mail :size="15" />Email</a>
              <span v-if="!phoneHref(person.contact_number) && !emailHref(person.email)" class="contact-directory-no-call">No contact method listed</span>
            </div>
          </article>
        </div>
        <div v-else class="contact-empty">
          <Search :size="26" /><strong>{{ hasDirectoryFilters ? 'No matching contacts' : 'No published contacts yet' }}</strong>
          <span>{{ hasDirectoryFilters ? 'Try another name, position, or service area.' : 'Verified contact information will be added to this directory when available.' }}</span>
          <button v-if="hasDirectoryFilters" class="contact-text-button" type="button" @click="clearDirectoryFilters">Clear search and filters</button>
        </div>
      </section>

      <section class="contact-emergency">
        <span class="contact-emergency-icon"><Activity :size="23" /></span>
        <div><p class="contact-eyebrow">PLEASE READ</p><h2>Important Health Reminder</h2><p>For medical emergencies, seek immediate assistance from the nearest appropriate healthcare facility or emergency service. This website is intended for community health information and contact assistance. It does not provide emergency medical services.</p></div>
        <span class="contact-emergency-note"><ShieldCheck :size="16" />No unverified emergency numbers are listed</span>
      </section>

      <section class="contact-closing">
        <div class="contact-closing-symbol"><Users :size="24" /></div>
        <div><p class="contact-eyebrow">YOUR COMMUNITY HEALTH TEAM</p><h2>Start with a conversation.</h2><p>Reach out to the published barangay health personnel or visit the office for verified, local support.</p></div>
        <a href="#contact-directory">Browse the directory <ArrowRight :size="16" /></a>
      </section>
    </template>

    <div v-if="personModalOpen && isAdministrator" class="contact-modal-backdrop" @click.self="closePersonEditor">
      <section class="contact-person-modal" role="dialog" aria-modal="true" aria-labelledby="contact-person-title">
        <header class="contact-modal-header">
          <div><p class="contact-eyebrow"><span></span>{{ previewMode ? 'DIRECTORY PREVIEW' : 'CONTACT MANAGEMENT' }}</p><h2 id="contact-person-title">{{ previewMode ? personForm.full_name || 'Contact preview' : editingPerson ? 'Edit contact profile' : 'Add contact profile' }}</h2></div>
          <button class="contact-icon-button" type="button" aria-label="Close contact editor" :disabled="saving" @click="closePersonEditor"><X :size="18" /></button>
        </header>
        <div v-if="previewMode" class="contact-person-preview">
          <div class="contact-preview-profile">
            <div v-if="photoPreviewUrl" class="contact-person-photo"><img :src="photoPreviewUrl" alt="Profile photo preview"></div>
            <div v-else class="contact-person-photo photo-placeholder"><UserRound :size="32" /><span>{{ initials(personForm.full_name) }}</span></div>
            <div><span class="contact-directory-role">{{ positionLabel(personForm.position) }}</span><h3>{{ personForm.full_name || 'Name not entered' }}</h3><p>{{ personForm.service_area || 'Service area not entered' }}</p></div>
          </div>
          <p><Phone :size="15" />{{ personForm.contact_number || 'No phone number' }}</p>
          <p><Mail :size="15" />{{ personForm.email || 'No email address' }}</p>
          <p><MapPin :size="15" />{{ personForm.office_location || 'No office location' }}</p>
          <p><Clock3 :size="15" />{{ personForm.consultation_schedule || personForm.office_hours || 'No schedule information' }}</p>
          <div class="contact-preview-warning"><ShieldCheck :size="16" />This preview is only visible to the administrator until the profile is published.</div>
        </div>
        <form v-else class="contact-person-form" @submit.prevent="savePerson">
          <div class="contact-form-grid">
            <label>Position<select v-model="personForm.position"><option value="barangay_captain">Barangay Captain</option><option value="barangay_nurse">Barangay Nurse</option><option value="barangay_health_worker">Barangay Health Worker</option></select></label>
            <label>Full name<input v-model.trim="personForm.full_name" maxlength="160" required></label>
            <label v-if="personForm.position === 'barangay_health_worker'">Assigned Purok / service area<input v-model.trim="personForm.service_area" maxlength="120" placeholder="Only enter a verified assignment"></label>
            <label>Contact number<input v-model.trim="personForm.contact_number" type="tel" maxlength="40" placeholder="Leave blank if unavailable"></label>
            <label>Email address<input v-model.trim="personForm.email" type="email" maxlength="254" placeholder="Leave blank if unavailable"></label>
            <label>Office / health center location<input v-model.trim="personForm.office_location" maxlength="240" placeholder="Verified location only"></label>
            <label v-if="personForm.position === 'barangay_nurse'">Verified health center directions URL<input v-model.trim="personForm.directions_url" type="url" placeholder="https://…"></label>
            <label>Office hours<input v-model.trim="personForm.office_hours" maxlength="240" placeholder="Leave blank if not confirmed"></label>
            <label v-if="personForm.position === 'barangay_nurse'">Consultation / service schedule<input v-model.trim="personForm.consultation_schedule" maxlength="240" placeholder="Leave blank if not confirmed"></label>
            <label>Display order<input v-model.number="personForm.display_order" type="number" min="0" max="999"></label>
            <div class="contact-photo-editor full">
              <div><b>Official profile photograph</b><small>Use the correct person’s photo only. JPG, PNG, or WebP · maximum 5 MB.</small></div>
              <div class="contact-photo-editor-row">
                <div v-if="photoPreviewUrl" class="contact-photo-preview"><img :src="photoPreviewUrl" alt="Contact photo preview"></div>
                <div v-else class="contact-photo-preview photo-placeholder"><UserRound :size="26" /><small>PHOTO<br>PLACEHOLDER</small></div>
                <label class="contact-upload-button"><Upload :size="15" />{{ photoPreviewUrl ? 'Replace photo' : 'Upload photo' }}<input type="file" accept="image/jpeg,image/png,image/webp" @change="handlePhotoSelect"></label>
                <button v-if="photoPreviewUrl" class="contact-text-button danger" type="button" @click="removeCurrentPhoto = true; selectedPhoto = null; releaseLocalPhoto()">Remove photo</button>
              </div>
            </div>
            <div class="contact-publication-options full">
              <label class="contact-check"><input v-model="personForm.is_active" type="checkbox"><span><b>Active profile</b><small>Inactive profiles are hidden from the contact directory.</small></span></label>
              <label class="contact-check"><input v-model="personForm.is_published" type="checkbox"><span><b>Publish contact details</b><small>Only active and published profiles are visible to visitors.</small></span></label>
            </div>
          </div>
          <p v-if="error" class="contact-feedback failure" role="alert"><Info :size="16" />{{ error }}</p>
          <footer class="contact-modal-actions">
            <button class="contact-outline-button" type="button" :disabled="saving" @click="previewMode = true"><Eye :size="15" />Preview</button>
            <span></span><button class="contact-outline-button" type="button" :disabled="saving" @click="closePersonEditor">Cancel</button>
            <button class="contact-primary-button" type="submit" :disabled="saving"><Check :size="15" />{{ saving ? 'Saving…' : 'Save profile' }}</button>
          </footer>
        </form>
        <footer v-if="previewMode" class="contact-modal-actions">
          <button class="contact-outline-button" type="button" @click="previewMode = false"><ArrowRight :size="15" />Back to editing</button>
          <span></span><button class="contact-primary-button" type="button" :disabled="saving" @click="savePerson"><Check :size="15" />{{ saving ? 'Saving…' : 'Save profile' }}</button>
        </footer>
      </section>
    </div>
  </main>
</template>

<style scoped>
.contact-page{--contact-maroon:#641f2e;--contact-red:#a92e3c;--contact-orange:#bd582f;--contact-ink:#30343b;--contact-copy:#59636d;--contact-line:#e8e0dd;display:grid;gap:26px;padding-bottom:30px;color:var(--contact-ink)}
.contact-page-standalone{width:min(1240px,100%);margin:0 auto;padding:32px 26px 64px}
.contact-page *{box-sizing:border-box}
.contact-page p{line-height:1.7}
.contact-page-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:20px}
.contact-page-heading h2{margin:0;color:#52212d;font-size:28px;letter-spacing:-.55px;line-height:1.2}
.contact-page-heading>div:first-child>p:last-child{max-width:760px;margin:9px 0 0;color:#58636d;font-size:13px;line-height:1.75}
.contact-eyebrow{display:flex;align-items:center;gap:8px;margin:0 0 8px;color:#8d3640;font-size:9px;font-weight:800;letter-spacing:1.25px;line-height:1.4;text-transform:uppercase}
.contact-eyebrow>span{width:7px;height:7px;border-radius:50%;background:#c66a42;box-shadow:0 0 0 4px rgba(198,106,66,.11)}
.contact-heading-actions{display:flex;flex:none;gap:8px}
.contact-primary-button,.contact-outline-button{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:40px;padding:9px 14px;border:1px solid transparent;border-radius:9px;font-size:11px;font-weight:700;text-decoration:none;transition:background .16s ease,border-color .16s ease,transform .16s ease}
.contact-primary-button{background:#812b3a;color:#fff;box-shadow:0 5px 13px rgba(117,36,52,.14)}
.contact-primary-button:hover{background:#6b2231;transform:translateY(-1px)}
.contact-outline-button{border-color:#e4d9d5;background:#fff;color:#5a343b}
.contact-outline-button:hover{border-color:#c99591;background:#fff8f6}
.contact-primary-button:disabled,.contact-outline-button:disabled{opacity:.55;cursor:not-allowed}
.contact-feedback{display:flex;align-items:flex-start;gap:8px;margin:0;padding:12px 14px;border-radius:10px;font-size:11px;line-height:1.6}
.contact-feedback svg{flex:none;margin-top:1px}
.contact-feedback.success{border:1px solid #d5e7d8;background:#f2faf3;color:#326440}
.contact-feedback.failure{border:1px solid #eed2cd;background:#fff5f3;color:#873338}
.contact-loading{display:flex;min-height:260px;align-items:center;justify-content:center;gap:11px;color:#626d76;font-size:13px}
.contact-spinner{width:21px;height:21px;border:2px solid #eadbd7;border-top-color:#8e303d;border-radius:50%;animation:contact-spin .8s linear infinite}
@keyframes contact-spin{to{transform:rotate(360deg)}}
.contact-hero{position:relative;display:grid;grid-template-columns:minmax(0,1.15fr) minmax(270px,.85fr);align-items:center;min-height:300px;overflow:hidden;padding:32px 38px;border:1px solid #6c293a;border-radius:19px;background:radial-gradient(circle at 79% 17%,rgba(246,151,92,.24),transparent 25%),linear-gradient(115deg,#5b1d2b,#8d2b39 63%,#a74937);color:#fff;box-shadow:0 15px 34px rgba(73,24,34,.13)}
.contact-hero-copy{position:relative;z-index:2;max-width:650px}
.contact-hero-kicker{display:inline-flex;align-items:center;gap:7px;color:#ffd2b6;font-size:9px;font-weight:800;letter-spacing:1.2px}
.contact-hero h1{margin:14px 0 10px;color:#fff;font-size:clamp(31px,3.8vw,44px);letter-spacing:-1px;line-height:1.13}
.contact-hero h1 em{color:#ffd0aa;font-style:normal}
.contact-hero-copy>p{max-width:590px;margin:0;color:#f5dcda;font-size:12px;line-height:1.8}
.contact-hero-link{display:inline-flex;align-items:center;gap:8px;margin-top:17px;color:#fff;font-size:11px;font-weight:700;text-decoration:none}
.contact-hero-link:hover{gap:12px}
.contact-hero-promise{display:flex;align-items:center;gap:8px;margin-top:17px;color:#f4d5d3;font-size:9px}
.contact-hero-promise svg{color:#ffd2ad}
.contact-hero-art{position:relative;display:grid;min-height:230px;place-items:center}
.contact-art-orbit{position:absolute;border:1px solid rgba(255,235,222,.27);border-radius:50%;transform:rotate(-25deg)}
.orbit-a{width:min(270px,95%);height:180px}
.orbit-b{width:min(205px,75%);height:140px}
.contact-art-center{position:relative;z-index:1;display:grid;width:112px;height:112px;place-items:center;border:1px solid rgba(255,255,255,.55);border-radius:34px;background:linear-gradient(145deg,rgba(255,255,255,.25),rgba(255,255,255,.1));color:#ffe0cc;box-shadow:0 15px 35px rgba(45,10,20,.2);transform:rotate(-7deg);backdrop-filter:blur(7px)}
.contact-art-node{position:absolute;z-index:2;display:grid;width:46px;height:46px;place-items:center;border:1px solid rgba(255,255,255,.58);border-radius:15px;background:#fff;color:#8b2f3d;box-shadow:0 9px 20px rgba(45,10,20,.15)}
.node-a{top:12%;right:13%}
.node-b{bottom:19%;left:10%}
.node-c{right:7%;bottom:15%;background:#fff1e8;color:#ad512e}
.contact-art-caption{position:absolute;top:17%;left:7%;display:flex;align-items:center;gap:8px;padding:8px 10px;border:1px solid rgba(255,255,255,.25);border-radius:9px;background:rgba(70,20,34,.6);color:#fff;font-size:8px}
.contact-art-caption span{width:7px;height:7px;border-radius:50%;background:#f6b17c}
.contact-section-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:24px}
.contact-section-heading h2,.contact-office-copy h2{margin:0;color:#49242e;font-size:23px;letter-spacing:-.4px;line-height:1.25}
.contact-section-heading>p{max-width:410px;margin:0;color:#626d76;font-size:11px;line-height:1.7}
.contact-personnel-section,.contact-services-section,.contact-directory-section{display:grid;gap:19px}
.contact-lead-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}
.contact-profile-card{overflow:hidden;border:1px solid #e8dfdc;border-radius:15px;background:#fff;box-shadow:0 8px 22px rgba(54,39,37,.045)}
.captain-card{border-top:3px solid #87313e}
.nurse-card{border-top:3px solid #bc653c}
.contact-profile-top{position:relative;display:flex;align-items:center;gap:14px;min-height:130px;padding:19px 21px;background:linear-gradient(110deg,#fff8f5,#fbf3f0)}
.nurse-top{background:linear-gradient(110deg,#fff8f2,#f8f2ed)}
.contact-person-photo{position:relative;display:grid;flex:none;width:86px;height:86px;place-items:center;overflow:hidden;border:3px solid #fff;border-radius:50%;background:#f2e4e0;color:#92343e;box-shadow:0 4px 13px rgba(65,34,32,.12)}
.contact-person-photo img{width:100%;height:100%;object-fit:cover}
.photo-placeholder{background:linear-gradient(145deg,#faeeea,#ead9d5);color:#84333d}
.photo-placeholder span{position:absolute;right:4px;bottom:2px;display:grid;min-width:24px;height:24px;place-items:center;padding:0 4px;border:2px solid white;border-radius:50%;background:#87313e;color:white;font-size:8px;font-weight:800}
.contact-role-label{display:inline-flex;align-items:center;gap:6px;padding:7px 9px;border:1px solid #ead8d4;border-radius:20px;background:#fff;color:#78323a;font-size:8px;font-weight:800;letter-spacing:.6px}
.health-label{border-color:#f0dfd1;color:#92532e}
.contact-profile-body{display:grid;align-content:start;gap:9px;padding:20px 21px 21px}
.contact-profile-kicker{margin:0;color:#8f4548;font-size:8px;font-weight:800;letter-spacing:.9px}
.contact-profile-body h3{margin:0;color:#342f33;font-size:19px;line-height:1.3}
.contact-profile-position{margin:0;color:#626c74;font-size:11px}
.contact-nurse-description{margin:1px 0 0;color:#58636b;font-size:10px;line-height:1.7}
.contact-profile-meta{display:grid;gap:8px;margin-top:4px}
.contact-profile-meta>span{display:flex;align-items:flex-start;gap:8px;color:#505d66;font-size:10px;line-height:1.5}
.contact-profile-meta svg{flex:none;margin-top:1px;color:#a14942}
.contact-profile-empty{margin:0;padding:9px 11px;border-radius:8px;background:#faf5f2;color:#69737a;font-size:9px;line-height:1.6}
.contact-profile-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:5px}
.contact-call-button,.contact-email-button,.contact-link-button{display:inline-flex;align-items:center;justify-content:center;gap:7px;min-height:35px;padding:8px 10px;border:1px solid transparent;border-radius:8px;font-size:9px;font-weight:700;text-decoration:none}
.contact-call-button{background:#832d3b;color:#fff}
.contact-call-button:hover{background:#69232f}
.contact-email-button{border-color:#e4d8d4;background:#fff;color:#653a41}
.contact-link-button{border-color:#eaded8;background:#fcf8f5;color:#71483e}
.contact-action-unavailable{display:inline-flex;align-items:center;gap:6px;color:#707a81;font-size:9px}
.contact-bhw-heading{display:flex;align-items:flex-end;justify-content:space-between;gap:15px;margin-top:7px}
.contact-bhw-heading h3{margin:0;color:#49242e;font-size:19px}
.contact-bhw-heading>span{color:#626d76;font-size:10px}
.contact-bhw-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:15px}
.contact-bhw-card{display:grid;grid-template-columns:63px minmax(0,1fr);align-items:center;gap:13px;padding:15px;border:1px solid #e8dfdc;border-radius:14px;background:#fff;box-shadow:0 6px 17px rgba(54,39,37,.04)}
.contact-bhw-photo{width:62px;height:62px;overflow:hidden;border:2px solid #fff;border-radius:50%;background:#f3e7e2;box-shadow:0 3px 9px rgba(65,34,32,.1)}
.contact-bhw-photo img{width:100%;height:100%;object-fit:cover}
.contact-bhw-photo .photo-placeholder{display:grid;width:100%;height:100%;place-content:center;justify-items:center;gap:0;border:0;border-radius:50%;box-shadow:none}
.contact-bhw-photo .photo-placeholder>svg{width:23px;height:23px}
.contact-bhw-photo .photo-placeholder span{right:0;bottom:0;min-width:20px;height:20px;font-size:7px}
.contact-bhw-copy{min-width:0}
.contact-bhw-copy .contact-profile-kicker{font-size:7px}
.contact-bhw-copy h4{overflow:hidden;margin:5px 0;color:#34383e;font-size:12px;text-overflow:ellipsis}
.contact-bhw-copy>p:last-child{margin:0;color:#626d76;font-size:9px}
.contact-bhw-footer{grid-column:1/-1;display:flex;align-items:center;justify-content:space-between;gap:8px;padding-top:10px;border-top:1px solid #f0e9e6}
.contact-bhw-footer>span{display:flex;align-items:center;gap:6px;min-width:0;color:#59646c;font-size:9px}
.contact-bhw-footer>span svg{flex:none;color:#a14942}
.contact-bhw-footer>a{display:inline-flex;align-items:center;gap:5px;padding:7px 9px;border-radius:7px;background:#832d3b;color:#fff;font-size:9px;font-weight:700;text-decoration:none}
.contact-bhw-footer .bhw-no-call{color:#7d858b;font-size:8px}
.contact-empty{display:grid;justify-items:center;gap:9px;padding:30px 20px;border:1px dashed #ded4d0;border-radius:13px;background:#fff;color:#68727a;text-align:center}
.contact-empty>svg{color:#9e4a42}
.contact-empty strong{color:#3f474d;font-size:12px}
.contact-empty>span{max-width:540px;font-size:10px;line-height:1.6}
.contact-bhw-empty{padding:27px}
.contact-office-section{display:grid;grid-template-columns:minmax(0,.95fr) minmax(0,1.05fr);gap:22px;padding:24px;border:1px solid #e8dfdc;border-radius:16px;background:linear-gradient(120deg,#fffaf7,#fff 60%);box-shadow:0 8px 22px rgba(54,39,37,.035)}
.contact-office-copy{display:grid;align-content:start;gap:11px}
.contact-office-copy h2{font-size:24px}
.contact-office-lead{margin:0;color:#5e6971;font-size:11px}
.contact-office-facts{display:grid;gap:11px;margin-top:4px}
.contact-office-facts>div{display:flex;align-items:flex-start;gap:10px}
.office-fact-icon{display:grid;flex:none;width:31px;height:31px;place-items:center;border-radius:9px;background:#f5e9e7;color:#913742}
.contact-office-facts>div>span:last-child{display:grid;gap:3px;padding-top:2px}
.contact-office-facts small{color:#8b5654;font-size:7px;font-weight:800;letter-spacing:.8px}
.contact-office-facts b{color:#46515a;font-size:10px;font-weight:600;line-height:1.6}
.contact-office-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:5px}
.contact-office-unpublished{margin:0;color:#767f85;font-size:9px;line-height:1.6}
.contact-office-map{position:relative;display:grid;min-height:285px;overflow:hidden;border:1px solid #e4dcd8;border-radius:12px;background:#f4f0ed}
.contact-office-map iframe{width:100%;height:100%;min-height:285px;border:0}
.contact-map-placeholder{display:grid;align-content:center;justify-items:center;gap:8px;min-height:285px;padding:24px;text-align:center;background:radial-gradient(circle at 20% 30%,rgba(201,105,66,.08),transparent 24%),linear-gradient(135deg,#f7f2ef,#efebe7)}
.contact-map-placeholder>span{display:grid;width:58px;height:58px;place-items:center;border:1px solid #ead9d2;border-radius:18px;background:#fff;color:#963c43}
.contact-map-placeholder b{color:#4b3b3d;font-size:12px}
.contact-map-placeholder p{max-width:260px;margin:0;color:#69737a;font-size:9px}
.contact-map-directions{position:absolute;right:10px;bottom:10px;display:inline-flex;align-items:center;gap:6px;padding:8px 10px;border-radius:8px;background:#fff;color:#772d39;box-shadow:0 3px 10px rgba(36,28,25,.15);font-size:9px;font-weight:700;text-decoration:none}
.contact-services-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}
.contact-service-card{display:grid;align-content:start;min-height:190px;padding:18px;border:1px solid #e8e0dd;border-radius:14px;background:#fff;box-shadow:0 6px 18px rgba(54,39,37,.04);transition:transform .18s ease,border-color .18s ease,box-shadow .18s ease}
.contact-service-card:hover{transform:translateY(-2px);border-color:#d6aaa2;box-shadow:0 11px 25px rgba(70,38,38,.08)}
.contact-service-icon{display:grid;width:43px;height:43px;place-items:center;border-radius:13px}
.contact-service-icon.rose{background:#f6e8e9;color:#92313f}
.contact-service-icon.orange{background:#fff0e4;color:#ad572f}
.contact-service-icon.blue{background:#ebf0f7;color:#53658f}
.contact-service-icon.green{background:#eaf1eb;color:#52785a}
.contact-service-icon.gold{background:#f6f0df;color:#92732b}
.contact-service-card h3{margin:14px 0 7px;color:#353b41;font-size:13px}
.contact-service-card>p{margin:0;color:#5c6770;font-size:10px;line-height:1.7}
.contact-service-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:auto;padding-top:14px}
.contact-service-actions>a{display:inline-flex;align-items:center;gap:6px;color:#85313d;font-size:9px;font-weight:700;text-decoration:none}
.contact-service-actions>a.directory-action{color:#6b6260}
.contact-directory-section{scroll-margin-top:22px}
.contact-directory-filters{display:grid;grid-template-columns:minmax(230px,1.3fr) minmax(150px,.8fr) minmax(170px,.9fr) auto;align-items:end;gap:10px;padding:14px;border:1px solid #e8e0dd;border-radius:13px;background:#fff;box-shadow:0 5px 16px rgba(54,39,37,.035)}
.contact-search{display:flex;align-items:center;gap:9px;min-height:43px;padding:0 11px;border:1px solid #ddd6d3;border-radius:9px;color:#8d3942}
.contact-search input{width:100%;height:41px;border:0;background:transparent;color:#343a40;font-size:11px;outline:none}
.contact-search>button{display:grid;flex:none;width:26px;height:26px;place-items:center;border:0;border-radius:7px;background:#f6efed;color:#76545a}
.contact-filter{display:grid;gap:5px;color:#59636b;font-size:9px;font-weight:700}
.contact-filter select{width:100%;height:43px;padding:0 9px;border:1px solid #ddd6d3;border-radius:9px;background:#fff;color:#41484e;font-size:10px}
.contact-clear-filter{display:inline-flex;align-items:center;justify-content:center;gap:5px;min-height:39px;padding:0 8px;border:0;background:transparent;color:#8d303b;font-size:9px;font-weight:700}
.contact-directory-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
.contact-directory-card{display:grid;grid-template-columns:58px minmax(0,1fr) auto;align-items:center;gap:12px;padding:14px;border:1px solid #e8e0dd;border-radius:12px;background:#fff;box-shadow:0 5px 15px rgba(54,39,37,.035)}
.contact-directory-avatar{width:56px;height:56px;overflow:hidden;border:2px solid #f2e7e3;border-radius:50%;background:#f4e8e5}
.contact-directory-avatar>img{width:100%;height:100%;object-fit:cover}
.contact-directory-avatar .photo-placeholder{display:grid;width:100%;height:100%;place-content:center;justify-items:center}
.contact-directory-avatar .photo-placeholder svg{width:21px;height:21px}
.contact-directory-avatar .photo-placeholder span{right:0;bottom:0;min-width:19px;height:19px;font-size:7px}
.contact-directory-details{min-width:0}
.contact-directory-role{color:#93414a;font-size:8px;font-weight:800;letter-spacing:.6px;text-transform:uppercase}
.contact-directory-details h3{overflow:hidden;margin:4px 0 5px;color:#34383e;font-size:12px;text-overflow:ellipsis;white-space:nowrap}
.contact-directory-details p{display:flex;align-items:flex-start;gap:5px;margin:3px 0 0;color:#59646c;font-size:9px;line-height:1.45}
.contact-directory-details p svg{flex:none;margin-top:1px;color:#a34a43}
.contact-directory-call{display:inline-flex;align-items:center;gap:6px;padding:8px 9px;border-radius:8px;background:#832d3b;color:#fff;font-size:9px;font-weight:700;text-decoration:none}
.contact-directory-no-call{max-width:84px;color:#777f85;font-size:8px;line-height:1.45;text-align:right}
.contact-emergency{display:grid;grid-template-columns:48px minmax(0,1fr) auto;align-items:start;gap:14px;padding:20px;border:1px solid #efd6c8;border-radius:14px;background:linear-gradient(110deg,#fff8f2,#fff)}
.contact-emergency-icon{display:grid;width:46px;height:46px;place-items:center;border-radius:14px;background:#ffede1;color:#aa4b31}
.contact-emergency .contact-eyebrow{margin-bottom:5px;color:#9a4a31}
.contact-emergency h2{margin:0;color:#51323a;font-size:16px}
.contact-emergency p:not(.contact-eyebrow){max-width:750px;margin:6px 0 0;color:#58636c;font-size:10px;line-height:1.7}
.contact-emergency-note{display:inline-flex;align-items:center;gap:6px;padding:8px 10px;border:1px solid #efddd2;border-radius:8px;background:#fff;color:#795346;font-size:8px;font-weight:700}
.contact-emergency-note svg{color:#a84936}
.contact-manager{display:grid;gap:14px}
.contact-manager-heading{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:19px 21px;border:1px solid #eadbd6;border-radius:13px;background:linear-gradient(105deg,#fff8f4,#fff)}
.contact-manager-heading h3{margin:3px 0;color:#39343a;font-size:17px}
.contact-manager-heading>div>p:last-child{margin:4px 0 0;color:#6b747b;font-size:10px}
.contact-manager-tabs{display:flex;gap:5px;padding:5px;border:1px solid #e8e0dd;border-radius:10px;background:#f7f4f2}
.contact-manager-tabs button{display:inline-flex;align-items:center;gap:7px;padding:9px 12px;border:0;border-radius:7px;background:transparent;color:#626d75;font-size:10px;font-weight:700}
.contact-manager-tabs button.active{background:#fff;color:#832d3b;box-shadow:0 2px 7px rgba(54,39,37,.08)}
.contact-manager-tabs button span{display:grid;min-width:19px;height:19px;place-items:center;padding:0 5px;border-radius:20px;background:#f4e9e6;color:#783c42;font-size:8px}
.contact-manager-panel,.contact-office-editor{overflow:hidden;border:1px solid #e8e0dd;border-radius:13px;background:#fff}
.contact-table-wrap{overflow:auto}
.contact-table{width:100%;border-collapse:collapse;min-width:760px}
.contact-table th{padding:11px 12px;background:#faf7f5;color:#69737b;font-size:8px;letter-spacing:.7px;text-align:left;text-transform:uppercase}
.contact-table td{padding:12px;border-top:1px solid #f0eae7;color:#505b63;font-size:9px;vertical-align:middle}
.contact-table td small{display:block;margin-top:4px;color:#727c83;font-size:8px}
.contact-table-person{display:flex;align-items:center;gap:8px}
.contact-table-person>span{display:grid;width:31px;height:31px;place-items:center;border-radius:50%;background:#f3e5e3;color:#87343e;font-size:8px;font-weight:800}
.contact-table-person b{color:#373e44;font-size:10px}
.contact-status{display:inline-flex;padding:5px 7px;border-radius:15px;background:#f1eeec;color:#6a6f72;font-size:8px;font-weight:700}
.contact-status.active{background:#e8f4e9;color:#397349}
.contact-table-actions{display:flex;align-items:center;gap:8px}
.contact-icon-button{display:grid;flex:none;width:31px;height:31px;place-items:center;border:1px solid #e5dcda;border-radius:8px;background:#fff;color:#727a80}
.contact-icon-button:hover{border-color:#d3aaa4;color:#862e3d}
.contact-icon-button:disabled{opacity:.5;cursor:not-allowed}
.contact-text-button{padding:6px 0;border:0;background:transparent;color:#8b333e;font-size:9px;font-weight:700}
.contact-text-button:disabled{opacity:.5;cursor:not-allowed}
.contact-text-button.danger{color:#a33737}
.contact-office-editor{display:grid;gap:18px;padding:20px}
.contact-office-editor-head{display:flex;align-items:center;justify-content:space-between;gap:12px;padding-bottom:13px;border-bottom:1px solid #eee8e5}
.contact-office-editor-head h4{margin:3px 0;color:#40383b;font-size:15px}
.contact-office-editor-head p:last-child{margin:4px 0 0;color:#68737b;font-size:10px}
.contact-office-editor-head>svg{color:#923742}
.contact-office-editor-head .contact-text-button{display:inline-flex;align-items:center;gap:6px;flex:none}
.contact-office-preview-details{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
.contact-office-preview-details>div{display:grid;gap:4px;padding:12px;border:1px solid #eee7e4;border-radius:8px;background:#fcfaf9}
.contact-office-preview-details small{color:#7a6a6d;font-size:8px;font-weight:700;letter-spacing:.6px}
.contact-office-preview-details b{overflow-wrap:anywhere;color:#47515a;font-size:10px;font-weight:600;line-height:1.55}
.contact-office-preview .contact-preview-warning{margin:0}
.contact-form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:13px}
.contact-form-grid>label{display:grid;gap:6px;color:#505b63;font-size:9px;font-weight:700}
.contact-form-grid .full{grid-column:1/-1}
.contact-form-grid input,.contact-form-grid select,.contact-form-grid textarea{width:100%;min-height:38px;padding:9px 10px;border:1px solid #ddd6d3;border-radius:8px;background:#fff;color:#343a40;font-size:10px;outline:none}
.contact-form-grid textarea{resize:vertical;line-height:1.6}
.contact-form-grid input:focus,.contact-form-grid select:focus,.contact-form-grid textarea:focus{border-color:#c27d73;box-shadow:0 0 0 3px rgba(150,53,64,.08)}
.contact-check{display:flex;align-items:flex-start;gap:9px;padding:11px;border:1px solid #e9e1de;border-radius:9px;background:#fcfaf9}
.contact-check input{margin-top:2px;accent-color:#87313e}
.contact-check span{display:grid;gap:4px}
.contact-check b{color:#485159;font-size:9px}
.contact-check small{color:#6f7a81;font-size:8px;line-height:1.55}
.contact-photo-editor{display:grid;gap:10px;padding:13px;border:1px solid #e8e0dd;border-radius:10px;background:#fcfaf9}
.contact-photo-editor>div:first-child{display:grid;gap:4px}
.contact-photo-editor>div:first-child b{color:#424c53;font-size:10px}
.contact-photo-editor>div:first-child small{color:#68747c;font-size:8px}
.contact-photo-editor-row{display:flex;align-items:center;flex-wrap:wrap;gap:10px}
.contact-photo-preview{display:grid;width:64px;height:64px;place-items:center;overflow:hidden;border:1px solid #e5d9d5;border-radius:50%;background:#f5e9e5}
.contact-photo-preview img{width:100%;height:100%;object-fit:cover}
.contact-photo-preview.photo-placeholder{display:grid;align-content:center;justify-items:center;gap:3px}
.contact-photo-preview.photo-placeholder>small{color:#79333b;font-size:6px;font-weight:800;letter-spacing:.5px;text-align:center}
.contact-upload-button{position:relative;display:inline-flex;align-items:center;gap:7px;min-height:35px;padding:8px 10px;overflow:hidden;border:1px solid #e2d7d4;border-radius:8px;background:#fff;color:#653a41;font-size:9px;font-weight:700}
.contact-upload-button input{position:absolute;width:1px;height:1px;opacity:0}
.contact-publication-options{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
.contact-modal-backdrop{position:fixed;z-index:90;inset:0;display:grid;place-items:center;padding:16px;background:rgba(26,28,32,.56);backdrop-filter:blur(3px)}
.contact-person-modal{display:flex;flex-direction:column;width:min(760px,100%);max-height:94vh;overflow:hidden;border:1px solid #e7ddd9;border-radius:15px;background:#fff;box-shadow:0 22px 65px rgba(17,24,29,.28)}
.contact-modal-header{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:16px 19px;border-bottom:1px solid #eee7e4}
.contact-modal-header h2{margin:3px 0;color:#3c3438;font-size:16px}
.contact-person-form,.contact-person-preview{display:grid;gap:16px;overflow:auto;padding:17px 19px}
.contact-modal-actions{display:flex;align-items:center;gap:8px;padding:12px 19px;border-top:1px solid #eee7e4;background:#fff}
.contact-modal-actions>span{flex:1}
.contact-person-preview{gap:11px}
.contact-preview-profile{display:flex;align-items:center;gap:13px;padding:14px;border:1px solid #ece3df;border-radius:11px;background:#fcf8f6}
.contact-preview-profile h3{margin:4px 0;color:#39353a;font-size:16px}
.contact-preview-profile p{margin:0;color:#626d75;font-size:10px}
.contact-person-preview>p{display:flex;align-items:center;gap:8px;margin:0;color:#56616a;font-size:10px}
.contact-person-preview>p svg{color:#973a43}
.contact-preview-warning{display:flex;align-items:center;gap:8px;margin-top:4px;padding:10px 12px;border-radius:8px;background:#f7efeb;color:#65463f;font-size:9px}
.contact-preview-warning svg{color:#507957}
.contact-page a:focus-visible,.contact-page button:focus-visible,.contact-page input:focus-visible,.contact-page select:focus-visible,.contact-page textarea:focus-visible{outline:3px solid rgba(145,48,62,.26);outline-offset:2px}

:global(:is(.app-shell, .public-site).dark-mode .contact-page){--contact-ink:#e6edf2;--contact-copy:#c3ccd4;--contact-line:#3b4752;color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-page-heading h2),
:global(:is(.app-shell, .public-site).dark-mode .contact-section-heading h2),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-copy h2),
:global(:is(.app-shell, .public-site).dark-mode .contact-bhw-heading h3){color:#f1e4e4}
:global(:is(.app-shell, .public-site).dark-mode .contact-page-heading>div:first-child>p:last-child),
:global(:is(.app-shell, .public-site).dark-mode .contact-section-heading>p),
:global(:is(.app-shell, .public-site).dark-mode .contact-bhw-heading>span){color:#c1cbd2}
:global(:is(.app-shell, .public-site).dark-mode .contact-hero){border-color:#563b42;background:radial-gradient(circle at 79% 17%,rgba(246,151,92,.13),transparent 25%),linear-gradient(115deg,#28252d,#332631 63%,#3b2b30)}
:global(:is(.app-shell, .public-site).dark-mode .contact-hero-copy>p){color:#d5c9cc}
:global(:is(.app-shell, .public-site).dark-mode .contact-hero h1 em),
:global(:is(.app-shell, .public-site).dark-mode .contact-hero-promise),
:global(:is(.app-shell, .public-site).dark-mode .contact-hero-link){color:#ffd0aa}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-card),
:global(:is(.app-shell, .public-site).dark-mode .contact-bhw-card),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-section),
:global(:is(.app-shell, .public-site).dark-mode .contact-service-card),
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-filters),
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-card),
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-panel),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-editor),
:global(:is(.app-shell, .public-site).dark-mode .contact-person-modal){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-top){background:linear-gradient(110deg,#30272d,#252b33)}
:global(:is(.app-shell, .public-site).dark-mode .nurse-top){background:linear-gradient(110deg,#302b2a,#252b33)}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-body h3),
:global(:is(.app-shell, .public-site).dark-mode .contact-service-card h3),
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-details h3),
:global(:is(.app-shell, .public-site).dark-mode .contact-table-person b),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-facts b){color:#e5ebf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-position),
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-meta>span),
:global(:is(.app-shell, .public-site).dark-mode .contact-nurse-description),
:global(:is(.app-shell, .public-site).dark-mode .contact-bhw-copy>p:last-child),
:global(:is(.app-shell, .public-site).dark-mode .contact-bhw-footer>span),
:global(:is(.app-shell, .public-site).dark-mode .contact-service-card>p),
:global(:is(.app-shell, .public-site).dark-mode .contact-service-copy>p),
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-details p),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-lead),
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-heading>div>p:last-child){color:#bdc8d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-empty),
:global(:is(.app-shell, .public-site).dark-mode .contact-empty){border-color:#43515e;background:#202b35;color:#c0c9d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-empty strong){color:#e1e8ed}
:global(:is(.app-shell, .public-site).dark-mode .contact-office-copy>p:not(.contact-eyebrow)),
:global(:is(.app-shell, .public-site).dark-mode .contact-emergency p:not(.contact-eyebrow)){color:#c0c9d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-office-facts small),
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-role){color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .contact-map-placeholder){background:linear-gradient(135deg,#27323b,#202b35)}
:global(:is(.app-shell, .public-site).dark-mode .contact-map-placeholder b){color:#e5ebf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-map-placeholder p){color:#bec8d0}
:global(:is(.app-shell, .public-site).dark-mode .contact-map-placeholder>span),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-facts .office-fact-icon){border-color:#43515e;background:#2c3540;color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .contact-office-actions .contact-link-button),
:global(:is(.app-shell, .public-site).dark-mode .contact-email-button){border-color:#43515e;background:#202b35;color:#e0c3bd}
:global(:is(.app-shell, .public-site).dark-mode .contact-emergency){border-color:#59463f;background:linear-gradient(110deg,#302924,#252b33)}
:global(:is(.app-shell, .public-site).dark-mode .contact-emergency h2){color:#f1d9d2}
:global(:is(.app-shell, .public-site).dark-mode .contact-emergency-note){border-color:#59463f;background:#342c2b;color:#e8d0c5}
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-heading),
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-tabs),
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-heading){border-color:#3a4651;background:#202b35}
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-heading h3),
:global(:is(.app-shell, .public-site).dark-mode .contact-office-editor-head h4),
:global(:is(.app-shell, .public-site).dark-mode .contact-modal-header h2){color:#e5ebf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-tabs button){color:#c0c9d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-manager-tabs button.active){background:#354450;color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .contact-table th){background:#202b35;color:#bec8d0}
:global(:is(.app-shell, .public-site).dark-mode .contact-table td),
:global(:is(.app-shell, .public-site).dark-mode .contact-table td small){border-color:#3a4651;color:#bac5cd}
:global(:is(.app-shell, .public-site).dark-mode .contact-table-person>span),
:global(:is(.app-shell, .public-site).dark-mode .contact-role-label){border-color:#4a3b3e;background:#302a31;color:#f0c3b4}
:global(:is(.app-shell, .public-site).dark-mode .contact-form-grid>label),
:global(:is(.app-shell, .public-site).dark-mode .contact-photo-editor>div:first-child b){color:#d6dfe5}
:global(:is(.app-shell, .public-site).dark-mode .contact-form-grid input),
:global(:is(.app-shell, .public-site).dark-mode .contact-form-grid select),
:global(:is(.app-shell, .public-site).dark-mode .contact-form-grid textarea){border-color:#43515e;background:#202c37;color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-check),
:global(:is(.app-shell, .public-site).dark-mode .contact-photo-editor){border-color:#3a4651;background:#202b35}
:global(:is(.app-shell, .public-site).dark-mode .contact-check b){color:#dfe6eb}
:global(:is(.app-shell, .public-site).dark-mode .contact-check small),
:global(:is(.app-shell, .public-site).dark-mode .contact-photo-editor>div:first-child small){color:#b4c0c9}
:global(:is(.app-shell, .public-site).dark-mode .contact-search),
:global(:is(.app-shell, .public-site).dark-mode .contact-filter select){border-color:#43515e;background:#202c37;color:#d9e1e7}
:global(:is(.app-shell, .public-site).dark-mode .contact-search input){color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-outline-button){border-color:#43515e;background:#202b35;color:#e2d3d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-modal-header),
:global(:is(.app-shell, .public-site).dark-mode .contact-modal-actions){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell, .public-site).dark-mode .contact-preview-profile){border-color:#3a4651;background:#202b35}
:global(:is(.app-shell, .public-site).dark-mode .contact-preview-profile h3){color:#e5ebf0}
:global(:is(.app-shell, .public-site).dark-mode .contact-preview-profile p),
:global(:is(.app-shell, .public-site).dark-mode .contact-person-preview>p){color:#bdc8d1}
:global(:is(.app-shell, .public-site).dark-mode .contact-preview-warning){background:#302b29;color:#e4cfc5}
:global(:is(.app-shell, .public-site).dark-mode .contact-link-button){border-color:#43515e;background:#202b35;color:#f0c4bc}
:global(:is(.app-shell, .public-site).dark-mode .contact-link-button:hover){border-color:#697c8f;background:#293643;color:#ffe0da}
:global(:is(.app-shell, .public-site).dark-mode .contact-profile-meta svg){color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-index){color:#e8a181}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon){border-color:#51434a;box-shadow:0 7px 16px rgba(0,0,0,.18)}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-actions>a){border-color:#48545f;background:#202b35;color:#f0c4bc}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-actions>a:hover){border-color:#8b5960;background:#30272d;color:#ffe0da}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-actions>a:focus-visible){outline-color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-actions>a.directory-action){border-color:#48545f;background:#27323b;color:#d0c4c1}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-actions>a.directory-action:hover){border-color:#8b5960;background:#30272d;color:#ffe0da}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon.rose){background:#382228;color:#f3a8ab}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon.orange){background:#3a2a20;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon.blue){background:#212c46;color:#a8c1f7}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon.green){background:#1e3528;color:#93e5ad}
:global(:is(.app-shell, .public-site).dark-mode .contact-service-icon.gold){background:#38311d;color:#f1ce6b}
:global(:is(.app-shell, .public-site).dark-mode .contact-directory-avatar){border-color:#43515e;background:#2a2329}
:global(:is(.app-shell, .public-site).dark-mode .contact-emergency-icon){background:#3a2622;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .contact-search input::placeholder){color:#8fa0b0}

@media(max-width:1050px){
  .contact-page{gap:22px}
  .contact-page-standalone{padding:28px 24px 56px}
  .contact-hero{grid-template-columns:minmax(0,1fr) minmax(230px,.7fr);padding:29px}
  .contact-section-heading{align-items:flex-start}
  .contact-section-heading>p{max-width:350px}
  .contact-bhw-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .contact-directory-filters{grid-template-columns:minmax(200px,1fr) repeat(2,minmax(150px,.8fr))}
  .contact-clear-filter{justify-self:start}
  .contact-services-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:760px){
  .contact-page-standalone{padding:24px 20px 48px}
  .contact-page-heading{align-items:flex-start;flex-direction:column}
  .contact-heading-actions{width:100%}
  .contact-hero{grid-template-columns:1fr;padding:27px 25px 20px}
  .contact-hero-art{min-height:205px}
  .contact-lead-grid{grid-template-columns:1fr}
  .contact-office-section{grid-template-columns:1fr}
  .contact-office-map,.contact-office-map iframe,.contact-map-placeholder{min-height:250px}
  .contact-directory-filters{grid-template-columns:1fr 1fr}
  .contact-search{grid-column:1/-1}
  .contact-directory-grid{grid-template-columns:1fr}
  .contact-emergency{grid-template-columns:45px minmax(0,1fr)}
  .contact-emergency-note{grid-column:2;justify-self:start}
  .contact-section-heading{flex-direction:column;gap:8px}
}
@media(max-width:520px){
  .contact-page{gap:19px}
  .contact-page-standalone{padding:18px 16px 40px}
  .contact-page-heading h2{font-size:24px}
  .contact-page-heading>div:first-child>p:last-child{font-size:11px}
  .contact-heading-actions{flex-wrap:wrap}
  .contact-hero{padding:23px 19px 17px;border-radius:15px}
  .contact-hero h1{font-size:33px}
  .contact-hero-copy>p{font-size:11px}
  .contact-hero-art{min-height:180px}
  .contact-art-center{width:90px;height:90px}
  .contact-art-node{width:39px;height:39px}
  .contact-profile-top{min-height:112px;padding:15px}
  .contact-profile-body{padding:16px}
  .contact-person-photo{width:72px;height:72px}
  .contact-profile-body h3{font-size:17px}
  .contact-bhw-grid,.contact-services-grid{grid-template-columns:1fr}
  .contact-bhw-card{grid-template-columns:58px minmax(0,1fr);padding:13px}
  .contact-bhw-photo{width:56px;height:56px}
  .contact-office-section{gap:17px;padding:17px}
  .contact-office-copy h2,.contact-section-heading h2{font-size:21px}
  .contact-office-map,.contact-office-map iframe,.contact-map-placeholder{min-height:220px}
  .contact-directory-filters{grid-template-columns:1fr}
  .contact-search{grid-column:auto}
  .contact-directory-card{grid-template-columns:48px minmax(0,1fr) auto;gap:9px;padding:11px}
  .contact-directory-avatar{width:46px;height:46px}
  .contact-directory-no-call{max-width:68px}
  .contact-emergency{grid-template-columns:38px minmax(0,1fr);gap:11px;padding:15px}
  .contact-emergency-icon{width:38px;height:38px}
  .contact-emergency h2{font-size:14px}
  .contact-manager-heading{align-items:flex-start;flex-direction:column}
  .contact-office-editor{padding:15px}
  .contact-office-preview-details{grid-template-columns:1fr}
  .contact-form-grid{grid-template-columns:1fr}
  .contact-form-grid .full{grid-column:auto}
  .contact-publication-options{grid-template-columns:1fr}
  .contact-modal-backdrop{padding:8px}
  .contact-person-modal{max-height:96vh}
  .contact-person-form,.contact-person-preview{padding:14px}
  .contact-modal-header,.contact-modal-actions{padding:11px 13px}
  .contact-modal-actions{flex-wrap:wrap}
  .contact-modal-actions>span{display:none}
}

.contact-page{gap:clamp(30px,5vw,58px);padding-bottom:50px}
.contact-page-heading h2{color:#51242e;font-size:clamp(30px,3vw,40px);letter-spacing:-1px}
.contact-page-heading>div:first-child>p:last-child{font-size:14px;line-height:1.8}
.contact-eyebrow{font-size:10px;letter-spacing:1.35px}
.contact-hero{grid-template-columns:minmax(0,1.08fr) minmax(320px,.92fr);min-height:430px;padding:clamp(30px,5vw,58px);border:1px solid #e6d5cd;border-radius:28px 28px 28px 7px;background:radial-gradient(circle at 85% 15%,rgba(231,173,104,.2),transparent 25%),linear-gradient(112deg,#fffdfa 0%,#fbf3ee 58%,#f2e6df 100%);color:#322e33;box-shadow:0 20px 48px rgba(62,41,38,.09)}
.contact-hero-kicker{color:#9e4b39;font-size:10px}
.contact-hero h1{max-width:620px;color:#4a2630;font-size:clamp(42px,5vw,64px);letter-spacing:-2.1px;line-height:1.04}
.contact-hero h1 em{color:#a84937}
.contact-hero-copy>p{color:#5d6269;font-size:14px;line-height:1.85}
.contact-hero-link{color:#832d3b;font-size:13px}
.contact-hero-location{display:flex;align-items:flex-start;gap:10px;margin-top:22px;padding-top:16px;border-top:1px solid #e7d8d1;color:#8f3940}
.contact-hero-location>span{display:grid;gap:3px}
.contact-hero-location b{color:#49373a;font-size:12px}
.contact-hero-location small{color:#667078;font-size:11px;line-height:1.55}
.contact-hero-promise{margin-top:13px;color:#6d6666;font-size:10px}
.contact-hero-promise svg{color:#9a7741}
.contact-hero-art{min-height:310px;border:1px solid rgba(255,255,255,.7);border-radius:48% 48% 42% 42%;background:radial-gradient(circle at 50% 48%,rgba(255,255,255,.92),rgba(255,255,255,.28) 48%,transparent 71%)}
.contact-art-orbit{border-color:rgba(116,56,59,.2)}
.orbit-a{width:min(330px,96%);height:235px}
.orbit-b{width:min(250px,73%);height:178px}
.contact-art-center{width:142px;height:142px;border:1px solid #fff;border-radius:42px;background:linear-gradient(145deg,#fff,#f8d7b6 55%,#e6a17d);color:#7b2939;box-shadow:0 25px 48px rgba(80,43,38,.2),inset 0 2px 3px #fff;transform:rotate(-8deg) perspective(500px) rotateY(-12deg)}
.contact-art-node{width:54px;height:54px;border-color:#fff;border-radius:18px;background:linear-gradient(145deg,#fff,#f7e9dd);color:#812f3d;box-shadow:0 15px 26px rgba(80,43,38,.15)}
.node-a{top:9%;right:13%}
.node-b{bottom:13%;left:10%}
.node-c{right:4%;bottom:16%;background:linear-gradient(145deg,#fff4df,#f0c983);color:#795b23}
.contact-art-caption{top:13%;left:0;border-color:#e4d7d0;background:rgba(255,255,255,.92);color:#58434a;box-shadow:0 8px 18px rgba(80,43,38,.08);font-size:9px}
.contact-art-caption span{background:#bd7348}
.contact-section-heading h2,.contact-office-copy h2{font-size:clamp(24px,2.4vw,32px);letter-spacing:-.7px}
.contact-section-heading>p{font-size:12px;line-height:1.75}
.contact-personnel-section,.contact-services-section,.contact-directory-section{gap:22px}
.contact-lead-grid{gap:17px}
.contact-profile-card{display:grid;grid-template-columns:minmax(125px,.68fr) minmax(0,1.32fr);min-width:0;border:1px solid #e7ded9;border-radius:22px 22px 22px 7px;box-shadow:0 16px 34px rgba(54,39,37,.07);transition:transform .2s ease,box-shadow .2s ease}
.contact-profile-card:hover{transform:translateY(-3px);box-shadow:0 21px 42px rgba(54,39,37,.11)}
.captain-card{border-top:3px solid #87313e}
.nurse-card{border-top:3px solid #bd7047}
.contact-profile-top,.nurse-top{display:grid;align-content:space-between;justify-items:start;gap:16px;min-height:100%;padding:20px;background:linear-gradient(155deg,#f9eeea,#f2e1dc)}
.nurse-top{background:linear-gradient(155deg,#fbf2e8,#efe6d9)}
.contact-person-photo{width:clamp(88px,9vw,132px);height:clamp(112px,12vw,164px);border:3px solid rgba(255,255,255,.9);border-radius:26px 26px 26px 7px;box-shadow:0 12px 25px rgba(65,34,32,.16)}
.photo-placeholder{background:linear-gradient(145deg,#fff8f2,#e9d8d4);color:#84333d}
.contact-role-label{padding:7px 9px;border-radius:8px;font-size:8px}
.contact-profile-body{gap:11px;padding:23px}
.contact-profile-kicker{font-size:9px}
.contact-profile-body h3{font-size:clamp(18px,1.6vw,23px);letter-spacing:-.4px}
.contact-profile-position{font-size:12px}
.contact-nurse-description{font-size:11px;line-height:1.75}
.contact-profile-meta{gap:9px;margin-top:7px}
.contact-profile-meta>span{font-size:11px}
.contact-profile-meta svg{color:#a54c3f}
.contact-profile-actions{gap:7px;margin-top:9px}
.contact-call-button,.contact-email-button,.contact-link-button{min-height:38px;padding:9px 11px;border-radius:9px;font-size:10px}
.contact-bhw-heading{margin-top:15px;padding-bottom:13px;border-bottom:1px solid #e7ded9}
.contact-bhw-heading h3{font-size:22px;letter-spacing:-.4px}
.contact-bhw-heading>span{font-size:11px}
.contact-bhw-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:0 24px;border-top:1px solid #e7ded9}
.contact-bhw-card{grid-template-columns:66px minmax(0,1fr);grid-template-rows:auto auto;gap:9px 14px;padding:18px 8px;border:0;border-bottom:1px solid #e7ded9;border-radius:0;background:transparent;box-shadow:none}
.contact-bhw-photo{grid-column:1;grid-row:1 / span 2;width:64px;height:76px;border:2px solid #fff;border-radius:19px 19px 19px 5px;background:#f0e2dc;box-shadow:0 8px 18px rgba(65,34,32,.1)}
.contact-bhw-copy{grid-column:2;grid-row:1}
.contact-bhw-copy .contact-profile-kicker{font-size:8px}
.contact-bhw-copy h4{margin:4px 0;font-size:14px}
.contact-bhw-copy>p:last-child{font-size:10px}
.contact-bhw-footer{grid-column:2;grid-row:2;align-items:center;padding-top:8px}
.contact-bhw-footer>span{font-size:10px}
.contact-bhw-footer>div{display:flex;flex-wrap:wrap;gap:7px}
.contact-bhw-footer>a{padding:7px 9px;border-radius:8px}
.contact-office-section{grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:clamp(20px,4vw,44px);padding:clamp(22px,4vw,42px);border:0;border-radius:26px 26px 26px 7px;background:linear-gradient(118deg,#f5efea,#fcf8f4 58%,#eee5df);box-shadow:0 15px 35px rgba(54,39,37,.06)}
.contact-office-copy{align-content:center;gap:15px}
.contact-office-copy h2{color:#4b2730}
.contact-office-lead{font-size:12px;line-height:1.75}
.contact-office-facts{gap:13px;margin-top:7px}
.office-fact-icon{width:38px;height:38px;border-radius:12px;background:#fff;color:#8d3640;box-shadow:0 6px 15px rgba(77,42,38,.08)}
.contact-office-facts small{font-size:8px}
.contact-office-facts b{font-size:11px}
.contact-office-map{min-height:340px;border:7px solid #fff;border-radius:34px 34px 34px 8px;background:#ede7e2;box-shadow:0 18px 35px rgba(54,39,37,.13);transform:rotate(1deg)}
.contact-office-map iframe{min-height:340px}
.contact-map-placeholder{min-height:340px;background:radial-gradient(circle at 20% 30%,rgba(201,105,66,.14),transparent 24%),linear-gradient(135deg,#f7f2ef,#e7ddd6)}
.contact-map-placeholder>span{width:68px;height:68px;border-radius:22px;background:#fff;color:#963c43;box-shadow:0 12px 25px rgba(67,38,34,.1)}
.contact-map-placeholder b{font-size:14px}
.contact-map-placeholder p{font-size:11px}
.contact-map-directions{right:16px;bottom:16px;padding:10px 12px;border:1px solid #eee2db;border-radius:10px;font-size:10px}
.contact-services-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:0 28px;border-top:1px solid #e7ded9}
.contact-service-card{position:relative;display:grid;grid-template-columns:38px 48px minmax(0,1fr);grid-template-rows:auto auto;align-items:start;gap:8px 13px;min-height:142px;padding:22px 10px 18px;border:0;border-bottom:1px solid #e7ded9;border-radius:0;background:transparent;box-shadow:none;transition:background .18s ease}
.contact-service-card:hover{transform:none;border-color:#e7ded9;background:#fff9f6;box-shadow:none}
.contact-service-index{grid-column:1;grid-row:1;align-self:start;padding-top:5px;color:#aa6a52;font-size:11px;font-weight:800;letter-spacing:1px}
.contact-service-icon{grid-column:2;grid-row:1;width:46px;height:46px;border:1px solid #eadbd3;border-radius:15px;background:#fff;color:#8f3540;box-shadow:0 8px 17px rgba(69,35,34,.07)}
.contact-service-icon.orange{color:#a7582e}
.contact-service-icon.blue{color:#566a93}
.contact-service-icon.green{color:#477255}
.contact-service-icon.gold{color:#91732c}
.contact-service-copy{grid-column:3;grid-row:1;min-width:0}
.contact-service-card h3{margin:0 0 5px;font-size:14px}
.contact-service-card>p,.contact-service-copy>p{margin:0;color:#5c6770;font-size:10px;line-height:1.7}
.contact-service-actions{grid-column:3;grid-row:2;display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin:0;padding:0}
.contact-service-actions>a{display:inline-flex;min-height:34px;align-items:center;gap:6px;padding:6px 10px;border:1px solid #eadbd7;border-radius:999px;background:#fff;color:#85313d;font-size:10px;font-weight:700;line-height:1.2;text-decoration:none;transition:background .16s ease,border-color .16s ease,color .16s ease}
.contact-service-actions>a:hover{border-color:#d6aaa2;background:#fff5f1;color:#702635}
.contact-service-actions>a:focus-visible{outline:2px solid #9a4650;outline-offset:2px}
.contact-service-actions>a.directory-action{border-color:#e9e4e1;background:#f8f6f4;color:#665d5a}
.contact-service-actions>a.directory-action:hover{border-color:#d6aaa2;background:#fff5f1;color:#702635}
.contact-directory-filters{grid-template-columns:minmax(240px,1.3fr) minmax(160px,.8fr) minmax(180px,.9fr) auto;padding:16px;border:1px solid #e7ded9;border-radius:16px;background:linear-gradient(110deg,#fff,#fbf7f4);box-shadow:0 10px 25px rgba(54,39,37,.05)}
.contact-search,.contact-filter select{min-height:47px;border-color:#ddd2cd;border-radius:10px}
.contact-search input,.contact-filter select{font-size:12px}
.contact-directory-grid{grid-template-columns:1fr;gap:0;border-top:1px solid #e7ded9}
.contact-directory-card{grid-template-columns:66px minmax(0,1fr) auto;gap:16px;padding:17px 8px;border:0;border-bottom:1px solid #e7ded9;border-radius:0;background:transparent;box-shadow:none}
.contact-directory-avatar{width:62px;height:72px;border:0;border-radius:17px 17px 17px 5px;background:#f1e4df}
.contact-directory-details h3{font-size:14px}
.contact-directory-details p{font-size:10px}
.contact-directory-actions{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:7px}
.contact-directory-call,.contact-directory-email{display:inline-flex;align-items:center;gap:6px;padding:9px 11px;border-radius:9px;background:#812b3a;color:#fff;font-size:10px;font-weight:700;text-decoration:none}
.contact-directory-email{border:1px solid #e4d8d4;background:#fff;color:#653a41}
.contact-directory-call:hover{background:#69232f}
.contact-directory-email:hover{border-color:#c99591;background:#fff8f6}
.contact-emergency{grid-template-columns:48px minmax(0,1fr) auto;gap:17px;padding:22px 25px;border:1px solid #ead4ca;border-radius:18px;background:linear-gradient(110deg,#fff8f2,#fff)}
.contact-emergency-icon{width:48px;height:48px;border-radius:15px;background:#ffede1}
.contact-emergency h2{font-size:18px}
.contact-emergency p:not(.contact-eyebrow){font-size:11px;line-height:1.8}
.contact-closing{display:grid;grid-template-columns:54px minmax(0,1fr) auto;align-items:center;gap:18px;padding:27px 30px;border:1px solid #5b2635;border-radius:21px 21px 21px 6px;background:radial-gradient(circle at 100% 0,rgba(233,153,95,.19),transparent 33%),linear-gradient(112deg,#4c1b2a,#782a39 66%,#8d3940);box-shadow:0 17px 38px rgba(65,20,34,.16)}
.contact-closing-symbol{display:grid;width:52px;height:52px;place-items:center;border:1px solid rgba(255,255,255,.24);border-radius:17px;background:rgba(255,255,255,.1);color:#ffd0a5;transform:rotate(-6deg)}
.contact-closing .contact-eyebrow{margin:0 0 4px;color:#ffca9b}
.contact-closing h2{margin:0;color:#fff5ee;font-size:22px;letter-spacing:-.5px}
.contact-closing>div:nth-child(2)>p:last-child{margin:5px 0 0;color:#efd8d4;font-size:11px;line-height:1.65}
.contact-closing>a{display:inline-flex;align-items:center;justify-content:center;gap:8px;padding:12px 15px;border:1px solid rgba(255,255,255,.34);border-radius:10px;background:#fff8ef;color:#6d2535;font-size:11px;font-weight:700;text-decoration:none;transition:transform .18s ease,background .18s ease}
.contact-closing>a:hover{transform:translateY(-2px);background:#fff}
:global(.public-site.dark-mode .contact-hero){border-color:#3a4651;background:radial-gradient(circle at 85% 15%,rgba(231,173,104,.1),transparent 25%),linear-gradient(112deg,#202b35,#18232d 58%,#252930);color:#e5ebf2}
:global(.app-shell.dark-mode .contact-hero){border-color:#3a4651;background:radial-gradient(circle at 85% 15%,rgba(231,173,104,.1),transparent 25%),linear-gradient(112deg,#202b35,#18232d 58%,#252930);color:#e5ebf2}
:global(:is(.app-shell,.public-site).dark-mode .contact-hero h1),:global(:is(.app-shell,.public-site).dark-mode .contact-hero-location b){color:#f1e4e4}
:global(:is(.app-shell,.public-site).dark-mode .contact-hero-copy>p),:global(:is(.app-shell,.public-site).dark-mode .contact-hero-location small),:global(:is(.app-shell,.public-site).dark-mode .contact-hero-promise){color:#c3ccd4}
:global(:is(.app-shell,.public-site).dark-mode .contact-hero-location){border-color:#3a4651;color:#f0a2a3}
:global(:is(.app-shell,.public-site).dark-mode .contact-hero-art){border-color:#3a4651;background:radial-gradient(circle at 50% 48%,rgba(255,255,255,.12),rgba(255,255,255,.03) 48%,transparent 71%)}
:global(:is(.app-shell,.public-site).dark-mode .contact-profile-top),:global(:is(.app-shell,.public-site).dark-mode .nurse-top){background:linear-gradient(155deg,#30272d,#252b33)}
:global(:is(.app-shell,.public-site).dark-mode .contact-bhw-grid),:global(:is(.app-shell,.public-site).dark-mode .contact-bhw-card),:global(:is(.app-shell,.public-site).dark-mode .contact-directory-grid),:global(:is(.app-shell,.public-site).dark-mode .contact-directory-card),:global(:is(.app-shell,.public-site).dark-mode .contact-services-grid),:global(:is(.app-shell,.public-site).dark-mode .contact-service-card){border-color:#3a4651}
:global(:is(.app-shell,.public-site).dark-mode .contact-service-card:hover){background:#202b35}
:global(:is(.app-shell,.public-site).dark-mode .contact-directory-email){border-color:#43515e;background:#202b35;color:#e0c3bd}
:global(:is(.app-shell,.public-site).dark-mode .contact-directory-email:hover){background:#293643;color:#ffe0da}
:global(:is(.app-shell,.public-site).dark-mode .contact-office-section){background:linear-gradient(118deg,#202b35,#18232d 58%,#242930)}
:global(:is(.app-shell,.public-site).dark-mode .contact-office-copy h2){color:#f1e4e4}
:global(:is(.app-shell,.public-site).dark-mode .contact-closing){border-color:#3a4651;background:radial-gradient(circle at 100% 0,rgba(233,153,95,.1),transparent 33%),linear-gradient(112deg,#20232c,#322630)}
@media(max-width:1050px){
  .contact-profile-card{grid-template-columns:minmax(112px,.6fr) minmax(0,1.4fr)}
  .contact-profile-top{padding:17px}
  .contact-directory-filters{grid-template-columns:minmax(210px,1fr) repeat(2,minmax(150px,.8fr))}
}
@media(max-width:760px){
  .contact-hero{grid-template-columns:1fr;padding:32px}
  .contact-hero-art{min-height:270px}
  .contact-profile-card{grid-template-columns:125px minmax(0,1fr)}
  .contact-bhw-grid,.contact-services-grid{grid-template-columns:1fr}
  .contact-office-section{grid-template-columns:1fr}
  .contact-directory-filters{grid-template-columns:1fr 1fr}
  .contact-directory-card{grid-template-columns:60px minmax(0,1fr) auto}
  .contact-closing{grid-template-columns:48px minmax(0,1fr)}
  .contact-closing>a{grid-column:2;justify-self:start}
}
@media(max-width:540px){
  .contact-page{gap:30px}
  .contact-page-heading h2{font-size:29px}
  .contact-hero{padding:25px 21px 18px;border-radius:22px 22px 22px 6px}
  .contact-hero h1{font-size:clamp(36px,10vw,48px);letter-spacing:-1.5px}
  .contact-hero-copy>p{font-size:12px}
  .contact-hero-art{min-height:220px}
  .contact-art-center{width:110px;height:110px}
  .contact-art-node{width:45px;height:45px}
  .contact-art-caption{font-size:8px}
  .contact-profile-card{grid-template-columns:1fr}
  .contact-profile-top,.nurse-top{grid-template-columns:90px minmax(0,1fr);align-items:center;min-height:0;padding:15px}
  .contact-person-photo{grid-row:1;width:82px;height:96px;border-radius:20px 20px 20px 6px}
  .contact-role-label{grid-column:2;grid-row:1;justify-self:start}
  .contact-profile-body{padding:18px}
  .contact-bhw-card{grid-template-columns:58px minmax(0,1fr);padding:15px 4px}
  .contact-bhw-photo{width:55px;height:66px}
  .contact-bhw-footer{align-items:flex-start;flex-direction:column;gap:9px}
  .contact-office-section{gap:20px;padding:20px 16px}
  .contact-office-map,.contact-office-map iframe,.contact-map-placeholder{min-height:240px}
  .contact-services-grid{grid-template-columns:1fr}
  .contact-service-card{grid-template-columns:30px 42px minmax(0,1fr);gap:8px 10px;padding:17px 3px}
  .contact-service-icon{width:40px;height:40px}
  .contact-service-copy{grid-column:3}
  .contact-directory-filters{grid-template-columns:1fr}
  .contact-search{grid-column:auto}
  .contact-directory-card{grid-template-columns:50px minmax(0,1fr);gap:11px;padding:15px 4px}
  .contact-directory-avatar{width:48px;height:58px}
  .contact-directory-actions{grid-column:2;justify-content:flex-start}
  .contact-emergency{grid-template-columns:40px minmax(0,1fr);gap:11px;padding:16px}
  .contact-emergency-icon{width:40px;height:40px}
  .contact-emergency-note{grid-column:2;justify-self:start}
  .contact-closing{grid-template-columns:42px minmax(0,1fr);gap:12px;padding:20px}
  .contact-closing-symbol{width:40px;height:40px}
  .contact-closing h2{font-size:19px}
  .contact-closing>a{grid-column:1/-1}
}
@media(prefers-reduced-motion:reduce){
  .contact-page *,.contact-page *:before,.contact-page *:after{scroll-behavior:auto!important;transition:none!important;animation:none!important}
}
</style>
