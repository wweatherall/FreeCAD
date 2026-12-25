#!/usr/bin/env bash
# QtCore/Concurrent/Network/Xml 6.11.1 for wasm, single-thread, wasm exceptions, no GUI.
set -euo pipefail
: "${TC:=/opt/tc}"
source "$(dirname "$0")/env.sh"
S=${TC}/src/qt; J=${J:-4}
cmake -S $S/qtbase-6.11.1 -B $S/wasm-build -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel \
  -DCMAKE_TOOLCHAIN_FILE=$EMSDK/upstream/emscripten/cmake/Modules/Platform/Emscripten.cmake \
  -DQT_HOST_PATH=${TC}/qt-host -DCMAKE_INSTALL_PREFIX=${TC}/qt-wasm -DBUILD_SHARED_LIBS=OFF \
  -DQT_BUILD_EXAMPLES=OFF -DQT_BUILD_TESTS=OFF -DFEATURE_gui=OFF -DFEATURE_widgets=OFF -DFEATURE_sql=OFF \
  -DFEATURE_testlib=OFF -DFEATURE_dbus=OFF -DFEATURE_icu=OFF -DFEATURE_network=ON -DFEATURE_xml=ON \
  -DFEATURE_concurrent=ON -DFEATURE_wasm_exceptions=ON -DFEATURE_thread=OFF -DFEATURE_openssl=OFF \
  -DFEATURE_printsupport=OFF -DFEATURE_wasm_simd128=OFF > $S/wasm-cfg.log 2>&1 || { tail -40 $S/wasm-cfg.log; exit 1; }
ninja -C $S/wasm-build -j$J install > $S/wasm-build.log 2>&1 || { grep -m5 -B2 -A10 "error:" $S/wasm-build.log; tail -20 $S/wasm-build.log; exit 1; }
echo QT WASM DONE
