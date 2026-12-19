<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import {
  Ban, Check, ChevronLeft, ChevronRight, KeyRound, MapPin, Pencil, Plus, RefreshCw,
  Search, Send, UserRound, Users, X,
} from 'lucide-vue-next'
import {
  createManagedUser, listGeographicAreas, listManagedUsers, removeUserAvatar,
  resendUserInvitation, sendUserPasswordReset, systemRoles, updateManagedUser,
  uploadUserAvatar,
  type AccountStatus, type GeographicArea, type ManagedUser, type SystemRole, type UserListResult,
} from '../services/adminUsers'

const roleLabels: Record<SystemRole, string> = {
  administrator: 'Administrator',
  health_officer: 'Health Officer',
  barangay_nurse: 'Barangay Nurse',
  barangay_health_worker: 'Barangay Health Worker',
  viewer: 'Viewer',
}
const statusLabels: Record<AccountStatus, string> = { pending: 'Pending', active: 'Active', inactive: 'Inactive' }
const areas = ref<GeographicArea[]>([])
const result = ref<UserListResult | null>(null)
const users = computed(() => result.value?.users ?? [])
const loading = ref(false)
const loadError = ref('')
const notice = ref('')
const search = ref('')
const roleFilter = ref('all')
const statusFilter = ref('all')
const areaFilter = ref('all')
const sort = ref('name')
const direction = ref<'asc' | 'desc'>('asc')
const page = ref(1)
const pageSize = ref(10)
const modalOpen = ref(false)
const saving = ref(false)
const editing = ref<ManagedUser | null>(null)
const photo = ref<File | null>(null)
const photoPreview = ref('')
const photoInput = ref<HTMLInputElement | null>(null)
const actionUserId = ref('')

const form = reactive({
  fullName: '',
  email: '',
  phone: '',
  department: '',
  position: '',
  role: 'barangay_health_worker' as SystemRole,
  accountStatus: 'pending' as AccountStatus,
  areaIds: [] as number[],
})

const pageCount = computed(() => Math.max(1, Math.ceil((result.value?.total ?? 0) / pageSize.value)))
const stats = computed(() => result.value?.stats ?? null)
const canAssignAreas = computed(() => ['barangay_health_worker', 'barangay_nurse'].includes(form.role))
const roleOptions = systemRoles.map(role => ({ value: role, label: roleLabels[role] }))

async function loadAreas() {
  try {
    areas.value = await listGeographicAreas()
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : 'Could not load approved geographic zones.'
  }
}

async function loadUsers() {
  loading.value = true
  loadError.value = ''
  try {
    result.value = await listManagedUsers({
      page: page.value,
      pageSize: pageSize.value,
      search: search.value,
      role: roleFilter.value,
      status: statusFilter.value,
      areaId: areaFilter.value,
      sort: sort.value,
      direction: direction.value,
    })
    if (page.value > pageCount.value) page.value = pageCount.value
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : 'Could not load user records.'
  } finally {
    loading.value = false
  }
}

let searchTimer: ReturnType<typeof setTimeout> | undefined
watch([search, roleFilter, statusFilter, areaFilter, sort, direction, pageSize], () => {
  page.value = 1
  clearTimeout(searchTimer)
  searchTimer = setTimeout(() => { void loadUsers() }, 250)
})
watch(page, () => { void loadUsers() })
watch(() => form.role, role => {
  if (!['barangay_health_worker', 'barangay_nurse'].includes(role)) form.areaIds = []
})
onMounted(() => {
  void loadAreas()
  void loadUsers()
})
onBeforeUnmount(() => {
  clearTimeout(searchTimer)
  if (photoPreview.value.startsWith('blob:')) URL.revokeObjectURL(photoPreview.value)
})

function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map(part => part[0]?.toUpperCase()).join('') || 'U'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { fullName: '', email: '', phone: '', department: '', position: '', role: 'barangay_health_worker', accountStatus: 'pending', areaIds: [] })
  photo.value = null
  photoPreview.value = ''
  modalOpen.value = true
}

function openEdit(user: ManagedUser) {
  editing.value = user
  Object.assign(form, {
    fullName: user.full_name,
    email: user.email ?? '',
    phone: user.phone ?? '',
    department: user.department ?? '',
    position: user.position ?? '',
    role: user.role,
    accountStatus: user.account_status,
    areaIds: ['barangay_health_worker', 'barangay_nurse'].includes(user.role) ? user.areas.map(area => area.id) : [],
  })
  photo.value = null
  photoPreview.value = user.avatar_url ?? ''
  modalOpen.value = true
}

