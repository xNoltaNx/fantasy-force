import { defineConfig } from 'vitest/config'

// Throwaway, untracked: the review's trial merge. Keeps the vite cache in the review folder, out of the
// junctioned node_modules (it belongs to the rp-lines worktree).
export default defineConfig({
  cacheDir: 'E:/Proofer/Scratch/wow-mage-macros/2026-12-17-master-review/vite-cache',
})
