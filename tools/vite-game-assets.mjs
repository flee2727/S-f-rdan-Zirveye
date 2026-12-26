import { statSync } from 'node:fs';

const files = ['index.html', 'index.js', 'index.wasm', 'index.pck', 'index.audio.worklet.js'];

export function verifyGameAssets() {
  return {
    name: 'verify-godot-web-assets',
    buildStart() {
      for (const file of files) {
        const path = new URL(`../public/game/${file}`, import.meta.url);
        if (!statSync(path, { throwIfNoEntry: false })?.size) {
          this.error(`Godot Web dosyası eksik: public/game/${file}. npm run export:web ile yeniden oluştur.`);
        }
      }
    },
  };
}
