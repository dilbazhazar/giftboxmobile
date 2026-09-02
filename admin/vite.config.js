import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// Yerelde panelin karşısına canlı API'yi koyar; üretimde nginx aynı yolları
// kendisi vekiller, bu blok hiç devreye girmez.
export default defineConfig({
  plugins: [react()],
  server: {
    proxy: {
      '/api': {
        target: 'https://backend-cti.dropgiftbox.com',
        changeOrigin: true,
      },
      '/media': {
        target: 'https://backend-cti.dropgiftbox.com',
        changeOrigin: true,
      },
    },
  },
})
