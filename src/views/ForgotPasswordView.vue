<script setup lang="ts">
import { Activity, ArrowLeft, ShieldCheck } from 'lucide-vue-next'
</script>

<template>
  <main class="login-page compact-auth">
    <section class="login-panel">
      <div class="login-card">
        <RouterLink class="mobile-brand" to="/login"><Activity :size="24" /><b>San Juan NCD</b></RouterLink>
        <p class="eyebrow">ACCOUNT SECURITY</p>
        <h2>Contact your Administrator</h2>
        <p class="muted">Only an Administrator can change account passwords. Ask your system Administrator to set a new password, then return here to sign in.</p>
        <p class="success-message"><ShieldCheck :size="16" />Password changes are managed securely through User Management.</p>
        <RouterLink class="back-link" to="/login"><ArrowLeft :size="15" />Back to sign in</RouterLink>
      </div>
    </section>
  </main>
</template>
