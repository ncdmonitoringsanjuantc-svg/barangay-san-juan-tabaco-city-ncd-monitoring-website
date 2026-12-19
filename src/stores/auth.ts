import { defineStore } from 'pinia'
import { isSupabaseConfigured, supabase } from '../services/supabase'

export const useAuthStore = defineStore('auth', {
  state: () => ({
    loading: false,
    sessionReady: false,
    isAuthenticated: !isSupabaseConfigured,
    demoMode: !isSupabaseConfigured,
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
      } finally {
        this.loading = false
      }
    },
    async restore() {
      if (!supabase) {
        this.sessionReady = true
        return
      }
      const { data } = await supabase.auth.getSession()
      this.isAuthenticated = Boolean(data.session)
      if (data.session) {
        const { data: profile } = await supabase
          .from('profiles')
          .select('full_name, role')
          .eq('id', data.session.user.id)
          .maybeSingle()
        if (profile) this.profile = profile as typeof this.profile
      }
      this.sessionReady = true
    },
    async logout() {
      await supabase?.auth.signOut()
      this.isAuthenticated = false
    },
  },
})
