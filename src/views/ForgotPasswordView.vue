<script setup lang="ts">
import { ref } from 'vue'
import { Activity, Mail } from 'lucide-vue-next'
import { supabase } from '../services/supabase'

const email = ref('')
const message = ref('')
const error = ref('')
async function submit() {
  message.value = ''; error.value = ''
  if (!supabase) { error.value = 'Configure Supabase to enable password recovery.'; return }
  const { error: resetError } = await supabase.auth.resetPasswordForEmail(email.value, {
    redirectTo: `${window.location.origin}${import.meta.env.BASE_URL}reset-password`,
  })
  if (resetError) error.value = resetError.message
  else message.value = 'Password reset instructions have been sent to your email.'
}
</script>
<template>
  <main class="login-page compact-auth">
    <section class="login-panel"><form class="login-card" @submit.prevent="submit">
      <RouterLink class="mobile-brand" to="/login"><Activity :size="24" /><b>San Juan NCD</b></RouterLink>
      <p class="eyebrow">ACCOUNT RECOVERY</p><h2>Reset your password</h2>
      <p class="muted">Enter the email address associated with your staff account.</p>
      <label>Email address<div class="input-wrap"><Mail :size="18" /><input v-model="email" type="email" required /></div></label>
      <p v-if="message" class="success-message">{{ message }}</p><p v-if="error" class="error-message">{{ error }}</p>
      <button class="primary-button login-button">Send reset instructions</button>
      <RouterLink class="back-link" to="/login">Back to sign in</RouterLink>
    </form></section>
  </main>
</template>
