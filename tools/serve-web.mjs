import { createServer } from 'node:http';
import { createReadStream } from 'node:fs';
import { access, readdir, stat } from 'node:fs/promises';
import { extname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

const root = fileURLToPath(new URL('../web/', import.meta.url));
const required = ['index.html', 'index.js', 'index.wasm', 'index.pck'];
const { values } = parseArgs({
  options: {
    host: { type: 'string', default: process.env.HOST || '0.0.0.0' },
    port: { type: 'string', default: process.env.PORT || '3000' },
    check: { type: 'boolean' },
  },
});

try {
  await Promise.all(required.map((name) => access(join(root, name))));
} catch {
  console.error('Web çıktısı eksik. Godot 4.3 ile npm run export:web çalıştır.');
  process.exit(1);
}

if (values.check) {
  console.log('Web çıktısı hazır. Statik yayın dizini: web/');
} else {
  const formats = {
    '.html': 'text/html; charset=utf-8',
    '.js': 'text/javascript; charset=utf-8',
    '.wasm': 'application/wasm',
    '.pck': 'application/octet-stream',
    '.png': 'image/png',
    '.txt': 'text/plain; charset=utf-8',
  };
  const files = new Set((await readdir(root, { withFileTypes: true }))
    .filter((entry) => entry.isFile() && formats[extname(entry.name)])
    .map((entry) => entry.name));

  const server = createServer(async (request, response) => {
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      response.writeHead(405, { Allow: 'GET, HEAD' }).end();
      return;
    }
    const path = request.url.split('?')[0];
    const name = path === '/' ? 'index.html' : path.slice(1);
    if (!files.has(name)) {
      response.writeHead(404).end();
      return;
    }
    try {
      const file = join(root, name);
      const info = await stat(file);
      response.writeHead(200, {
        'Content-Type': formats[extname(name)],
        'Content-Length': info.size,
        'X-Content-Type-Options': 'nosniff',
      });
      if (request.method === 'HEAD') response.end();
      else createReadStream(file).on('error', (error) => response.destroy(error)).pipe(response);
    } catch {
      response.writeHead(404).end();
    }
  });
  server.listen(Number(values.port), values.host, () => {
    console.log(`Sıfırdan Zirveye Web · http://${values.host}:${server.address().port}`);
  });
}
