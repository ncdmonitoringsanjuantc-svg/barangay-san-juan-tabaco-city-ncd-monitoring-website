<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import {
  BadgeCheck, Briefcase, Building2, Camera, Check, Info, LockKeyhole,
  Mail, MapPinned, Save, ShieldCheck, UserRound,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import {
  getPersonalAvatarUrl,
  removePersonalAvatar,
  updatePersonalProfile,
  uploadPersonalAvatar,
} from '../services/profile'

const auth = useAuthStore()
const fullName = ref('')
const phone = ref('')
const avatarFile = ref<File | null>(null)
const avatarPreview = ref('')
const avatarUrl = ref('')
const savingProfile = ref(false)
const error = ref('')
const notice = ref('')
const initials = computed(() => auth.profile.full_name.split(/\s+/).filter(Boolean).slice(0, 2).map(part => part[0]).join('').toUpperCase())
const roleLabel = computed(() => auth.profile.role.replace(/_/g, ' '))

async function loadAvatar() {
  const path = auth.profile.avatar_url
  if (!path) {
    avatarUrl.value = ''
    return
  }
  try {
    avatarUrl.value = await getPersonalAvatarUrl(path)
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load your profile picture.'
  }
}

function chooseAvatar(event: Event) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0] ?? null
  if (avatarPreview.value.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
  avatarFile.value = file
  avatarPreview.value = file ? URL.createObjectURL(file) : ''
}

