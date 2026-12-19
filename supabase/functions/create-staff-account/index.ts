import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2'

const roles = ['administrator', 'health_officer', 'barangay_nurse', 'barangay_health_worker', 'viewer'] as const
const statuses = ['pending', 'active', 'inactive'] as const
type AppRole = typeof roles[number]
type AccountStatus = typeof statuses[number]

const appPath = '/barangay-san-juan-tabaco-city-ncd-monitoring-website'
const allowedOrigins = new Set([
  'https://ncdmonitoringsanjuantc-svg.github.io',
  'http://localhost:5173',
  'http://127.0.0.1:5173',
])

class HttpError extends Error {
  constructor(readonly status: number, message: string) {
    super(message)
  }
}

function response(body: unknown, status: number, origin: string | null): Response {
  const headers = new Headers({
    'Content-Type': 'application/json',
    'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Vary': 'Origin',
  })
  if (origin && allowedOrigins.has(origin)) headers.set('Access-Control-Allow-Origin', origin)
  return new Response(JSON.stringify(body), { status, headers })
}

function requireString(value: unknown, label: string, maxLength: number): string {
  if (typeof value !== 'string' || value.trim().length === 0 || value.trim().length > maxLength) {
    throw new HttpError(400, `${label} is required and must be no longer than ${maxLength} characters.`)
  }
  return value.trim()
}

function requireUuid(value: unknown, label: string): string {
  const id = requireString(value, label, 36)
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) {
    throw new HttpError(400, `${label} is invalid.`)
  }
  return id
}

function optionalString(value: unknown, label: string, maxLength: number): string | null {
  if (value === undefined || value === null || value === '') return null
  if (typeof value !== 'string' || value.trim().length > maxLength) {
    throw new HttpError(400, `${label} must be no longer than ${maxLength} characters.`)
  }
  return value.trim() || null
}

function parseRole(value: unknown): AppRole {
  if (typeof value !== 'string' || !roles.includes(value as AppRole)) {
    throw new HttpError(400, 'Select a valid system role.')
  }
  return value as AppRole
}

function parseStatus(value: unknown): AccountStatus {
  if (typeof value !== 'string' || !statuses.includes(value as AccountStatus)) {
    throw new HttpError(400, 'Select a valid account status.')
  }
  return value as AccountStatus
}

function parseAreaIds(value: unknown): number[] {
  if (value === undefined || value === null) return []
  if (!Array.isArray(value) || value.length > 100) throw new HttpError(400, 'Geographic zone assignments are invalid.')
  const ids = value.map((id) => Number(id))
  if (ids.some((id) => !Number.isSafeInteger(id) || id < 1)) {
    throw new HttpError(400, 'Geographic zone assignments are invalid.')
  }
  return [...new Set(ids)]
}

function getRedirectUrl(origin: string | null): string {
  const safeOrigin = origin && allowedOrigins.has(origin) ? origin : 'https://ncdmonitoringsanjuantc-svg.github.io'
  return `${safeOrigin}${appPath}/reset-password`
}

function checkError(error: { message: string } | null, operation: string): void {
  if (error) throw new HttpError(500, `${operation}: ${error.message}`)
}

async function assertAdmin(admin: SupabaseClient, actorId: string): Promise<void> {
  const [profileResult, roleResult] = await Promise.all([
    admin.from('profiles').select('account_status,is_active').eq('id', actorId).maybeSingle(),
    admin.from('user_roles').select('role').eq('user_id', actorId).maybeSingle(),
  ])
  checkError(profileResult.error, 'Could not verify administrator account status')
  checkError(roleResult.error, 'Could not verify administrator role')
  const profile = profileResult.data
  if (!profile || !roleResult.data || roleResult.data.role !== 'administrator' || profile.account_status !== 'active' || !profile.is_active) {
    throw new HttpError(403, 'An active administrator account is required.')
  }
}

async function validateAreas(admin: SupabaseClient, role: AppRole, status: AccountStatus, ids: number[]): Promise<void> {
  if (role === 'barangay_health_worker' && status !== 'inactive' && ids.length === 0) {
    throw new HttpError(400, 'Assign at least one approved geographic zone to a Barangay Health Worker.')
  }
  if (!ids.length) return
  const { data, error } = await admin.from('geographic_areas').select('id').in('id', ids)
  checkError(error, 'Could not validate geographic zones')
  if ((data?.length ?? 0) !== ids.length) throw new HttpError(400, 'One or more selected geographic zones are not valid.')
}

async function audit(
  admin: SupabaseClient,
  actorId: string,
  targetId: string,
  action: string,
  description: string,
): Promise<void> {
  const { error } = await admin.rpc('admin_log_user_action', {
    p_actor_id: actorId,
    p_target_user_id: targetId,
    p_action: action,
    p_description: description,
  })
  checkError(error, 'The account action completed, but its audit record could not be saved')
}

