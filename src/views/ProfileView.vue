<script setup lang="ts">
import { useAuthStore } from '../stores/auth'
const auth = useAuthStore()
</script>
<template><div class="profile-page"><p class="eyebrow">STAFF ACCOUNT</p><h2>My profile</h2><section class="profile-card"><div class="large-avatar">HA</div><div><h3>{{ auth.profile.full_name }}</h3><p>{{ auth.profile.role }}</p><button class="secondary-button">Change photo</button></div></section><section class="settings-card"><h3>Personal information</h3><div class="form-grid"><label>Full name<input :value="auth.profile.full_name" /></label><label>Email address<input value="Configure in Supabase" /></label><label>Role<input :value="auth.profile.role" disabled /></label><label>Assigned area<input value="Barangay San Juan" /></label></div></section></div></template>
