// Prepare an isolated static-host preview from an already exported Godot Web build.
// Preserve the original export; hosts with per-file limits receive split PCK parts.
import { mkdir, readFile, writeFile, copyFile } from 'node:fs/promises';
import { gzipSync } from 'node:zlib';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const [input, output] = process.argv.slice(2);
if (!input || !output || path.resolve(input) === path.resolve(output)) {
  throw new Error('Usage: node scripts/prepare_web16.mjs <export directory> <new output directory>');
}
await mkdir(output, { recursive: true });
const noticesDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../assets/third_party_notices');
for (const name of ['GODOT_LICENSE.txt', 'KENNEY_TINY_TOWN_LICENSE.txt', 'KENNEY_TINY_DUNGEON_LICENSE.txt', 'PIXELIFY_SANS_OFL.txt', 'ATKINSON_HYPERLEGIBLE_OFL.txt', 'THIRD_PARTY_NOTICES.txt']) {
  await copyFile(path.join(noticesDir, name), path.join(output, name));
}
for (const name of ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'index.icon.png', 'index.apple-touch-icon.png', 'index.png']) {
  try { await copyFile(path.join(input, name), path.join(output, name)); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
}
const wasm = await readFile(path.join(input, 'index.wasm'));
const pck = await readFile(path.join(input, 'index.pck'));
await writeFile(path.join(output, 'index.wasm.gz'), gzipSync(wasm, { level: 9 }));
const partSize = 16 * 1024 * 1024;
const parts = [];
for (let offset = 0; offset < pck.length; offset += partSize) {
  const name = `index.pck.part${parts.length}`;
  await writeFile(path.join(output, name), pck.subarray(offset, offset + partSize));
  parts.push(name);
}
const loader = `(() => {
  const originalFetch = window.fetch.bind(window);
  window.fetch = async (input, options) => {
    const url = new URL(typeof input === 'string' ? input : input.url || String(input), location.href);
    if (url.origin !== location.origin) return originalFetch(input, options);
    if (url.pathname.endsWith('/index.wasm')) {
      if (typeof DecompressionStream === 'undefined') throw new Error('Actualiza tu navegador para cargar el juego.');
      url.pathname += '.gz';
      const response = await originalFetch(url.href, options);
      if (!response.ok) throw new Error('No se pudo descargar el motor: ' + response.status);
      return new Response(response.body.pipeThrough(new DecompressionStream('gzip')), {headers: {'Content-Type':'application/wasm'}});
    }
    if (url.pathname.endsWith('/index.pck')) {
      const responses = await Promise.all(${JSON.stringify(parts)}.map(name => originalFetch(new URL(name, url).href, options)));
      if (responses.some(response => !response.ok)) throw new Error('No se pudo descargar el contenido del juego.');
      const chunks = await Promise.all(responses.map(response => response.arrayBuffer()));
      return new Response(new Blob(chunks), {headers: {'Content-Type':'application/octet-stream', 'Content-Length':String(${pck.length})}});
    }
    return originalFetch(input, options);
  };
})();`;
await writeFile(path.join(output, 'compressed-engine.js'), loader);
let html = await readFile(path.join(input, 'index.html'), 'utf8');
if (!html.includes('<script src="index.js"></script>')) throw new Error('Godot loader tag not found');
html = html.replace('lang="en"', 'lang="es"').replace('<script src="index.js"></script>', '<script src="compressed-engine.js"></script>\n\t\t<script src="index.js"></script>');
await writeFile(path.join(output, 'index.html'), html);
console.log(JSON.stringify({ pckBytes: pck.length, parts, wasmBytes: wasm.length }));
