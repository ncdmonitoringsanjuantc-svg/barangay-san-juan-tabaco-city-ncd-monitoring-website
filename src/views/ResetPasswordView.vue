<script setup lang="ts">
import { Activity, ArrowLeft, ShieldCheck } from 'lucide-vue-next'
</script>

<template>
  <main class="login-page compact-auth">
    <section class="login-panel">
      <div class="login-card">
        <RouterLink class="mobile-brand" to="/login"><Activity :size="24" /><b>San Juan NCD</b></RouterLink>
        <p class="eyebrow">ACCOUNT SECURITY</p>
        <h2>Password changes are Administrator-managed</h2>
        <p class="muted">A password cannot be set or changed from this link. Contact your system Administrator to have a password set for your account.</p>
        <p class="success-message"><ShieldCheck :size="16" />Your Administrator can update passwords through the secure User Management module.</p>
        <RouterLink class="back-link" to="/login"><ArrowLeft :size="15" />Back to sign in</RouterLink>
      </div>
    </section>
  </main>
</template>
