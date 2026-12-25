#!/usr/bin/env bash
# CPython 3.14.4 for wasm (bundled libmpdec; bytereef.org isn't reachable here), then assemble ${TC}/python-wasm.
set -euo pipefail
: "${TC:=/opt/tc}"
source "$(dirname "$0")/env.sh"
cd ${TC}/src/cpython-3.14.4
export CFLAGS_EXTRA=""
python3 Platforms/emscripten configure-host --host-runner "$(ls -d ${TC}/emsdk/node/*/bin/node | head -1)" -- --without-system-libmpdec --disable-test-modules OPT="-DNDEBUG -Os"
python3 Platforms/emscripten make-host
PYSRC=$PWD; XB=$PYSRC/cross-build/wasm32-emscripten/build/python; OUT=${TC}/python-wasm
rm -rf $OUT; mkdir -p $OUT/include/python3.14 $OUT/lib
cp -r Include/. $OUT/include/python3.14/; cp $XB/pyconfig.h $OUT/include/python3.14/
cp $XB/libpython3.14.a $OUT/lib/
cp cross-build/wasm32-emscripten/prefix/lib/*.a $OUT/lib/ || true
find $XB -name 'libmpdec.a' -o -name 'libexpat.a' -o -name 'libHacl_*.a' | xargs -I{} cp {} $OUT/lib/
mkdir -p $OUT/lib/python3.14; cp -r Lib/. $OUT/lib/python3.14/
find $XB -name '_sysconfigdata*.py' -exec cp {} $OUT/lib/python3.14/ \;
emar rcs $OUT/lib/libhacl.a $(find $XB/Modules/_hacl -name "*.o")
ls $OUT/lib; echo PY DONE
