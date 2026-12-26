import { defineConfig } from 'vite';
import { verifyGameAssets } from './tools/vite-game-assets.mjs';

export default defineConfig({
  base: './',
  plugins: [verifyGameAssets()],
  build: { outDir: 'dist/web' },
  server: { host: '0.0.0.0', port: 3000 },
  preview: { host: '0.0.0.0', port: 3000 },
});
