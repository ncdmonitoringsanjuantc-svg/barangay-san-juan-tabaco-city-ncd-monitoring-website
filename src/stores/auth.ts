import { defineStore } from 'pinia'
import { isSupabaseConfigured, supabase } from '../services/supabase'

export const useAuthStore = defineStore('auth', {
  state: () => ({
    loading: false,
    sessionReady: false,
    isAuthenticated: !isSupabaseConfigured,
    demoMode: !isSupabaseConfigured,
    accountStatus: 'active' as 'pending' | 'active' | 'inactive',
    profile: { full_name: 'Health Administrator', role: 'administrator' },
  }),
  actions: {
    async login(email: string, password: string) {
      this.loading = true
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
      this.isAuthenticated = Boolean(data.session)
      this.accountStatus = 'pending'
      if (data.session) {
        const { data: profile, error: profileError } = await supabase
          .from('profiles')
          .select('full_name, role, account_status, is_active')
          .eq('id', data.session.user.id)
          .maybeSingle()
        if (profileError) throw profileError
        if (profile) {
          this.profile = { full_name: profile.full_name, role: profile.role }
          this.accountStatus = profile.is_active ? profile.account_status : 'inactive'
        }
      }
      this.sessionReady = true
    },
    async logout() {
      await supabase?.auth.signOut()
      this.isAuthenticated = false
      this.accountStatus = 'inactive'
    },
  },
})
