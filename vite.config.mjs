import { defineConfig } from 'vite';
import { verifyGameAssets } from './tools/vite-game-assets.mjs';
import { fileURLToPath } from 'node:url';

export default defineConfig({
  base: './',
  plugins: [verifyGameAssets()],
  build: {
    outDir: 'dist/web',
    rollupOptions: {
      input: {
        main: fileURLToPath(new URL('./index.html', import.meta.url)),
        features: fileURLToPath(new URL('./features.html', import.meta.url)),
        play: fileURLToPath(new URL('./play.html', import.meta.url)),
      },
    },
  },
  server: { host: '0.0.0.0', port: 3000 },
  preview: { host: '0.0.0.0', port: 3000 },
});
