import { defineStore } from 'pinia'
import { isSupabaseConfigured, supabase } from '../services/supabase'
import { isSystemRole, type SystemRole } from '../roleAccess'

interface AuthProfile {
  full_name: string
  email: string
  role: SystemRole
  phone: string | null
  department: string | null
  position: string | null
  avatar_url: string | null
}

export const useAuthStore = defineStore('auth', {
  state: () => ({
    loading: false,
    sessionReady: false,
    isAuthenticated: !isSupabaseConfigured,
    demoMode: !isSupabaseConfigured,
    activityLogWarning: '',
    accountStatus: 'active' as 'pending' | 'active' | 'inactive',
    userId: '',
    profile: {
      full_name: 'Health Administrator',
      email: '',
      role: 'administrator' as SystemRole,
      phone: null as string | null,
      department: null as string | null,
      position: null as string | null,
      avatar_url: null as string | null,
    } as AuthProfile,
  }),
  actions: {
    async login(email: string, password: string) {
      this.loading = true
      this.activityLogWarning = ''
      try {
        if (!supabase) {
          this.isAuthenticated = true
          this.profile.full_name = email.split('@')[0] || 'Health Administrator'
          return
        }
        const { error } = await supabase.auth.signInWithPassword({ email, password })
        if (error) throw error
        await this.restore()
        if (this.accountStatus !== 'active') {
          await supabase.auth.signOut()
          this.isAuthenticated = false
          throw new Error('Your account is pending administrator approval or has been deactivated. Contact your system administrator.')
        }
        await this.recordAuthActivity('login')
      } finally {
        this.loading = false
      }
    },
    async restore() {
      if (!supabase) {
        this.sessionReady = true
        return
      }
      const { data, error: sessionError } = await supabase.auth.getSession()
      if (sessionError) throw sessionError
      if (!data.session) {
        this.isAuthenticated = false
        this.accountStatus = 'inactive'
        this.userId = ''
        this.sessionReady = true
        return
      }

      const userId = data.session.user.id
      const [profileResult, roleResult] = await Promise.all([
        supabase
          .from('profiles')
          .select('full_name, email, phone, department, position, avatar_url, account_status, is_active')
          .eq('id', userId)
          .maybeSingle(),
        supabase.from('user_roles').select('role').eq('user_id', userId).maybeSingle(),
      ])
      if (profileResult.error) throw profileResult.error
      if (roleResult.error) throw roleResult.error
      if (!profileResult.data || !roleResult.data || !isSystemRole(roleResult.data.role)) {
        await supabase.auth.signOut()
        this.isAuthenticated = false
        this.accountStatus = 'inactive'
        this.userId = ''
        this.sessionReady = true
        throw new Error('Your account profile or role is unavailable. Contact your system administrator.')
      }

      const profile = profileResult.data
      this.userId = userId
      this.isAuthenticated = true
      this.profile = {
        full_name: profile.full_name,
        email: profile.email ?? data.session.user.email ?? '',
        role: roleResult.data.role,
        phone: profile.phone,
        department: profile.department,
        position: profile.position,
        avatar_url: profile.avatar_url,
      }
      this.accountStatus = profile.is_active ? profile.account_status : 'inactive'
      this.sessionReady = true
    },
    async logout() {
      this.activityLogWarning = ''
      if (supabase && this.userId && !this.demoMode) {
        await this.recordAuthActivity('logout')
      }
      await supabase?.auth.signOut()
      this.isAuthenticated = false
      this.accountStatus = 'inactive'
      this.userId = ''
    },
    async recordAuthActivity(action: 'login' | 'logout') {
      if (!supabase) return
      try {
        const { error } = await supabase.rpc('record_auth_activity', { p_action: action })
        if (error) throw error
        this.activityLogWarning = ''
      } catch {
        this.activityLogWarning = action === 'login'
          ? 'Your sign-in succeeded, but the login activity could not be recorded.'
          : 'You were signed out, but the logout activity could not be recorded.'
      }
    },
  },
})