function choosePhoto(event: Event) {
  const file = (event.target as HTMLInputElement).files?.[0] ?? null
  photo.value = file
  if (photoPreview.value.startsWith('blob:')) URL.revokeObjectURL(photoPreview.value)
  photoPreview.value = file ? URL.createObjectURL(file) : editing.value?.avatar_url ?? ''
}

function closeModal() {
  if (photoPreview.value.startsWith('blob:')) URL.revokeObjectURL(photoPreview.value)
  modalOpen.value = false
}

function validateForm() {
  if (!form.fullName.trim()) return 'Enter the staff member’s full name.'
  if (!editing.value && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(form.email.trim())) return 'Enter a valid email address.'
  if (form.role === 'barangay_health_worker' && form.accountStatus !== 'inactive' && form.areaIds.length === 0) return 'Assign at least one approved geographic zone to this Barangay Health Worker.'
  if (photo.value && (!['image/jpeg', 'image/png', 'image/webp'].includes(photo.value.type) || photo.value.size > 2 * 1024 * 1024)) return 'Choose a JPEG, PNG, or WebP image no larger than 2 MB.'
  return ''
}

async function saveUser() {
  notice.value = ''
  loadError.value = validateForm()
  if (loadError.value) return
  saving.value = true
  let uploadedPath: string | null = null
  try {
    if (editing.value) {
      const previousAvatarPath = editing.value.avatar_path
      if (photo.value) uploadedPath = await uploadUserAvatar(editing.value.id, photo.value)
      try {
        await updateManagedUser({
          userId: editing.value.id,
          fullName: form.fullName.trim(),
          phone: form.phone.trim(),
          department: form.department.trim(),
          position: form.position.trim(),
          role: form.role,
          accountStatus: form.accountStatus,
          areaIds: form.areaIds,
          avatarPath: uploadedPath ?? previousAvatarPath,
        })
      } catch (error) {
        let detail = error instanceof Error ? error.message : 'Account update failed.'
        if (uploadedPath) {
          try {
            await removeUserAvatar(uploadedPath)
          } catch (cleanupError) {
            detail += ` Uploaded image cleanup failed: ${cleanupError instanceof Error ? cleanupError.message : 'unknown error'}`
          }
        }
        throw new Error(detail)
      }
      if (uploadedPath && previousAvatarPath?.startsWith(`${editing.value.id}/`)) {
        try {
          await removeUserAvatar(previousAvatarPath)
        } catch (error) {
          notice.value = error instanceof Error ? `Account saved, but old picture cleanup failed: ${error.message}` : 'Account saved, but the old picture could not be removed.'
        }
      }
      if (!notice.value) notice.value = 'Account details saved.'
    } else {
      const created = await createManagedUser({
        fullName: form.fullName.trim(),
        email: form.email.trim(),
        phone: form.phone.trim(),
        department: form.department.trim(),
        position: form.position.trim(),
        role: form.role,
        accountStatus: 'pending',
        areaIds: form.areaIds,
      })
      notice.value = created.message
      if (photo.value) {
        try {
          uploadedPath = await uploadUserAvatar(created.userId, photo.value)
          await updateManagedUser({
            userId: created.userId,
            fullName: form.fullName.trim(),
            phone: form.phone.trim(),
            department: form.department.trim(),
            position: form.position.trim(),
            role: form.role,
            accountStatus: 'pending',
            areaIds: form.areaIds,
            avatarPath: uploadedPath,
          })
        } catch (error) {
          let detail = error instanceof Error ? error.message : 'unknown error'
          if (uploadedPath) {
            try {
              await removeUserAvatar(uploadedPath)
            } catch (cleanupError) {
              detail += ` Image cleanup also failed: ${cleanupError instanceof Error ? cleanupError.message : 'unknown error'}`
            }
          }
          notice.value += ` The invitation was sent, but the profile picture could not be saved: ${detail}`
        }
      }
    }
    closeModal()
    await loadUsers()
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : 'Could not save this account.'
  } finally {
    saving.value = false
  }
}

