<script setup lang="ts">
import { ref } from 'vue'
import { LockKeyhole } from 'lucide-vue-next'
import { supabase } from '../services/supabase'
const password = ref('')
const confirm = ref('')
const message = ref('')
const error = ref('')
async function updatePassword() {
  error.value = ''; message.value = ''
  if (password.value.length < 8 || password.value !== confirm.value) {
    error.value = 'Use at least 8 characters and ensure both passwords match.'
    return
  }
  if (!supabase) { error.value = 'Configure Supabase to update passwords.'; return }
  const { error: updateError } = await supabase.auth.updateUser({ password: password.value })
  if (updateError) error.value = updateError.message
  else {
    await supabase.auth.signOut()
    message.value = 'Your password has been updated. Sign in to continue. If your account is still pending, an administrator must activate it first.'
  }
}
</script>
<template>
  <main class="login-page compact-auth"><section class="login-panel"><form class="login-card" @submit.prevent="updatePassword">
    <p class="eyebrow">SECURE ACCOUNT</p><h2>Set a new password</h2>
    <label>New password<div class="input-wrap"><LockKeyhole :size="18" /><input v-model="password" type="password" minlength="8" /></div></label>
    <label>Confirm password<div class="input-wrap"><LockKeyhole :size="18" /><input v-model="confirm" type="password" /></div></label>
    <p v-if="message" class="success-message">{{ message }}</p><p v-if="error" class="error-message">{{ error }}</p>
    <button class="primary-button login-button">Update password</button>
  </form></section></main>
</template>
