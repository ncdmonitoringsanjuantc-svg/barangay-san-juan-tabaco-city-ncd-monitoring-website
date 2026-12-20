import { supabase } from './supabase'

export interface PersonalSettings {
  email_notifications: boolean
  health_alerts: boolean
  theme: 'light' | 'dark'
}

function requireSupabase() {
  if (!supabase) throw new Error('Supabase is not configured. Profile changes are unavailable.')
  return supabase
}

export async function updatePersonalProfile(userId: string, fullName: string, phone: string, avatarPath?: string): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('profiles')
    .update({
      full_name: fullName.trim(),
      phone: phone.trim() || null,
      ...(avatarPath ? { avatar_url: avatarPath } : {}),
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('Your profile was not updated. Confirm that your account is active.')
}

export async function uploadPersonalAvatar(userId: string, file: File): Promise<string> {
  const client = requireSupabase()
  const extensions: Record<string, string> = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  }
  const extension = extensions[file.type]
  if (!extension || file.size > 2 * 1024 * 1024) {
    throw new Error('Choose a JPEG, PNG, or WebP profile picture no larger than 2 MB.')
  }
  const path = `${userId}/profile-${Date.now()}.${extension}`
  const { error } = await client.storage.from('avatars').upload(path, file, {
    contentType: file.type,
    upsert: false,
  })
  if (error) throw error
  return path
}

export async function removePersonalAvatar(path: string): Promise<void> {
  const { error } = await requireSupabase().storage.from('avatars').remove([path])
  if (error) throw error
}

export async function getPersonalAvatarUrl(path: string): Promise<string> {
  const { data, error } = await requireSupabase().storage.from('avatars').createSignedUrl(path, 3600)
  if (error) throw error
  return data.signedUrl
}

export async function getPersonalSettings(userId: string): Promise<PersonalSettings> {
  const { data, error } = await requireSupabase()
    .from('user_settings')
    .select('email_notifications,health_alerts,theme')
    .eq('user_id', userId)
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('Your personal settings record is missing. Contact your system administrator.')
  if (data.theme !== 'light' && data.theme !== 'dark') throw new Error('Your saved appearance preference is invalid.')
  return {
    email_notifications: data.email_notifications,
    health_alerts: data.health_alerts,
    theme: data.theme,
  }
}

export async function savePersonalSettings(userId: string, settings: PersonalSettings): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('user_settings')
    .update({ ...settings, updated_at: new Date().toISOString() })
    .eq('user_id', userId)
    .select('user_id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('Your settings were not saved because the settings record is missing.')
}