async function refresh() {
  notice.value = ''
  await loadUsers()
}

async function accountAction(user: ManagedUser, action: 'activate' | 'deactivate' | 'resend' | 'reset') {
  const messages = {
    activate: `Activate ${user.full_name}? This grants access according to their assigned role and geographic zones.`,
    deactivate: `Deactivate ${user.full_name}? Their access will be blocked and active sessions will be revoked.`,
    resend: `Resend the account setup invitation to ${user.email}?`,
    reset: `Send a password reset email to ${user.email}?`,
  }
  if (!window.confirm(messages[action])) return
  actionUserId.value = user.id
  loadError.value = ''
  notice.value = ''
  try {
    if (action === 'activate' || action === 'deactivate') {
      await updateManagedUser({
        userId: user.id,
        fullName: user.full_name,
        phone: user.phone ?? '',
        department: user.department ?? '',
        position: user.position ?? '',
        role: user.role,
        accountStatus: action === 'activate' ? 'active' : 'inactive',
        areaIds: user.areas.map(area => area.id),
        avatarPath: user.avatar_path,
      })
      notice.value = `${user.full_name} is now ${action === 'activate' ? 'active' : 'inactive'}.`
    } else if (action === 'resend') {
      const result = await resendUserInvitation(user.id)
      notice.value = result.message
    } else {
      const result = await sendUserPasswordReset(user.id)
      notice.value = result.message
    }
    await loadUsers()
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : 'The account action failed.'
  } finally {
    actionUserId.value = ''
  }
}

function formattedDate(value: string | null) {
  if (!value) return '—'
  return new Intl.DateTimeFormat(undefined, { dateStyle: 'medium' }).format(new Date(value))
}

function roleClass(role: SystemRole) {
  return `role-${role}`
}
</script>

