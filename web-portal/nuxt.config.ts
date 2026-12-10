export default defineNuxtConfig({
  compatibilityDate: '2024-11-01',
  devtools: { enabled: false },
  runtimeConfig: {
    public: {
      apiBase: process.env.NUXT_PUBLIC_API_BASE || 'http://localhost:8081',
      wsBase: process.env.NUXT_PUBLIC_WS_BASE || 'ws://localhost:8081'
    }
  },
  app: {
    head: {
      title: 'Chronos Realm 2D — Web Portal',
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' }
      ]
    }
  }
})
