import { supabase } from './supabase'

export interface UserNotification {
  id: number
  category: 'announcement' | 'record_review' | 'follow_up' | 'account'
  title: string
  body: string
  route: string | null
  created_at: string
  read_at: string | null
}

export async function fetchUserNotifications(userId: string): Promise<UserNotification[]> {
  if (!supabase) throw new Error('Supabase is not configured. Notifications are unavailable.')
  const { data, error } = await supabase
    .from('user_notifications')
    .select('id,category,title,body,route,created_at,read_at')
    .eq('recipient_id', userId)
    .order('created_at', { ascending: false })
    .limit(30)
  if (error) throw error
  return data ?? []
}

export async function markUserNotificationRead(userId: string, id: number): Promise<void> {
  if (!supabase) throw new Error('Supabase is not configured. Notifications are unavailable.')
  const { data, error } = await supabase
    .from('user_notifications')
    .update({ read_at: new Date().toISOString() })
    .eq('id', id)
    .eq('recipient_id', userId)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('This notification was not found or is not assigned to your account.')
}

export async function markAllUserNotificationsRead(userId: string): Promise<void> {
  if (!supabase) throw new Error('Supabase is not configured. Notifications are unavailable.')
  const { error } = await supabase
    .from('user_notifications')
    .update({ read_at: new Date().toISOString() })
    .eq('recipient_id', userId)
    .is('read_at', null)
  if (error) throw error
}
