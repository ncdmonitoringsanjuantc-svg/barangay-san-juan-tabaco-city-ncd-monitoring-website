import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

Deno.serve(async (request) => {
  try {
    const authHeader = request.headers.get('Authorization') ?? ''
    const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
      auth: { persistSession: false },
    })
    const callerClient = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
      global: { headers: { Authorization: authHeader } },
    })
    const { data: caller } = await callerClient.auth.getUser()
    if (!caller.user) return new Response('Unauthorized', { status: 401 })
    const { data: profile } = await admin.from('profiles').select('role,is_active').eq('id', caller.user.id).single()
    if (!profile?.is_active || profile.role !== 'administrator') return new Response('Forbidden', { status: 403 })

    const body = await request.json()
    if (!body.email || !body.full_name || !body.role) return new Response('Missing fields', { status: 400 })
    const { data, error } = await admin.auth.admin.inviteUserByEmail(body.email)
    if (error) throw error
    await admin.from('profiles').upsert({ id: data.user.id, full_name: body.full_name, email: body.email, role: body.role, is_active: true })
    if (Array.isArray(body.area_ids)) {
      await admin.from('user_area_assignments').insert(body.area_ids.map((area_id: number) => ({ user_id: data.user.id, area_id })))
    }
    await admin.from('activity_logs').insert({ user_id: caller.user.id, action: 'invited_user', module: 'user_management', description: `Invited ${body.email}` })
    return Response.json({ id: data.user.id })
  } catch (error) {
    return Response.json({ error: error instanceof Error ? error.message : 'Provisioning failed' }, { status: 400 })
  }
})
