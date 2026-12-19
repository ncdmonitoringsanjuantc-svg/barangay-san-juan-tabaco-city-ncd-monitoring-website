<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { supabase } from '../services/supabase'

interface ActivityRecord {
  id: number
  user_id: string | null
  affected_user_id: string | null
  action: string
  module: string
  description: string | null
  previous_value: Record<string, unknown> | null
  new_value: Record<string, unknown> | null
  created_at: string
  actor_name?: string
  affected_name?: string
}

const records = ref<ActivityRecord[]>([])
const loading = ref(false)
const error = ref('')

async function loadActivity() {
  if (!supabase) {
    error.value = 'Supabase is not configured. Audit history is unavailable.'
    return
  }
  loading.value = true
  error.value = ''
  try {
    const { data, error: queryError } = await supabase
      .from('activity_logs')
      .select('id,user_id,affected_user_id,action,module,description,previous_value,new_value,created_at')
      .order('created_at', { ascending: false })
      .limit(100)
    if (queryError) throw queryError
    const activity = data ?? []
    const ids = [...new Set(activity.flatMap(row => [row.user_id, row.affected_user_id]).filter((id): id is string => Boolean(id)))]
    const { data: profiles, error: profileError } = ids.length
      ? await supabase.from('profiles').select('id,full_name').in('id', ids)
      : { data: [], error: null }
    if (profileError) throw profileError
    const names = new Map((profiles ?? []).map(profile => [profile.id, profile.full_name]))
    records.value = activity.map(row => ({
      ...row,
      actor_name: row.user_id ? names.get(row.user_id) ?? 'Former user' : 'System',
      affected_name: row.affected_user_id ? names.get(row.affected_user_id) ?? 'Former user' : undefined,
    }))
  } catch (cause) {
    error.value = cause instanceof Error ? cause.message : 'Could not load the activity log.'
  } finally {
    loading.value = false
  }
}

function formattedDate(value: string) {
  return new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(value))
}

function displayValue(value: Record<string, unknown> | null) {
  return value ? JSON.stringify(value) : ''
}

onMounted(() => { void loadActivity() })
</script>

<template>
  <div>
    <div class="page-heading">
      <div><p class="eyebrow">SECURITY AND ACCOUNTABILITY</p><h2>Activity history</h2><p class="muted">Recent database audit events. Records are read-only.</p></div>
      <button class="secondary-button" :disabled="loading" @click="loadActivity">{{ loading ? 'Refreshing…' : 'Refresh' }}</button>
    </div>
    <p v-if="error" class="error-message" role="alert">{{ error }}</p>
    <section v-if="loading && !records.length" class="activity-log user-loading">Loading audit history…</section>
    <section v-else-if="!records.length" class="activity-log user-empty"><strong>No activity recorded yet</strong><span>Account and system activities will appear here.</span></section>
    <section v-else class="activity-log">
      <article v-for="record in records" :key="record.id" class="activity-item audit-item">
        <span class="red"></span>
        <div class="audit-copy">
          <b>{{ record.action.replaceAll('_', ' ') }}</b>
          <small>{{ record.actor_name }}<template v-if="record.affected_name"> · affected {{ record.affected_name }}</template><template v-if="record.module"> · {{ record.module.replaceAll('_', ' ') }}</template></small>
          <p v-if="record.description">{{ record.description }}</p>
          <details v-if="record.previous_value || record.new_value">
            <summary>Change details</summary>
            <div v-if="record.previous_value"><b>Previous:</b> <code>{{ displayValue(record.previous_value) }}</code></div>
            <div v-if="record.new_value"><b>New:</b> <code>{{ displayValue(record.new_value) }}</code></div>
          </details>
        </div>
        <time>{{ formattedDate(record.created_at) }}</time>
      </article>
    </section>
  </div>
</template>
