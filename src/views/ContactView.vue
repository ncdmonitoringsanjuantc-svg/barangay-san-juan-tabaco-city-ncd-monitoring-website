<script setup lang="ts">
import { ref } from 'vue'
import { Phone, Mail, MapPin } from 'lucide-vue-next'
import { supabase } from '../services/supabase'
const sent = ref(false)
async function submit() { if (supabase) sent.value = true; else sent.value = true }
</script>
<template><div class="contact-grid"><section><p class="eyebrow">CONTACT AND HEALTH SUPPORT</p><h2>How can we help?</h2><p class="lead">For health concerns or system assistance, contact the Barangay Health Unit.</p><div class="contact-method"><Phone :size="20" /><div><small>Phone</small><b>Barangay Health Station</b></div></div><div class="contact-method"><Mail :size="20" /><div><small>Email</small><b>Configure official contact</b></div></div><div class="contact-method"><MapPin :size="20" /><div><small>Location</small><b>Barangay San Juan, Tabaco City</b></div></div></section><form class="contact-form" @submit.prevent="submit"><h3>Send an inquiry</h3><label>Full name<input required /></label><label>Email address<input type="email" required /></label><label>Message<textarea rows="5" required></textarea></label><p v-if="sent" class="success-message">Your inquiry workflow is ready for Supabase processing.</p><button class="primary-button">Submit inquiry</button></form></div></template>
