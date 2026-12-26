# Slim headless FreeCAD for WebAssembly (Napkin play-only preview)

A cut-down build of this port for a static-site preview of Napkin: FreeCADCmd (no GUI) with only Part, PartDesign,
Sketcher, Materials and Draft, no saving or exports beyond what the worker does in memory.

Changes from the port (all behind `-DFREECAD_WASM_SLIM=ON`, default OFF, so the full build is unchanged):
- No translations: skips Qt LinguistTools and the App translation resource.
- Legacy wasm exceptions and no JSPI: a headless kernel needs no nested event loops, and legacy wasm-EH runs in
  Firefox and Safari as well as Chrome.
- Part leaves out STEP and IGES (`FC_WASM_SLIM`): the import/export functions throw, so OCCT's STEP/IGES
  toolkits stay unlinked.
- `cMake/FindOCC.cmake` skips TKExpress under Emscripten (OCCT never builds it there; FreeCAD uses none of it).

Dependencies are all built from source here (the port's own prefixes aren't published). Order:

    export TC=/opt/tc          # anywhere with ~25 GB free
    deps/slim/fetch.sh         # emsdk 4.0.12 + sources, all from GitHub
    deps/slim/qt-host.sh       # host Qt tools (moc, rcc...)
    deps/slim/qt-wasm.sh       # QtCore, Concurrent, Network, Xml for wasm (static, single thread)
    deps/slim/python.sh        # CPython 3.14.4, bundled libmpdec, no test modules, -Os
    deps/slim/smalldeps.sh     # fmt, yaml-cpp, xerces-c, boost
    deps/slim/icu.sh           # ICU 77.1, data trimmed to root + en (~1 MB)
    deps/slim/occt.sh          # OCCT 7.9.3 static, no Draw/DETools/OpenGL, no OCC_CONVERT_SIGNALS
    deps/slim/build-freecad.sh # configure, build FreeCADCmd, pack data, write sizes.md into $TC/fc-slim-out

Notes:
- OCC_CONVERT_SIGNALS is off for wasm: its setjmp inside try blocks makes clang emit invalid br_tables with wasm
  setjmp + legacy wasm exceptions (ShapeUpgrade_ShapeDivide fails validation even at -O0).
- Safari: its baseline wasm compiler (BBQ) breaks Python's `compile()` on a type annotation inside a module-level
  `if`. pack.sh comments out the stdlib's only one, `_theme: Theme` in `_colorize.py` (it never runs).
- FreeType must be emscripten's `freetype-legacysjlj` port (wasm setjmp), or the link fails on emscripten_longjmp.
- Python3_EXECUTABLE is CPython's own native build-python (FreeCAD's FindPython wants the same version as the
  wasm libpython).
- `.github/workflows/napkin-slim-wasm.yml` runs the same scripts on a GitHub runner.

Licences: FreeCAD (LGPL-2.1+), OCCT (LGPL-2.1 with exception), Qt (LGPL-3), CPython (PSF), ICU (Unicode), Xerces
(Apache-2.0), Boost (BSL-1.0), fmt and yaml-cpp (MIT), Eigen (MPL-2.0), FreeType (FTL), HarfBuzz (MIT). Anyone
hosting the build must offer this source and these scripts beside it.

## Using it in Napkin's web page (worker.js)

The output folder (`$TC/fc-slim-out`) holds `FreeCADCmd.js`, `FreeCADCmd.wasm`, `python.data(.js)` (trimmed CPython
stdlib), `freecad.data(.js)` (FreeCAD's own Python: Part, PartDesign, Sketcher, Material, Draft, plus stand-ins for
PySide/FreeCADGui/Draft_rc and `napkin_web.py`) and `worker.js`. Serve the folder as-is; no special headers are
needed (single-threaded, no SharedArrayBuffer, no JSPI). Start it with `new Worker('<folder>/worker.js')`.

Napkin's own Python is not in the build. At start-up worker.js fetches `../worker/files.json` (relative to
worker.js): a JSON array of paths relative to `../worker/`, e.g. `["serve.py", "scenario/context.py"]`, or
`{"files": [...]}`. Each file is fetched from `../worker/<path>` and written to `/napkin/worker/<path>` in the wasm
file system (a path starting `../` lands beside it, e.g. `../materials/x` -> `/napkin/materials/x`). Then
`napkin_web.start()` imports `serve` and makes one `serve.Worker()` with a connection object that has `sendall`.

Messages (the protocol of napkin's web-preview branch, web/napkin_worker.js):
- page -> worker: one JSON request line, as a string.
- worker -> page: `{ready: true}` once; `{path, bytes}` for each new or changed file under a request's `outdir` or
  model folder (or `?watch=/dir` on worker.js's URL), sent before the reply that names it, `bytes` a Uint8Array
  with its buffer transferred; `"<one JSON reply>\n"` per reply; `{error}` if start-up fails.
- Every 500 ms worker.js calls `napkin_web.tick()`, which runs `Worker.save_pending()` like serve.py's timer.

Napkin-side fixes still needed (found running the five-panel door through this build):
- `export.py` and `session.py` call `doc.findObjects("TechDraw::DrawPage")` in sync and save; with TechDraw not
  built FreeCAD raises `No module named 'TechDraw'`. Guard them (no TechDraw -> no pages). With that guard the
  door replays 51/51 ops through worker.js in Node, 18 files sent before the sync reply.
- `subprocess` and `fcntl` import fine here (CPython's wasm build has both); only `subprocess.Popen` (the save
  check) fails, so the preview should skip the save check.

Tests: `test/run.mjs <out> <file.py>` runs Python in the kernel under Node (`NAPKIN=<napkin checkout>` mounts it
at /napkin); `test/worker_harness.mjs <out> <napkin worker dir with files.json> <requests.jsonl>` runs worker.js as
a Web Worker would. `wasmsize.py` attributes a `--profiling-funcs` wasm's code to libraries.