async function listUsers(admin: SupabaseClient, body: Record<string, unknown>, actorId: string) {
  const page = Math.max(1, Math.min(100000, Math.floor(Number(body.page) || 1)))
  const pageSize = Math.max(1, Math.min(50, Math.floor(Number(body.pageSize) || 10)))
  const sortFields: Record<string, string> = {
    name: 'full_name',
    role: 'role',
    createdAt: 'created_at',
    status: 'account_status',
  }
  const sort = typeof body.sort === 'string' && sortFields[body.sort] ? body.sort : 'name'
  const ascending = body.direction !== 'desc'
  const roleFilter = body.role && body.role !== 'all' ? parseRole(body.role) : null
  const statusFilter = body.status && body.status !== 'all' ? parseStatus(body.status) : null
  const search = typeof body.search === 'string' ? body.search.trim().slice(0, 100).replace(/[\\%_"]/g, '\\$&') : ''
  let areaUserIds: string[] | null = null

  if (body.areaId && body.areaId !== 'all') {
    const areaId = Number(body.areaId)
    if (!Number.isSafeInteger(areaId) || areaId < 1) throw new HttpError(400, 'Select a valid geographic zone.')
    const { data: area, error: areaError } = await admin.from('geographic_areas').select('id').eq('id', areaId).maybeSingle()
    checkError(areaError, 'Could not validate geographic zone')
    if (!area) throw new HttpError(400, 'The selected geographic zone does not exist.')
    const { data, error } = await admin.from('user_zone_assignments').select('user_id').eq('area_id', areaId)
    checkError(error, 'Could not load zone assignments')
    areaUserIds = [...new Set((data ?? []).map((assignment) => assignment.user_id as string))]
  }

  const start = (page - 1) * pageSize
  let query = admin.from('profiles')
    .select('id,full_name,email,phone,department,position,avatar_url,role,account_status,created_at', { count: 'exact' })
    .order(sortFields[sort], { ascending, nullsFirst: false })
    .range(start, start + pageSize - 1)
  if (roleFilter) query = query.eq('role', roleFilter)
  if (statusFilter) query = query.eq('account_status', statusFilter)
  if (search) query = query.or(`full_name.ilike."%${search}%",email.ilike."%${search}%"`)
  if (areaUserIds) {
    if (!areaUserIds.length) return { users: [], total: 0, page, pageSize, stats: await getStats(admin, actorId) }
    query = query.in('id', areaUserIds)
  }

  const { data, error, count } = await query
  checkError(error, 'Could not load user records')
  const users = data ?? []
  const userIds = users.map((user) => user.id)
  const [assignmentResult, authResults] = await Promise.all([
    userIds.length
      ? admin.from('user_zone_assignments')
        .select('user_id,area_id,geographic_areas(id,name,code)')
        .in('user_id', userIds)
      : Promise.resolve({ data: [], error: null }),
    Promise.all(users.map((user) => admin.auth.admin.getUserById(user.id))),
  ])
  checkError(assignmentResult.error, 'Could not load user geographic assignments')
  const assignments = assignmentResult.data ?? []
  const byUser = new Map<string, Array<{ id: number; name: string; code: string }>>()
  for (const assignment of assignments as Array<{ user_id: string; geographic_areas: { id: number; name: string; code: string } | null }>) {
    if (!assignment.geographic_areas) continue
    const current = byUser.get(assignment.user_id) ?? []
    current.push(assignment.geographic_areas)
    byUser.set(assignment.user_id, current)
  }

  const detailedUsers = await Promise.all(users.map(async (user, index) => {
    const authResult = authResults[index]
    if (authResult.error) throw new HttpError(500, `Could not load sign-in information for ${user.full_name}.`)
    const authUser = authResult.data.user
    let avatarUrl: string | null = null
    if (user.avatar_url) {
      if (/^https:\/\//i.test(user.avatar_url)) avatarUrl = user.avatar_url
      else {
        const { data: signed, error: signedError } = await admin.storage.from('avatars').createSignedUrl(user.avatar_url, 600)
        if (signedError) throw new HttpError(500, `Could not load the profile picture for ${user.full_name}.`)
        avatarUrl = signed.signedUrl
      }
    }
    return {
      ...user,
      avatar_path: user.avatar_url,
      avatar_url: avatarUrl,
      areas: byUser.get(user.id) ?? [],
      last_sign_in_at: authUser.last_sign_in_at ?? null,
      invitation_status: authUser.email_confirmed_at ? 'accepted' : 'pending',
      email_confirmed_at: authUser.email_confirmed_at ?? null,
    }
  }))

  return { users: detailedUsers, total: count ?? 0, page, pageSize, stats: await getStats(admin, actorId) }
}

async function getStats(admin: SupabaseClient, actorId: string) {
  const { data, error } = await admin.rpc('admin_user_stats', { p_actor_id: actorId })
  checkError(error, 'Could not load user-management statistics')
  if (!data || typeof data !== 'object') throw new HttpError(500, 'The user statistics response was invalid.')
  return data
}

Deno.serve(async (request) => {
  const origin = request.headers.get('origin')
  if (request.method === 'OPTIONS') return response({}, 200, origin)
  if (origin && !allowedOrigins.has(origin)) return response({ error: 'Origin not allowed.' }, 403, origin)
  if (request.method !== 'POST') return response({ error: 'Use POST for account management requests.' }, 405, origin)

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
    if (!supabaseUrl || !anonKey || !serviceKey) throw new HttpError(500, 'Supabase function secrets are not configured.')

    const authorization = request.headers.get('Authorization')
    if (!authorization?.startsWith('Bearer ')) throw new HttpError(401, 'Sign in with an administrator account first.')

    const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } })
    const publicClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false, autoRefreshToken: false } })
    const callerClient = createClient(supabaseUrl, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authorization } },
    })
    const { data: callerData, error: callerError } = await callerClient.auth.getUser()
    if (callerError || !callerData.user) throw new HttpError(401, 'Your sign-in session is invalid or expired.')
    const actorId = callerData.user.id
    await assertAdmin(admin, actorId)

    let parsedBody: unknown
    try {
      parsedBody = await request.json()
    } catch {
      throw new HttpError(400, 'The request body must be valid JSON.')
    }
    if (!parsedBody || typeof parsedBody !== 'object' || Array.isArray(parsedBody)) {
      throw new HttpError(400, 'The request body must be a JSON object.')
    }
    const body = parsedBody as Record<string, unknown>
    const action = body.action
    const redirectTo = getRedirectUrl(origin)

    if (action === 'list') return response(await listUsers(admin, body, actorId), 200, origin)
    if (action === 'areas') {
      const { data, error } = await admin.from('geographic_areas').select('id,name,code').order('name')
      checkError(error, 'Could not load approved geographic zones')
      return response({ areas: data ?? [] }, 200, origin)
    }
    if (action === 'create') {
      const fullName = requireString(body.fullName, 'Full name', 120)
      const email = requireString(body.email, 'Email address', 254).toLowerCase()
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new HttpError(400, 'Enter a valid email address.')
      const role = parseRole(body.role)
      const areaIds = parseAreaIds(body.areaIds)
      await validateAreas(admin, role, 'pending', areaIds)
      const emailPattern = email.replace(/[\\%_]/g, '\\$&')
      const profileCheck = await admin.from('profiles').select('id').ilike('email', emailPattern).maybeSingle()
      checkError(profileCheck.error, 'Could not check whether the email address is already registered')
      if (profileCheck.data) throw new HttpError(409, 'An account already exists for this email address.')

      const { data: invited, error: inviteError } = await admin.auth.admin.inviteUserByEmail(email, {
        data: { full_name: fullName },
        redirectTo,
      })
      if (inviteError) throw new HttpError(400, `Invitation could not be sent: ${inviteError.message}`)
      if (!invited.user) throw new HttpError(500, 'Supabase did not return the invited user account.')

      const { error: saveError } = await admin.rpc('admin_apply_user_record', {
        p_actor_id: actorId,
        p_target_user_id: invited.user.id,
        p_full_name: fullName,
        p_phone: optionalString(body.phone, 'Contact number', 40),
        p_department: optionalString(body.department, 'Department', 120),
        p_position: optionalString(body.position, 'Position', 120),
        p_avatar_url: null,
        p_role: role,
        p_account_status: 'pending',
        p_area_ids: areaIds,
        p_is_invitation: true,
      })
      if (saveError) {
        const { error: cleanupError } = await admin.auth.admin.deleteUser(invited.user.id)
        const cleanup = cleanupError ? ` Cleanup also failed: ${cleanupError.message}` : ' The incomplete account was removed.'
        throw new HttpError(500, `The invitation was sent but profile setup failed: ${saveError.message}.${cleanup}`)
      }
      return response({ userId: invited.user.id, message: 'Invitation sent. The account will remain pending until setup is complete.' }, 201, origin)
    }

    if (action === 'update') {
      const targetId = requireUuid(body.userId, 'User ID')
      const fullName = requireString(body.fullName, 'Full name', 120)
      const role = parseRole(body.role)
      const status = parseStatus(body.accountStatus)
      const areaIds = parseAreaIds(body.areaIds)
      await validateAreas(admin, role, status, areaIds)

      const { data: current, error: currentError } = await admin
        .from('profiles')
        .select('id,role,account_status,avatar_url')
        .eq('id', targetId)
        .maybeSingle()
      checkError(currentError, 'Could not load the account to update')
      if (!current) throw new HttpError(404, 'The account no longer exists.')
      if (status === 'pending' && current.account_status !== 'pending') {
        throw new HttpError(400, 'Active accounts must be deactivated rather than returned to pending status.')
      }
      if (targetId === actorId && (current.role !== role || current.account_status !== status)) {
        throw new HttpError(400, 'You cannot change your own role or account status.')
      }
      const avatarPath = optionalString(body.avatarPath, 'Profile picture path', 500)
      if (avatarPath && !avatarPath.startsWith(`${targetId}/`) && avatarPath !== current.avatar_url) {
        throw new HttpError(400, 'The profile picture must belong to this user account.')
      }

      const { data: authData, error: authError } = await admin.auth.admin.getUserById(targetId)
      if (authError || !authData.user) throw new HttpError(500, 'Could not verify the account in Supabase Authentication.')
      if (current.account_status === 'pending' && status === 'inactive' && !authData.user.email_confirmed_at) {
        throw new HttpError(400, 'An incomplete invitation cannot be deactivated. Resend the invitation or wait until setup is complete.')
      }
      if (status === 'active' && !authData.user.email_confirmed_at) {
        throw new HttpError(400, 'This user must complete the invitation before the account can be activated.')
      }

      if (status === 'active' && current.account_status !== 'active') {
        const { error } = await admin.auth.admin.updateUserById(targetId, { ban_duration: 'none' })
        if (error) throw new HttpError(500, `Could not restore sign-in access: ${error.message}`)
      }

      const { error: saveError } = await admin.rpc('admin_apply_user_record', {
        p_actor_id: actorId,
        p_target_user_id: targetId,
        p_full_name: fullName,
        p_phone: optionalString(body.phone, 'Contact number', 40),
        p_department: optionalString(body.department, 'Department', 120),
        p_position: optionalString(body.position, 'Position', 120),
        p_avatar_url: avatarPath,
        p_role: role,
        p_account_status: status,
        p_area_ids: areaIds,
        p_is_invitation: false,
      })
      if (saveError) {
        let rollbackMessage = ''
        if (status === 'active' && current.account_status !== 'active') {
          const { error: rollbackError } = await admin.auth.admin.updateUserById(targetId, { ban_duration: '876000h' })
          if (rollbackError) rollbackMessage = ` Sign-in access rollback also failed: ${rollbackError.message}`
        }
        throw new HttpError(400, `${saveError.message}${rollbackMessage}`)
      }

      if (status === 'inactive') {
        const { error } = await admin.auth.admin.updateUserById(targetId, { ban_duration: '876000h' })
        if (error) throw new HttpError(502, `The account is inactive and protected by database permissions, but existing sessions could not be revoked: ${error.message}`)
      }
      return response({ message: 'Account changes saved.' }, 200, origin)
    }

    if (action === 'resend_invitation' || action === 'password_reset') {
      const targetId = requireUuid(body.userId, 'User ID')
      const { data: target, error: targetError } = await admin.from('profiles')
        .select('id,email,account_status')
        .eq('id', targetId)
        .maybeSingle()
      checkError(targetError, 'Could not load the target account')
      if (!target?.email) throw new HttpError(404, 'The target account or its email address was not found.')
      const { data: authData, error: authError } = await admin.auth.admin.getUserById(targetId)
      if (authError || !authData.user) throw new HttpError(500, 'Could not verify the target account in Supabase Authentication.')

      if (action === 'resend_invitation') {
        if (target.account_status !== 'pending' || authData.user.email_confirmed_at) {
          throw new HttpError(400, 'Only users with a pending, incomplete invitation can receive a new invitation.')
        }
        const { error } = await publicClient.auth.resend({
          type: 'signup',
          email: target.email,
          options: { emailRedirectTo: redirectTo },
        })
        if (error) throw new HttpError(400, `Invitation could not be resent: ${error.message}`)
        await audit(admin, actorId, targetId, 'invitation_resent', 'Resent the account setup email.')
        return response({ message: 'A new account setup email was sent.' }, 200, origin)
      }

      if (!authData.user.email_confirmed_at) {
        throw new HttpError(400, 'Password setup is available after the user accepts the account invitation.')
      }
      const { error } = await publicClient.auth.resetPasswordForEmail(target.email, { redirectTo })
      if (error) throw new HttpError(400, `Password reset email could not be sent: ${error.message}`)
      await audit(admin, actorId, targetId, 'password_reset_requested', 'Sent an administrator-initiated password reset email.')
      return response({ message: 'A password reset email was sent.' }, 200, origin)
    }

    throw new HttpError(400, 'Choose a supported account management action.')
  } catch (error) {
    const status = error instanceof HttpError ? error.status : 500
    const message = error instanceof Error ? error.message : 'Account management request failed.'
    return response({ error: message }, status, origin)
  }
})
