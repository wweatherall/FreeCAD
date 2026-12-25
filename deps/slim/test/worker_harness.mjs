// Runs worker.js in Node as if it were a Web Worker: self, importScripts, fetch over local files, postMessage.
import fs from 'node:fs'; import path from 'node:path'; import vm from 'node:vm'; import { createRequire } from 'node:module';
const [dir, napkinDir, reqFile] = process.argv.slice(2);   // dir = build output; napkinDir holds files.json + worker files
const require = createRequire(import.meta.url);
const root = path.dirname(dir);                            // page root: <root>/fc/worker.js, <root>/worker/...
const toFile = (u) => { const p = new URL(u).pathname; return p.startsWith('/worker/') ? path.join(napkinDir, p.slice(8)) : path.join(dir, path.basename(p)); };
const t0 = Date.now(); let ready = false; const got = { files: 0, bytes: 0, lines: [] };
const ctx = {
  console, crypto: globalThis.crypto, navigator: { languages: ['en-US'], language: 'en-US', userAgent: 'node' }, setTimeout, setInterval, clearInterval, performance, URL, TextDecoder, TextEncoder, WebAssembly, Uint8Array,
  location: new URL('http://x/fc/worker.js?watch=/out'), Buffer,
  fetch: async (u) => { const f = toFile(String(u)); console.error('[harness] fetch', String(u)); try { return new Response(fs.readFileSync(f), { headers: { 'content-type': f.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream' } }); } catch (e) { console.error('[harness] missing', f); return new Response('', { status: 404 }); } },
  Response,
  importScripts: (...urls) => { for (const u of urls) vm.runInContext(fs.readFileSync(toFile(u), 'utf8'), ctx, { filename: u }); },
  postMessage: (m) => {
    if (m && m.ready) { ready = true; console.error(`[harness] ready after ${Date.now() - t0} ms`); send(); }
    else if (m && m.error) { console.error('[harness] ERROR', m.error); process.exit(1); }
    else if (m && m.path) { got.files++; got.bytes += m.bytes.length; }
    else if (typeof m === 'string') { got.lines.push(m); const r = JSON.parse(m); console.error(`[harness] reply ${r.cmd} ok=${r.ok} ${r.error || ''} (files so far ${got.files}, ${got.bytes} bytes) at ${Date.now() - t0} ms`); if (r.cmd === 'sync') { const ops = r.result.ops; console.error(`[harness] sync: ${ops.filter(o => o.status === 'ok').length}/${ops.length} ok`); process.exit(0); } }
  },
};
ctx.self = ctx; vm.createContext(ctx);
function send() { for (const line of fs.readFileSync(reqFile, 'utf8').split('\n').filter(Boolean)) ctx.onmessage({ data: line + '\n' }); }
ctx.importScripts('http://x/fc/worker.js');
