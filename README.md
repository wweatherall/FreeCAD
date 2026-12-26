# Slim FreeCAD for Napkin's web preview (built files)

Built from branch `claude/project-thread-u9h6tt` of this repo (commit ccb65efd6e), `deps/slim/`. That branch has the
source, the build scripts and the full notes (`deps/slim/README.md`), which are the corresponding source this
build must be offered with (LGPL). This branch only holds the built files.

| File | Raw | gzip -9 | brotli -q 11 |
|---|---|---|---|
| FreeCADCmd.wasm | 33.4 MB | 11.6 MB | 8.3 MB |
| FreeCADCmd.js | 0.2 MB | <0.1 MB | <0.1 MB |
| freecad.data (+ .data.js) | 3.5 MB | 0.6 MB | 0.4 MB |
| python.data (+ .data.js) | 8.2 MB | 1.8 MB | 1.3 MB |
| total | 45.3 MB | 14.1 MB | 10.1 MB |

The port it comes from loads FreeCAD.wasm 196 MB raw (~79 MB gzip) and ~96 MB compressed in all.

- Single-threaded, no SharedArrayBuffer, no JSPI: no cross-origin isolation headers, fine on GitHub Pages. Legacy
  wasm exceptions, so current Chrome, Firefox and Safari all load it (the port needed Chrome 137+ for JSPI).
- Every file is far under GitHub's 100 MB limit.
- Start-up in Node: the FreeCAD kernel is up in about 1 s; with Napkin's 184 worker files fetched and `serve`
  imported, about 4.5 s. William's five-panel door (51 ops) syncs in about 16 s.

## How to use

    const w = new Worker('fc/worker.js');           // this folder served as fc/, Napkin's worker files in worker/
    w.onmessage = (e) => { /* {ready}, {path, bytes}, "<reply>\n", or {error} */ };
    w.postMessage(JSON.stringify(request) + '\n');

worker.js fetches `../worker/files.json` (a JSON array of paths relative to `../worker/`), writes each file to
`/napkin/worker/<path>` in the wasm file system, and starts `serve.Worker()` with a connection object that has
`sendall` (napkin_web.py, inside freecad.data). Files written under a request's `outdir` or model folder are posted
as `{path, bytes}` before the reply that names them. Details: `deps/slim/README.md` on the source branch.

Known Napkin-side fix: guard `findObjects("TechDraw::DrawPage")` in `export.py` and `session.py` (TechDraw isn't
built); with that, the door replays 51/51 through worker.js.

Safari: python.data has `_theme: Theme` in `_colorize.py` commented out (Safari's BBQ wasm compiler breaks
Python's compile() on a type annotation inside a module-level `if`).
