import { supabase } from './supabase'

export const systemRoles = [
  'administrator',
  'health_officer',
  'barangay_nurse',
  'barangay_health_worker',
  'viewer',
] as const

export type SystemRole = typeof systemRoles[number]
export type AccountStatus = 'pending' | 'active' | 'inactive'

export interface GeographicArea {
  id: number
  name: string
  code: string
}

export interface ManagedUser {
  id: string
  full_name: string
  email: string | null
  phone: string | null
  department: string | null
  position: string | null
  avatar_url: string | null
  avatar_path: string | null
  role: SystemRole
  account_status: AccountStatus
  created_at: string
  last_sign_in_at: string | null
  invitation_status: 'accepted' | 'pending'
  email_confirmed_at: string | null
  areas: GeographicArea[]
}

export interface UserStats {
  total: number
  pendingInvitations: number
  byStatus: Record<AccountStatus, number>
  byRole: Record<SystemRole, number>
}

export interface UserListResult {
  users: ManagedUser[]
  total: number
  page: number
  pageSize: number
  stats: UserStats
}

export interface UserListFilters {
  page: number
  pageSize: number
  search: string
  role: string
  status: string
  areaId: string
  sort: string
  direction: 'asc' | 'desc'
}

export interface UserRecordInput {
  userId?: string
  fullName: string
  email?: string
  phone: string
  department: string
  position: string
  role: SystemRole
  accountStatus?: AccountStatus
  areaIds: number[]
  avatarPath?: string | null
}

async function invoke<T>(payload: Record<string, unknown>): Promise<T> {
  if (!supabase) throw new Error('Supabase is not configured. Administrator user management is unavailable.')
  const { data, error } = await supabase.functions.invoke('create-staff-account', { body: payload })
  if (error) {
    let message = data && typeof data === 'object' && 'error' in data
      ? String((data as { error: unknown }).error)
      : error.message
    if ((!data || typeof data !== 'object') && error.context instanceof Response) {
      try {
        const body = await error.context.clone().json() as { error?: unknown }
        if (typeof body.error === 'string') message = body.error
      } catch {
        const responseText = await error.context.clone().text()
        if (responseText) message = responseText
      }
    }
    throw new Error(message || 'The account management request failed.')
  }
  if (!data || typeof data !== 'object') throw new Error('The server returned an invalid response.')
  return data as T
}

export function listManagedUsers(filters: UserListFilters) {
  return invoke<UserListResult>({ action: 'list', ...filters })
}

export async function listGeographicAreas() {
  const result = await invoke<{ areas: GeographicArea[] }>({ action: 'areas' })
  return result.areas
}

export async function createManagedUser(user: UserRecordInput) {
  return invoke<{ userId: string; message: string }>({ action: 'create', ...user })
}

export async function updateManagedUser(user: UserRecordInput & { userId: string; accountStatus: AccountStatus }) {
  return invoke<{ message: string }>({ action: 'update', ...user })
}

export async function resendUserInvitation(userId: string) {
  return invoke<{ message: string }>({ action: 'resend_invitation', userId })
}

export async function sendUserPasswordReset(userId: string) {
  return invoke<{ message: string }>({ action: 'password_reset', userId })
}

export async function uploadUserAvatar(userId: string, file: File) {
  if (!supabase) throw new Error('Supabase is not configured.')
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
    throw new Error('Choose a JPEG, PNG, or WebP image.')
  }
  if (file.size > 2 * 1024 * 1024) throw new Error('Profile pictures must be 2 MB or smaller.')
  const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, '-').slice(-80) || 'profile-image'
  const path = `${userId}/${crypto.randomUUID()}-${safeName}`
  const { error } = await supabase.storage.from('avatars').upload(path, file, {
    contentType: file.type,
    cacheControl: '3600',
    upsert: false,
  })
  if (error) throw new Error(`Profile picture upload failed: ${error.message}`)
  return path
}

export async function removeUserAvatar(path: string) {
  if (!supabase) throw new Error('Supabase is not configured.')
  const { error } = await supabase.storage.from('avatars').remove([path])
  if (error) throw new Error(`The old profile picture could not be removed: ${error.message}`)
}