async function saveProfile() {
  error.value = ''
  notice.value = ''
  if (!fullName.value.trim()) {
    error.value = 'Enter your full name.'
    return
  }
  if (fullName.value.trim().length > 120 || phone.value.trim().length > 40) {
    error.value = 'Check the full name and phone number lengths.'
    return
  }

  savingProfile.value = true
  let uploadedPath = ''
  try {
    const previousPath = auth.profile.avatar_url
    if (avatarFile.value) uploadedPath = await uploadPersonalAvatar(auth.userId, avatarFile.value)
    try {
      await updatePersonalProfile(auth.userId, fullName.value, phone.value, uploadedPath || undefined)
    } catch (saveError) {
      if (uploadedPath) {
        try {
          await removePersonalAvatar(uploadedPath)
        } catch (cleanupError) {
          throw new Error(`${saveError instanceof Error ? saveError.message : 'Profile update failed.'} New picture cleanup also failed: ${cleanupError instanceof Error ? cleanupError.message : 'unknown error'}`)
        }
      }
      throw saveError
    }

    auth.profile.full_name = fullName.value.trim()
    auth.profile.phone = phone.value.trim() || null
    if (uploadedPath) auth.profile.avatar_url = uploadedPath

    if (uploadedPath) {
      avatarUrl.value = await getPersonalAvatarUrl(uploadedPath)
      if (previousPath && previousPath.startsWith(`${auth.userId}/`)) {
        try {
          await removePersonalAvatar(previousPath)
        } catch (cleanupError) {
          notice.value = `Profile saved, but the old picture could not be removed: ${cleanupError instanceof Error ? cleanupError.message : 'unknown error'}`
        }
      }
    }
    fullName.value = auth.profile.full_name
    phone.value = auth.profile.phone ?? ''
    avatarFile.value = null
    if (avatarPreview.value.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
    avatarPreview.value = ''
    if (!notice.value) notice.value = 'Your profile was updated.'
  } catch (saveError) {
    error.value = saveError instanceof Error ? saveError.message : 'Could not update your profile.'
  } finally {
    savingProfile.value = false
  }
}

onMounted(async () => {
  fullName.value = auth.profile.full_name
  phone.value = auth.profile.phone ?? ''
  await loadAvatar()
})

onBeforeUnmount(() => {
  if (avatarPreview.value.startsWith('blob:')) URL.revokeObjectURL(avatarPreview.value)
})
</script>

<template>
  <div class="profile-page">
    <header class="profile-page-heading">
      <span class="profile-heading-icon"><UserRound :size="22" /></span>
      <div>
        <p class="profile-eyebrow">STAFF ACCOUNT</p>
        <h2>My Profile</h2>
        <p>Manage your personal information and review your account access.</p>
      </div>
      <span class="profile-private-label"><ShieldCheck :size="15" />Private account</span>
    </header>

    <p v-if="notice" class="profile-feedback success" role="status"><Check :size="16" />{{ notice }}</p>
    <p v-if="error" class="profile-feedback error" role="alert"><Info :size="16" />{{ error }}</p>

    <section class="profile-hero">
      <div class="profile-avatar-area">
        <img v-if="avatarPreview || avatarUrl" class="profile-avatar profile-picture" :src="avatarPreview || avatarUrl" alt="Profile picture">
        <div v-else class="profile-avatar">{{ initials }}</div>
        <label class="profile-photo-button" :class="{ disabled: auth.demoMode }" aria-label="Choose a profile photo">
          <Camera :size="14" /><span>Change photo</span>
          <input type="file" accept="image/jpeg,image/png,image/webp" :disabled="auth.demoMode" @change="chooseAvatar">
        </label>
      </div>
      <div class="profile-hero-copy">
        <p class="profile-hero-label">SIGNED-IN STAFF MEMBER</p>
        <h3>{{ auth.profile.full_name }}</h3>
        <p class="profile-hero-email"><Mail :size="15" />{{ auth.profile.email }}</p>
        <div class="profile-hero-tags">
          <span class="profile-role-tag">{{ roleLabel }}</span>
          <span class="profile-status-tag" :class="auth.accountStatus"><i></i>{{ auth.accountStatus }}</span>
        </div>
      </div>
      <div class="profile-hero-aside">
        <ShieldCheck :size="19" />
        <span><b>Protected profile</b><small>Your profile details are only available to authorized staff.</small></span>
      </div>
    </section>

    <div class="profile-content-grid">
      <form class="profile-panel profile-personal-panel" @submit.prevent="saveProfile">
        <header class="profile-panel-heading">
          <span><UserRound :size="17" /></span>
          <div><h3>Personal information</h3><p>Keep your contact details current.</p></div>
        </header>
        <div class="profile-field-grid">
          <label class="profile-field">
            <span>Full name</span>
            <input v-model.trim="fullName" required maxlength="120" autocomplete="name" :disabled="auth.demoMode">
          </label>
          <label class="profile-field">
            <span>Email address <small>Managed by your administrator</small></span>
            <input :value="auth.profile.email" type="email" readonly>
          </label>
          <label class="profile-field">
            <span>Contact number</span>
            <input v-model.trim="phone" type="tel" maxlength="40" autocomplete="tel" :disabled="auth.demoMode">
          </label>
        </div>
        <p class="profile-inline-note"><Info :size="15" />Your email, assigned role, and system access are administrator-managed.</p>
        <footer class="profile-panel-footer">
          <span>Profile photographs are private and scoped to your account.</span>
          <button class="primary-button" type="submit" :disabled="savingProfile || auth.demoMode">
            <Save :size="16" />{{ savingProfile ? 'Saving…' : 'Save profile' }}
          </button>
        </footer>
      </form>

      <aside class="profile-side-column">
        <section class="profile-panel profile-access-panel">
          <header class="profile-panel-heading">
            <span><BadgeCheck :size="17" /></span>
            <div><h3>Role &amp; access</h3><p>Assigned account information.</p></div>
          </header>
          <dl class="profile-access-list">
            <div><dt><Building2 :size="15" />Department</dt><dd>{{ auth.profile.department || 'Not set' }}</dd></div>
            <div><dt><Briefcase :size="15" />Position</dt><dd>{{ auth.profile.position || 'Not set' }}</dd></div>
            <div><dt><ShieldCheck :size="15" />Assigned role</dt><dd class="capitalize">{{ roleLabel }}</dd></div>
            <div><dt><MapPinned :size="15" />Geographic access</dt><dd>All areas</dd></div>
          </dl>
          <p class="profile-access-note">Role and geographic access changes must be made by an Administrator.</p>
        </section>

        <section class="profile-panel profile-password-panel">
          <header class="profile-panel-heading">
            <span><LockKeyhole :size="17" /></span>
            <div><h3>Password management</h3><p>Account security is administrator-managed.</p></div>
          </header>
          <p class="profile-security-note"><LockKeyhole :size="14" />Only an Administrator can change account passwords. Contact your Administrator if you need a password update.</p>
        </section>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.profile-page{display:grid;gap:17px;max-width:1180px;margin:0 auto;color:#342b2d}
.profile-page-heading{display:flex;align-items:center;gap:13px}
.profile-heading-icon{display:grid;width:48px;height:48px;flex:none;place-items:center;border:1px solid #eadcda;border-radius:14px;background:#fff;color:#803340;box-shadow:0 5px 16px rgba(67,36,40,.04)}
.profile-eyebrow{margin:0 0 4px;color:#963846;font-size:9px;font-weight:800;letter-spacing:1.15px}
.profile-page-heading h2{margin:0;color:#38262b;font-size:24px;letter-spacing:-.5px}
.profile-page-heading>div>p:last-child{margin:4px 0 0;color:#75808a;font-size:11px}
.profile-private-label{display:inline-flex;align-items:center;gap:6px;margin-left:auto;padding:7px 10px;border:1px solid #e8dfd9;border-radius:20px;background:#fff;color:#65715f;font-size:9px;font-weight:700}
.profile-feedback{display:flex;align-items:flex-start;gap:8px;margin:0;padding:10px 12px;border:1px solid;border-radius:9px;font-size:11px;line-height:1.5}
.profile-feedback svg{flex:none;margin-top:1px}.profile-feedback.success{border-color:#cfe3d3;background:#f0f8f1;color:#356a43}.profile-feedback.error{border-color:#efcfcd;background:#fff4f2;color:#943b42}
.profile-hero{display:flex;align-items:center;gap:20px;padding:20px 23px;border:1px solid #e8ded9;border-radius:15px;background:linear-gradient(112deg,#fff 0%,#fffaf8 64%,#f7ecea 100%);box-shadow:0 8px 24px rgba(48,38,39,.04)}
.profile-avatar-area{position:relative;flex:none}
.profile-avatar{display:grid;width:82px;height:82px;place-items:center;border:3px solid #fff;border-radius:50%;background:linear-gradient(145deg,#f8e6e3,#f3d9d6);color:#803340;font-size:24px;font-weight:700;box-shadow:0 0 0 1px #e4d3d0}
.profile-picture{object-fit:cover}
.profile-photo-button{position:absolute;right:-8px;bottom:-4px;display:inline-flex;align-items:center;gap:5px;padding:6px 8px;border:1px solid #e5dcda;border-radius:18px;background:#fff;color:#74323d;font-size:8px;font-weight:700;white-space:nowrap;box-shadow:0 3px 10px rgba(53,34,37,.1);cursor:pointer}
.profile-photo-button input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:pointer}.profile-photo-button.disabled{opacity:.55;cursor:not-allowed}.profile-photo-button.disabled input{cursor:not-allowed}
.profile-hero-copy{min-width:0;flex:1}
.profile-hero-label{margin:0 0 5px;color:#988487;font-size:8px;font-weight:800;letter-spacing:1px}
.profile-hero-copy h3{overflow:hidden;margin:0;color:#39272c;font-size:20px;letter-spacing:-.35px;text-overflow:ellipsis}
.profile-hero-email{display:flex;align-items:center;gap:6px;margin:5px 0 10px;color:#69747c;font-size:10px;overflow-wrap:anywhere}.profile-hero-email svg{flex:none;color:#a35b62}
.profile-hero-tags{display:flex;flex-wrap:wrap;gap:7px}
.profile-role-tag,.profile-status-tag{display:inline-flex;align-items:center;gap:6px;padding:5px 8px;border-radius:18px;font-size:8px;font-weight:700;text-transform:capitalize}
.profile-role-tag{background:#f4ebec;color:#803340}
.profile-status-tag{background:#eff3ef;color:#536c57}.profile-status-tag i{width:6px;height:6px;border-radius:50%;background:#60916b}
.profile-status-tag.pending{background:#fff5e3;color:#94671d}.profile-status-tag.pending i{background:#d59c37}
.profile-status-tag.inactive{background:#f2eeee;color:#806e70}.profile-status-tag.inactive i{background:#9e898c}
.profile-hero-aside{display:flex;max-width:205px;align-items:flex-start;gap:9px;padding:11px 12px;border:1px solid #eadfdb;border-radius:10px;background:rgba(255,255,255,.72);color:#8c4750}
.profile-hero-aside>svg{flex:none}.profile-hero-aside span{display:grid;gap:3px}.profile-hero-aside b{color:#52353a;font-size:9px}.profile-hero-aside small{color:#788189;font-size:8px;line-height:1.5}
.profile-content-grid{display:grid;grid-template-columns:minmax(0,1.25fr) minmax(290px,.75fr);align-items:start;gap:15px}
.profile-side-column{display:grid;gap:15px;min-width:0}
.profile-panel{min-width:0;padding:19px;border:1px solid #e8e1de;border-radius:14px;background:#fff;box-shadow:0 6px 20px rgba(48,38,39,.035)}
.profile-panel-heading{display:flex;align-items:center;gap:10px;margin-bottom:17px}
.profile-panel-heading>span{display:grid;width:35px;height:35px;flex:none;place-items:center;border-radius:10px;background:#f7edef;color:#8e3542}
.profile-panel-heading h3{margin:0;color:#38262b;font-size:13px}.profile-panel-heading p{margin:3px 0 0;color:#828a90;font-size:9px}
.profile-field-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:13px}
.profile-field{display:grid;gap:6px;min-width:0;color:#62575a;font-size:9px;font-weight:700}
.profile-field>span{display:flex;align-items:baseline;justify-content:space-between;gap:7px}.profile-field>span small{color:#979a9d;font-size:8px;font-weight:400}
.profile-field input{width:100%;min-width:0;height:39px;padding:0 10px;border:1px solid #e4ddda;border-radius:8px;background:#fff;color:#35363b;font:inherit;font-size:10px;font-weight:400;transition:border-color .15s,box-shadow .15s}
.profile-field input:focus{border-color:#a65a60;box-shadow:0 0 0 3px rgba(166,90,96,.12);outline:0}
.profile-field input:read-only{background:#f8f7f6;color:#78818a}
.profile-field input:disabled{background:#f4f3f2;color:#91979c}
.profile-inline-note,.profile-security-note{display:flex;align-items:flex-start;gap:7px;margin:13px 0 0;color:#7a838a;font-size:9px;line-height:1.55}.profile-inline-note svg,.profile-security-note svg{flex:none;color:#a15b61}
.profile-panel-footer{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:18px;padding-top:14px;border-top:1px solid #f0eae7}
.profile-panel-footer>span{color:#899098;font-size:8px;line-height:1.5}.profile-panel-footer .primary-button{height:38px;flex:none;font-size:10px}
.profile-access-list{display:grid;gap:0;margin:0}
.profile-access-list>div{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 0;border-top:1px solid #f1ece9}
.profile-access-list dt{display:flex;align-items:center;gap:7px;color:#77818a;font-size:9px}.profile-access-list dt svg{color:#a16469}
.profile-access-list dd{margin:0;color:#3d4248;font-size:9px;font-weight:700;text-align:right}.profile-access-list dd.capitalize{text-transform:capitalize}
.profile-access-note{margin:12px 0 0;padding:9px 10px;border-radius:8px;background:#faf5f2;color:#7e7272;font-size:8px;line-height:1.55}
.profile-security-note{margin:11px 0 14px;padding:9px 10px;border-radius:8px;background:#f8f5f2}

:global(.app-shell.dark-mode .profile-page){color:#e5ebf2}
:global(.app-shell.dark-mode .profile-heading-icon),:global(.app-shell.dark-mode .profile-private-label){border-color:#354350;background:#1a2530;color:#e3bac0}
:global(.app-shell.dark-mode .profile-eyebrow){color:#f1a4a5}
:global(.app-shell.dark-mode .profile-page-heading h2),:global(.app-shell.dark-mode .profile-hero-copy h3),:global(.app-shell.dark-mode .profile-panel-heading h3){color:#eef2f7}
:global(.app-shell.dark-mode .profile-page-heading>div>p:last-child),:global(.app-shell.dark-mode .profile-hero-email){color:#a8b5c2}
:global(.app-shell.dark-mode .profile-hero){border-color:#354350;background:linear-gradient(112deg,#18232d,#202a34 65%,#30262e);box-shadow:0 8px 24px rgba(0,0,0,.12)}
:global(.app-shell.dark-mode .profile-avatar){border-color:#26333e;background:linear-gradient(145deg,#3b2932,#30232e);color:#ffc09c;box-shadow:0 0 0 1px #48525d}
:global(.app-shell.dark-mode .profile-photo-button){border-color:#46515e;background:#202e3a;color:#f0b2aa}
:global(.app-shell.dark-mode .profile-hero-aside){border-color:#46515e;background:#202a34;color:#f0a2a3}
:global(.app-shell.dark-mode .profile-hero-aside b){color:#e8e1e3}
:global(.app-shell.dark-mode .profile-hero-aside small),:global(.app-shell.dark-mode .profile-panel-heading p){color:#a8b5c2}
:global(.app-shell.dark-mode .profile-role-tag){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .profile-status-tag){background:#20372d;color:#a6d7b1}
:global(.app-shell.dark-mode .profile-status-tag.pending){background:#3a3023;color:#f2c27e}
:global(.app-shell.dark-mode .profile-status-tag.inactive){background:#303943;color:#c2cbd3}
:global(.app-shell.dark-mode .profile-panel){border-color:#354350;background:#18232d;box-shadow:0 6px 20px rgba(0,0,0,.1)}
:global(.app-shell.dark-mode .profile-panel-heading>span){background:#38232d;color:#f2a8a9}
:global(.app-shell.dark-mode .profile-field){color:#c6cfd7}
:global(.app-shell.dark-mode .profile-field>span small),:global(.app-shell.dark-mode .profile-panel-footer>span){color:#9eabb6}
:global(.app-shell.dark-mode .profile-field input){border-color:#435363;background:#202e3a;color:#e3eaf0}
:global(.app-shell.dark-mode .profile-field input:read-only),:global(.app-shell.dark-mode .profile-field input:disabled){background:#1b2731;color:#9eabb6}
:global(.app-shell.dark-mode .profile-inline-note),:global(.app-shell.dark-mode .profile-security-note){color:#a8b5c2}
:global(.app-shell.dark-mode .profile-panel-footer),:global(.app-shell.dark-mode .profile-access-list>div){border-color:#354350}
:global(.app-shell.dark-mode .profile-access-list dt){color:#a8b5c2}
:global(.app-shell.dark-mode .profile-access-list dd){color:#e2e8ed}
:global(.app-shell.dark-mode .profile-access-note),:global(.app-shell.dark-mode .profile-security-note){background:#202c37;color:#b8c4cf}
:global(.app-shell.dark-mode .profile-feedback.success){border-color:#355c44;background:#1e3528;color:#93e5ad}
:global(.app-shell.dark-mode .profile-feedback.error){border-color:#6e3239;background:#351c22;color:#ffb4b9}

@media(max-width:900px){
  .profile-content-grid{grid-template-columns:minmax(0,1fr) minmax(270px,.8fr)}
  .profile-hero-aside{max-width:175px}
}
@media(max-width:720px){
  .profile-page{gap:13px}
  .profile-content-grid{grid-template-columns:1fr}
  .profile-side-column{grid-template-columns:repeat(2,minmax(0,1fr));align-items:start}
}
@media(max-width:560px){
  .profile-page-heading{align-items:flex-start}.profile-heading-icon{width:41px;height:41px}
  .profile-page-heading h2{font-size:21px}.profile-page-heading>div>p:last-child{max-width:320px;font-size:10px}
  .profile-private-label{gap:4px;padding:6px 7px;font-size:0}.profile-private-label svg{width:16px;height:16px}
  .profile-hero{align-items:flex-start;gap:13px;padding:15px}
  .profile-avatar{width:66px;height:66px;font-size:19px}.profile-photo-button{right:-7px;bottom:-5px;padding:6px}
  .profile-photo-button span{display:none}.profile-hero-copy h3{font-size:16px}
  .profile-hero-aside{display:none}
  .profile-panel{padding:15px}
  .profile-field-grid{grid-template-columns:1fr}
  .profile-panel-footer{align-items:flex-end}
  .profile-panel-footer>span{max-width:45%}
  .profile-side-column{grid-template-columns:1fr}
}
@media(prefers-reduced-motion:reduce){.profile-field input{transition:none}}
</style>
