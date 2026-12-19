import { defineConfig } from 'vitest/config'

// Throwaway, untracked: keeps the vite cache out of E:/GuildRoster's node_modules.
export default defineConfig({
  cacheDir: 'E:/Proofer/Scratch/wow-mage-macros/2026-12-16-addon-pushes/vite-cache',
  test: { include: ['tools/addon-preview/kos.test.ts'] },
})
