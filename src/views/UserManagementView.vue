<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import {
  Ban, Check, ChevronLeft, ChevronRight, KeyRound, Pencil, Plus, RefreshCw,
  Search, Send, UserRound, Users, X,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import {
  changeManagedUserPassword, createManagedUser, listManagedUsers, removeUserAvatar,
  resendUserInvitation, systemRoles, updateManagedUser,
  uploadUserAvatar,
  type AccountStatus, type ManagedUser, type SystemRole, type UserListResult,
} from '../services/adminUsers'

const auth = useAuthStore()
const roleLabels: Record<SystemRole, string> = {
  administrator: 'Administrator',
  barangay_nurse: 'Barangay Nurse',
}
const statusLabels: Record<AccountStatus, string> = { pending: 'Pending', active: 'Active', inactive: 'Inactive' }
const result = ref<UserListResult | null>(null)
const users = computed(() => result.value?.users ?? [])
const loading = ref(false)
const loadError = ref('')
const notice = ref('')
const search = ref('')
const roleFilter = ref('all')
const statusFilter = ref('all')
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
const passwordModalUser = ref<ManagedUser | null>(null)
const changingPassword = ref(false)
const passwordError = ref('')
const passwordForm = reactive({ newPassword: '', confirmPassword: '' })

const form = reactive({
  fullName: '',
  email: '',
  password: '',
  confirmPassword: '',
  phone: '',
  department: '',
  position: '',
  role: 'barangay_nurse' as SystemRole,
  accountStatus: 'active' as AccountStatus,
})

const pageCount = computed(() => Math.max(1, Math.ceil((result.value?.total ?? 0) / pageSize.value)))
const stats = computed(() => result.value?.stats ?? null)
const roleOptions = systemRoles.map(role => ({ value: role, label: roleLabels[role] }))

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
watch([search, roleFilter, statusFilter, sort, direction, pageSize], () => {
  page.value = 1
  clearTimeout(searchTimer)
  searchTimer = setTimeout(() => { void loadUsers() }, 250)
})
watch(page, () => { void loadUsers() })
onMounted(() => { void loadUsers() })
onBeforeUnmount(() => {
  clearTimeout(searchTimer)
  if (photoPreview.value.startsWith('blob:')) URL.revokeObjectURL(photoPreview.value)
})

function initials(name: string) {
  return name.split(/\s+/).filter(Boolean).slice(0, 2).map(part => part[0]?.toUpperCase()).join('') || 'U'
}

function openCreate() {
  editing.value = null
  Object.assign(form, { fullName: '', email: '', password: '', confirmPassword: '', phone: '', department: '', position: '', role: 'barangay_nurse', accountStatus: 'active' })
  photo.value = null
  photoPreview.value = ''
  modalOpen.value = true
}

function openEdit(user: ManagedUser) {
  editing.value = user
  form.password = ''
  form.confirmPassword = ''
  Object.assign(form, {
    fullName: user.full_name,
    email: user.email ?? '',
    phone: user.phone ?? '',
    department: user.department ?? '',
    position: user.position ?? '',
    role: user.role,
    accountStatus: user.account_status,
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
  form.password = ''
  form.confirmPassword = ''
  modalOpen.value = false
}

function validateForm() {
  if (!form.fullName.trim()) return 'Enter the staff member’s full name.'
  if (!editing.value && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(form.email.trim())) return 'Enter a valid email address.'
  if (!editing.value && Array.from(form.password).length < 12) return 'Set an initial password with at least 12 characters.'
  if (!editing.value && new TextEncoder().encode(form.password).length > 72) return 'The initial password must be no more than 72 bytes.'
  if (!editing.value && form.password !== form.confirmPassword) return 'The passwords do not match.'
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
        password: form.password,
        phone: form.phone.trim(),
        department: form.department.trim(),
        position: form.position.trim(),
        role: form.role,
        accountStatus: 'active',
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
            accountStatus: 'active',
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
          notice.value += ` The account was created, but the profile picture could not be saved: ${detail}`
        }
      }
    }
    closeModal()
    await loadUsers()
  } catch (error) {
    loadError.value = error instanceof Error ? error.message : 'Could not save this account.'
  } finally {
    form.password = ''
    form.confirmPassword = ''
    saving.value = false
  }
}

async function refresh() {
  notice.value = ''
  await loadUsers()
}

function openPasswordChange(user: ManagedUser) {
  if (user.id === auth.userId) return
  passwordError.value = ''
  passwordForm.newPassword = ''
  passwordForm.confirmPassword = ''
  passwordModalUser.value = user
}

