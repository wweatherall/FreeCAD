#!/usr/bin/env bash
# Stage FreeCADCmd + data packs into $OUT and measure. Packs: freecad.data (FreeCAD's Python: Ext + the five Mods,
# Napkin's wood cards are installed at run time) and python.data (a trimmed CPython 3.14 stdlib).
set -euo pipefail
: "${TC:=/opt/tc}"; HERE="$(cd "$(dirname "$0")" && pwd)"; source "$HERE/env.sh"
B=${B:-$TC/src/fc-slim}; OUT=${OUT:-$TC/fc-slim-out}; FP=$EMSDK/upstream/emscripten/tools/file_packager.py
rm -rf "$OUT"; mkdir -p "$OUT"; ST=$(mktemp -d)
cp "$B/bin/FreeCADCmd.js" "$B/bin/FreeCADCmd.wasm" "$HERE/web/worker.js" "$OUT/"
# FreeCAD's Python tree, minus GUI-only files, tests, icons and translations.
mkdir -p "$ST/fc/freecad"; cp -r "$B/Ext" "$ST/fc/freecad/"; mkdir -p "$ST/fc/freecad/Mod"
for m in Part PartDesign Sketcher Material Draft; do
  [ -d "$B/Mod/$m" ] && cp -r "$B/Mod/$m" "$ST/fc/freecad/Mod/"
done
find "$ST/fc" \( -name '__pycache__' -o -iname 'tests' -o -iname '*tests' -o -name 'Resources' -o -name 'translations' \
  -o -name 'InitGui.py' \
  -o -name '*Gui.py' -o -name '*.qrc' -o -name '*.ts' -o -name '*.qm' -o -name '*.svg' -o -name '*.ui' -o -name '*.png' \) \
  -prune -exec rm -rf {} + 2>/dev/null || true
# Data files FreeCAD looks for under <home>/share: material cards and models (Part needs the default material),
# PartDesign's hole tables, the licence pages.
cp -r "$B/share" "$ST/fc/freecad/"
# No Qt bindings here: Draft imports PySide at module level, so ship a small stand-in on sys.path (/freecad/lib).
mkdir -p "$ST/fc/freecad/lib"; cp -r "$HERE/pyside-stub/PySide" "$HERE/pyside-stub/Draft_rc.py" "$HERE/pyside-stub/FreeCADGui.py" "$HERE/web/napkin_web.py" "$ST/fc/freecad/lib/"
python3 "$FP" "$OUT/freecad.data" --preload "$ST/fc/freecad@/freecad" --js-output="$OUT/freecad.data.js" 2>/dev/null
# Trimmed stdlib.
L=$TC/python-wasm/lib/python3.14; mkdir -p "$ST/py/lib"; cp -r "$L" "$ST/py/lib/"
( cd "$ST/py/lib/python3.14" && rm -rf test idlelib tkinter turtledemo turtle.py ensurepip lib2to3 pydoc_data venv \
  sqlite3 curses dbm unittest/test ctypes/test distutils __phello__ _pyrepl wsgiref xmlrpc multiprocessing \
  asyncio concurrent email/test site-packages pydoc.py doctest.py && find . -name '__pycache__' -prune -exec rm -rf {} + )
# Safari's baseline wasm compiler (BBQ) breaks Python's compile() on a type annotation inside a module-level `if`;
# the stdlib's only one is `_theme: Theme` under `if False:` in _colorize.py (never runs). Make it a comment.
sed -i 's/^    _theme: Theme$/    # _theme: Theme  (commented out: Safari BBQ wasm bug)/' "$ST/py/lib/python3.14/_colorize.py"
grep -q "^    # _theme: Theme" "$ST/py/lib/python3.14/_colorize.py" || { echo "_colorize.py patch did not apply" >&2; exit 1; }
python3 "$FP" "$OUT/python.data" --preload "$ST/py/lib@/lib" --js-output="$OUT/python.data.js" 2>/dev/null
rm -rf "$ST"
# Sizes.
cd "$OUT"
{ echo "| File | Raw | gzip -9 | brotli -q 11 |"; echo "|---|---|---|---|"
  for f in FreeCADCmd.wasm FreeCADCmd.js freecad.data python.data; do
    r=$(stat -c %s "$f"); g=$(gzip -9 -c "$f" | wc -c); b=$(brotli -q 11 -c "$f" 2>/dev/null | wc -c || echo 0)
    printf "| %s | %.1f MB | %.1f MB | %.1f MB |\n" "$f" $(echo "$r/1000000" | bc -l) $(echo "$g/1000000" | bc -l) $(echo "$b/1000000" | bc -l)
  done; } > sizes.md
cat sizes.md
