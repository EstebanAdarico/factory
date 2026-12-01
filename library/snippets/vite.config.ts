/// <reference types="vitest/config" />
// Origen: proyecto almacen. Proxy de /api configurable para editar la web en local contra cualquier backend.
// frontend/.env.local (fuera de git):
//   API_TARGET=https://<tu-app>.up.railway.app   API_AUTH=usuario:clave
// Sin .env.local → backend local en http://localhost:8000.
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import { defineConfig, loadEnv } from 'vite'

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const target = env.API_TARGET || 'http://localhost:8000'
  const headers = env.API_AUTH ? { Authorization: 'Basic ' + Buffer.from(env.API_AUTH).toString('base64') } : undefined
  return {
    plugins: [react(), tailwindcss()],
    server: { host: '0.0.0.0', port: 5173, proxy: { '/api': { target, changeOrigin: true, secure: true, headers } } },
    test: { environment: 'jsdom', setupFiles: ['./src/test/setup.ts'], globals: true, css: false },
  }
})
