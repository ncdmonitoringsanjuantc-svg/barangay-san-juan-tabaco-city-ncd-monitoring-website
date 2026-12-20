import { supabase } from './supabase'

let channelSequence = 0

export function subscribeToHealthChanges(onChange: () => void): () => void {
  if (!supabase) return () => undefined

  const client = supabase
  const channel = client
    .channel(`health-data-sync-${Date.now()}-${channelSequence += 1}`)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'ncd_records' }, onChange)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'households' }, onChange)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'household_map_points' }, onChange)
    .subscribe((status, error) => {
      if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') {
        console.error('Supabase health-data realtime subscription failed.', error)
      }
    })

  return () => {
    void client.removeChannel(channel)
  }
}
