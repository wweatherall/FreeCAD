// Node smoke test for the slim FreeCADCmd: loads the data packs, starts the kernel, runs a Python file.
import fs from 'node:fs'; import path from 'node:path'; import vm from 'node:vm'; import { createRequire } from 'node:module';
const dir = process.argv[2], pyFile = process.argv[3];
const require = createRequire(import.meta.url);
const Module = {
  arguments: [], noInitialRun: false,
  locateFile: (p) => path.join(dir, p),
  print: (t) => console.log(t), printErr: (t) => console.error(t),
  preRun: [ (M) => { if (process.env.NAPKIN) { M.FS.mkdir('/napkin'); M.FS.mount(M.FS.filesystems.NODEFS, { root: process.env.NAPKIN }, '/napkin'); } M.ENV.FREECAD_WASM_KERNEL = '1'; M.ENV.PYTHONHOME = '/'; M.ENV.HOME = '/home/web'; } ],
};
for (const pack of ['python.data.js', 'freecad.data.js']) {
  const ctx = { Module, require, process, console, __dirname: dir, setTimeout, fetch, Buffer, location: undefined };
  vm.runInNewContext(fs.readFileSync(path.join(dir, pack), 'utf8'), ctx, { filename: pack });
}
const createFreeCAD = require(path.join(dir, 'FreeCADCmd.js'));
const t0 = Date.now();
const M = await createFreeCAD(Module);
console.error(`[test] kernel up in ${Date.now() - t0} ms`);
const code = fs.readFileSync(pyFile, 'utf8');
const rc = M.ccall('freecad_run_python', 'number', ['string'], [code]);
console.error(`[test] python rc=${rc} total ${Date.now() - t0} ms`);
process.exit(rc);