<template>
  <div class="user-management">
    <div class="page-heading">
      <div>
        <p class="eyebrow">SYSTEM ADMINISTRATION</p>
        <h2>User management</h2>
        <p class="muted user-subtitle">Create staff invitations and manage roles, access, and geographic assignments.</p>
      </div>
      <div class="user-heading-actions">
        <button class="secondary-button" :disabled="loading" @click="refresh"><RefreshCw :size="16" />Refresh</button>
        <button class="primary-button" @click="openCreate"><Plus :size="17" />Add new user</button>
      </div>
    </div>

    <p v-if="loadError" class="error-message user-alert" role="alert">{{ loadError }}</p>
    <p v-if="notice" class="success-message user-alert" role="status">{{ notice }}</p>

    <div v-if="stats" class="user-stat-grid">
      <article class="user-stat"><span class="user-stat-icon"><Users :size="18" /></span><div><small>Total registered users</small><strong>{{ stats.total }}</strong></div></article>
      <article class="user-stat"><span class="user-stat-icon active-icon"><Check :size="18" /></span><div><small>Active accounts</small><strong>{{ stats.byStatus.active }}</strong></div></article>
      <article class="user-stat"><span class="user-stat-icon pending-icon"><Send :size="17" /></span><div><small>Pending invitations</small><strong>{{ stats.pendingInvitations }}</strong></div></article>
      <article class="user-stat"><span class="user-stat-icon inactive-icon"><Ban :size="18" /></span><div><small>Deactivated accounts</small><strong>{{ stats.byStatus.inactive }}</strong></div></article>
    </div>

    <section class="table-card user-table-card">
      <div class="user-filter-bar">
        <label class="search-box user-search"><Search :size="17" /><input v-model="search" placeholder="Search name or email" aria-label="Search users by name or email"></label>
        <select v-model="roleFilter" aria-label="Filter by role">
          <option value="all">All roles</option>
          <option v-for="role in roleOptions" :key="role.value" :value="role.value">{{ role.label }}</option>
        </select>
        <select v-model="statusFilter" aria-label="Filter by account status">
          <option value="all">All statuses</option>
          <option v-for="(label, value) in statusLabels" :key="value" :value="value">{{ label }}</option>
        </select>
        <select v-model="areaFilter" aria-label="Filter by geographic zone">
          <option value="all">All geographic zones</option>
          <option v-for="area in areas" :key="area.id" :value="String(area.id)">{{ area.name }}</option>
        </select>
        <select v-model="sort" aria-label="Sort users">
          <option value="name">Sort: name</option>
          <option value="role">Sort: role</option>
          <option value="createdAt">Sort: registration date</option>
          <option value="status">Sort: status</option>
        </select>
        <button class="sort-direction" :aria-label="direction === 'asc' ? 'Sort descending' : 'Sort ascending'" @click="direction = direction === 'asc' ? 'desc' : 'asc'">{{ direction === 'asc' ? 'Ascending' : 'Descending' }}</button>
      </div>

      <div class="role-distribution" v-if="stats">
        <span>Role distribution</span>
        <span v-for="role in systemRoles" :key="role" class="distribution-item">
          <b :class="roleClass(role)">{{ roleLabels[role] }}</b><strong>{{ stats.byRole[role] }}</strong>
        </span>
      </div>

      <div v-if="loading && !users.length" class="user-loading">Loading user records…</div>
      <div v-else-if="!users.length" class="user-empty">
        <UserRound :size="28" />
        <strong>No users found</strong>
        <span>{{ search || roleFilter !== 'all' || statusFilter !== 'all' || areaFilter !== 'all' ? 'Try adjusting your search or filters.' : 'Invited staff accounts will appear here after they are created.' }}</span>
      </div>
      <div v-else class="table-wrap">
        <table class="user-table">
          <thead><tr>
            <th>User</th><th>Contact / Department</th><th>Role</th><th>Geographic zones</th><th>Status</th><th>Created</th><th>Last sign-in</th><th>Actions</th>
          </tr></thead>
          <tbody>
            <tr v-for="user in users" :key="user.id">
              <td><div class="user-cell managed-user-cell">
                <img v-if="user.avatar_url" :src="user.avatar_url" :alt="`${user.full_name} profile`" class="managed-avatar">
                <span v-else class="managed-avatar avatar-fallback">{{ initials(user.full_name) }}</span>
                <div><b>{{ user.full_name }}</b><small>{{ user.email || 'No email address' }}</small></div>
              </div></td>
              <td><span>{{ user.phone || '—' }}</span><small class="cell-subtext">{{ [user.position, user.department].filter(Boolean).join(' · ') || '—' }}</small></td>
              <td><span class="role-badge" :class="roleClass(user.role)">{{ roleLabels[user.role] }}</span></td>
              <td><span v-if="user.areas.length" class="zone-list"><span v-for="area in user.areas" :key="area.id"><MapPin :size="12" />{{ area.name }}</span></span><span v-else>—</span></td>
              <td><span class="account-status" :class="`status-${user.account_status}`">{{ statusLabels[user.account_status] }}</span><small v-if="user.account_status === 'pending'" class="cell-subtext">{{ user.invitation_status === 'pending' ? 'Setup not completed' : 'Awaiting activation' }}</small></td>
              <td>{{ formattedDate(user.created_at) }}</td>
              <td>{{ formattedDate(user.last_sign_in_at) }}</td>
              <td><div class="row-actions">
                <button title="Edit account" aria-label="Edit account" :disabled="actionUserId === user.id" @click="openEdit(user)"><Pencil :size="15" /></button>
                <button v-if="user.account_status === 'pending' && user.invitation_status === 'pending'" title="Resend invitation" aria-label="Resend invitation" :disabled="actionUserId === user.id" @click="accountAction(user, 'resend')"><Send :size="15" /></button>
                <button v-if="user.account_status !== 'pending'" title="Send password reset" aria-label="Send password reset" :disabled="actionUserId === user.id" @click="accountAction(user, 'reset')"><KeyRound :size="15" /></button>
                <button v-if="user.account_status !== 'active' && user.invitation_status === 'accepted'" title="Activate account" aria-label="Activate account" :disabled="actionUserId === user.id" @click="accountAction(user, 'activate')"><Check :size="15" /></button>
                <button v-else title="Deactivate account" aria-label="Deactivate account" :disabled="actionUserId === user.id" @click="accountAction(user, 'deactivate')"><Ban :size="15" /></button>
              </div></td>
            </tr>
          </tbody>
        </table>
      </div>

      <footer class="user-pagination">
        <span>{{ result?.total ?? 0 }} users · Page {{ page }} of {{ pageCount }}</span>
        <div><label>Rows <select v-model.number="pageSize" aria-label="Rows per page"><option :value="10">10</option><option :value="25">25</option><option :value="50">50</option></select></label>
          <button :disabled="page <= 1 || loading" aria-label="Previous page" @click="page--"><ChevronLeft :size="17" /></button>
          <button :disabled="page >= pageCount || loading" aria-label="Next page" @click="page++"><ChevronRight :size="17" /></button>
        </div>
      </footer>
    </section>

    <div v-if="modalOpen" class="modal-backdrop" @click.self="closeModal">
      <section class="modal user-modal" role="dialog" aria-modal="true" :aria-labelledby="editing ? 'edit-user-heading' : 'new-user-heading'">
        <div class="modal-head">
          <div><p class="eyebrow">{{ editing ? 'ACCOUNT DETAILS' : 'STAFF INVITATION' }}</p><h3 :id="editing ? 'edit-user-heading' : 'new-user-heading'">{{ editing ? 'Manage user' : 'Add new user' }}</h3></div>
          <button aria-label="Close dialog" :disabled="saving" @click="closeModal"><X :size="20" /></button>
        </div>
        <form @submit.prevent="saveUser">
          <h4>Personal information</h4>
          <div class="form-grid">
            <label>Full name<input v-model="form.fullName" required maxlength="120" autocomplete="name"></label>
            <label>Email address<input v-model="form.email" type="email" required maxlength="254" :readonly="Boolean(editing)" autocomplete="email"></label>
            <label>Contact number<input v-model="form.phone" type="tel" maxlength="40" autocomplete="tel"></label>
            <label>Department<input v-model="form.department" maxlength="120"></label>
            <label>Position<input v-model="form.position" maxlength="120"></label>
            <label class="avatar-upload">Profile picture <span class="avatar-input-row"><img v-if="photoPreview" :src="photoPreview" alt="" class="avatar-preview"><span v-else class="avatar-preview avatar-fallback"><UserRound :size="20" /></span><input ref="photoInput" type="file" accept="image/jpeg,image/png,image/webp" @change="choosePhoto"></span><small>Optional JPEG, PNG, or WebP image, maximum 2 MB.</small></label>
          </div>

          <h4>Account and permissions</h4>
          <div class="form-grid">
            <label>System role<select v-model="form.role">
              <option v-for="role in roleOptions" :key="role.value" :value="role.value">{{ role.label }}</option>
            </select></label>
            <label>Account status
              <select v-if="editing" v-model="form.accountStatus">
                <option v-if="editing.account_status === 'pending'" value="pending">Pending</option>
                <option v-if="editing.account_status !== 'pending' || editing.invitation_status === 'accepted'" value="active">Active</option>
                <option v-if="editing.account_status !== 'pending' || editing.invitation_status === 'accepted'" value="inactive">Inactive</option>
              </select>
              <input v-else value="Pending invitation" readonly>
              <small v-if="!editing">The account can be activated after the user completes setup.</small>
            </label>
            <label v-if="canAssignAreas" class="full">Geographic zone assignments
              <select v-model="form.areaIds" multiple :size="Math.min(Math.max(areas.length, 2), 4)" :required="form.role === 'barangay_health_worker' && form.accountStatus !== 'inactive'">
                <option v-for="area in areas" :key="area.id" :value="area.id">{{ area.name }} ({{ area.code }})</option>
              </select>
              <small>{{ areas.length ? (form.role === 'barangay_health_worker' && form.accountStatus !== 'inactive' ? 'Select at least one approved zone. Multiple zones are allowed.' : 'Optional; choose approved areas for this role.') : 'No approved geographic areas are currently available in Supabase.' }}</small>
            </label>
            <p v-if="!canAssignAreas" class="form-note full">{{ form.role === 'health_officer' ? 'Health Officers receive community-wide monitoring permissions.' : form.role === 'administrator' ? 'Administrators receive system administration permissions.' : 'Viewers receive read-only access to approved information.' }}</p>
          </div>
          <p v-if="loadError" class="error-message" role="alert">{{ loadError }}</p>
          <div class="modal-actions"><button type="button" class="secondary-button" :disabled="saving" @click="closeModal">Cancel</button><button type="submit" class="primary-button" :disabled="saving">{{ saving ? 'Saving…' : editing ? 'Save changes' : 'Send invitation' }}</button></div>
        </form>
      </section>
    </div>
  </div>
</template>

<style src="./user-management.css"></style>