function closePasswordChange() {
  if (changingPassword.value) return
  passwordModalUser.value = null
  passwordForm.newPassword = ''
  passwordForm.confirmPassword = ''
  passwordError.value = ''
}

async function submitPasswordChange() {
  passwordError.value = ''
  const password = passwordForm.newPassword
  if (Array.from(password).length < 12) {
    passwordError.value = 'Use a password with at least 12 characters.'
    return
  }
  if (new TextEncoder().encode(password).length > 72) {
    passwordError.value = 'The password must be no more than 72 bytes.'
    return
  }
  if (password !== passwordForm.confirmPassword) {
    passwordError.value = 'The passwords do not match.'
    return
  }
  const user = passwordModalUser.value
  if (!user) return
  changingPassword.value = true
  try {
    const result = await changeManagedUserPassword(user.id, password, passwordForm.confirmPassword)
    notice.value = result.message
    passwordModalUser.value = null
    passwordForm.newPassword = ''
    passwordForm.confirmPassword = ''
  } catch (error) {
    passwordError.value = error instanceof Error ? error.message : 'Could not change this user’s password.'
  } finally {
    changingPassword.value = false
  }
}

async function accountAction(user: ManagedUser, action: 'activate' | 'deactivate' | 'resend') {
  const messages = {
    activate: `Activate ${user.full_name}? Barangay Nurses will have access across all geographic areas.`,
    deactivate: `Deactivate ${user.full_name}? Their access will be blocked and active sessions will be revoked.`,
    resend: `Resend the account setup invitation to ${user.email}?`,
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
        avatarPath: user.avatar_path,
      })
      notice.value = `${user.full_name} is now ${action === 'activate' ? 'active' : 'inactive'}.`
    } else if (action === 'resend') {
      const result = await resendUserInvitation(user.id)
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
        <p class="muted user-subtitle">Create staff accounts and manage roles and account access.</p>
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
        <span>{{ search || roleFilter !== 'all' || statusFilter !== 'all' ? 'Try adjusting your search or filters.' : 'Staff accounts will appear here after they are created.' }}</span>
      </div>
      <div v-else class="table-wrap">
        <table class="user-table">
          <thead><tr>
            <th>User</th><th>Contact / Department</th><th>Role</th><th>Data access</th><th>Status</th><th>Created</th><th>Last sign-in</th><th>Actions</th>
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
              <td>{{ user.role === 'barangay_nurse' ? 'All geographic areas' : 'System-wide administration' }}</td>
              <td><span class="account-status" :class="`status-${user.account_status}`">{{ statusLabels[user.account_status] }}</span><small v-if="user.invitation_status === 'pending'" class="cell-subtext">Email confirmation pending</small><small v-else-if="user.account_status === 'pending'" class="cell-subtext">Awaiting activation</small></td>
              <td>{{ formattedDate(user.created_at) }}</td>
              <td>{{ formattedDate(user.last_sign_in_at) }}</td>
              <td><div class="row-actions">
                <button title="Edit account" aria-label="Edit account" :disabled="actionUserId === user.id" @click="openEdit(user)"><Pencil :size="15" /></button>
                <button v-if="user.invitation_status === 'pending'" title="Resend invitation" aria-label="Resend invitation" :disabled="actionUserId === user.id" @click="accountAction(user, 'resend')"><Send :size="15" /></button>
                <button v-if="user.id !== auth.userId" title="Change password" aria-label="Change password" :disabled="actionUserId === user.id" @click="openPasswordChange(user)"><KeyRound :size="15" /></button>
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
          <div><p class="eyebrow">{{ editing ? 'ACCOUNT DETAILS' : 'STAFF ACCOUNT' }}</p><h3 :id="editing ? 'edit-user-heading' : 'new-user-heading'">{{ editing ? 'Manage user' : 'Add new user' }}</h3></div>
          <button aria-label="Close dialog" :disabled="saving" @click="closeModal"><X :size="20" /></button>
        </div>
        <form @submit.prevent="saveUser">
          <h4>Personal information</h4>
          <div class="form-grid">
            <label>Full name<input v-model="form.fullName" required maxlength="120" autocomplete="name"></label>
            <label>Email address<input v-model="form.email" type="email" required maxlength="254" :readonly="Boolean(editing)" autocomplete="email"></label>
            <label v-if="!editing">Initial password<input v-model="form.password" type="text" required minlength="12" maxlength="128" autocomplete="new-password"><small>At least 12 characters. Share it with the staff member through a separate secure channel.</small></label>
            <label v-if="!editing">Confirm password<input v-model="form.confirmPassword" type="text" required minlength="12" maxlength="128" autocomplete="new-password"></label>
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
              <input v-else value="Active after creation" readonly>
              <small v-if="!editing">No email invitation is sent. The account is created as active.</small>
            </label>
            <p class="form-note full">{{ form.role === 'barangay_nurse' ? 'Barangay Nurses can access household and health records across all geographic areas. No area assignments are required.' : 'Administrators receive system-wide access management permissions.' }}</p>
          </div>
          <p v-if="loadError" class="error-message" role="alert">{{ loadError }}</p>
          <p v-if="!editing" class="form-note full">The password is sent securely to Supabase Auth and is never saved in profile or audit tables. Share it with the user outside this app, and encourage them to change it after signing in.</p>
          <div class="modal-actions"><button type="button" class="secondary-button" :disabled="saving" @click="closeModal">Cancel</button><button type="submit" class="primary-button" :disabled="saving">{{ saving ? 'Saving…' : editing ? 'Save changes' : 'Create account' }}</button></div>
        </form>
      </section>
    </div>

    <div v-if="passwordModalUser" class="modal-backdrop" @click.self="closePasswordChange">
      <section class="modal user-modal password-change-modal" role="dialog" aria-modal="true" aria-labelledby="change-password-heading">
        <div class="modal-head">
          <div><p class="eyebrow">ADMINISTRATOR ACTION</p><h3 id="change-password-heading">Change password</h3></div>
          <button aria-label="Close dialog" :disabled="changingPassword" @click="closePasswordChange"><X :size="20" /></button>
        </div>
        <p class="password-change-user">Set a new sign-in password for <b>{{ passwordModalUser.full_name }}</b>.</p>
        <form class="password-change-form" @submit.prevent="submitPasswordChange">
          <label>New password
            <input v-model="passwordForm.newPassword" type="text" required minlength="12" maxlength="128" autocomplete="new-password" :disabled="changingPassword" aria-label="New password, shown as text">
            <small>At least 12 characters and no more than 72 bytes.</small>
          </label>
          <label>Confirm new password
            <input v-model="passwordForm.confirmPassword" type="text" required minlength="12" maxlength="128" autocomplete="new-password" :disabled="changingPassword" aria-label="Confirm new password, shown as text">
          </label>
          <p class="password-change-note">The password value is sent directly to Supabase Authentication and is never emailed or recorded in activity logs. Share it with the user through a secure channel.</p>
          <p v-if="passwordError" class="error-message" role="alert">{{ passwordError }}</p>
          <div class="modal-actions">
            <button type="button" class="secondary-button" :disabled="changingPassword" @click="closePasswordChange">Cancel</button>
            <button type="submit" class="primary-button" :disabled="changingPassword">
              <KeyRound v-if="!changingPassword" :size="15" />{{ changingPassword ? 'Changing…' : 'Change password' }}
            </button>
          </div>
        </form>
      </section>
    </div>
  </div>
</template>

<style src="./user-management.css"></style>
<style scoped>
.password-change-user{margin:0 0 16px;color:#66717a;font-size:12px;line-height:1.55}
.password-change-user b{color:#383238}
.password-change-form{display:grid;gap:12px}
.password-change-form label{display:grid;gap:6px;color:#51484b;font-size:11px;font-weight:600}
.password-change-form input{width:100%;min-height:40px;padding:8px 10px;border:1px solid #ded7d4;border-radius:8px;background:#fff;color:#332c2e;font:inherit}
.password-change-form input:focus{border-color:#8b3542;outline:3px solid rgba(139,53,66,.12)}
.password-change-form input:disabled{opacity:.6}
.password-change-form small{color:#7d858b;font-size:9px;font-weight:400}
.password-change-note{margin:0;padding:10px;border-radius:8px;background:#f8f3ec;color:#756858;font-size:9px;line-height:1.6}
.password-change-form .error-message{margin:0}
:global(.app-shell.dark-mode) .password-change-user{color:#a8b5c2}
:global(.app-shell.dark-mode) .password-change-user b{color:#eef2f7}
:global(.app-shell.dark-mode) .password-change-form label{color:#d8dfe5}
:global(.app-shell.dark-mode) .password-change-form input{border-color:#435363;background:#202e3a;color:#e3eaf0}
:global(.app-shell.dark-mode) .password-change-form input:focus{border-color:#d08088}
:global(.app-shell.dark-mode) .password-change-note{background:#2c2a24;color:#c5bca9}
</style>
