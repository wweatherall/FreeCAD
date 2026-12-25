#!/usr/bin/env bash
# OCCT 7.9.3 static for wasm: no Draw, no DETools (OCCT forces it off under Emscripten), no OpenGL/FreeType/TBB.
set -euo pipefail
: "${TC:=/opt/tc}"; source "$(dirname "$0")/env.sh"; J=${J:-4}
cd "$TC/src"
# No OCC_CONVERT_SIGNALS under Emscripten: OCC_CATCH_SIGNALS puts setjmp inside try blocks, and clang turns wasm
# setjmp + legacy wasm exceptions into invalid br_tables there (ShapeUpgrade_ShapeDivide fails validation even at -O0).
# wasm has no signals to convert anyway.
grep -q "if (NOT EMSCRIPTEN)" OCCT-7_9_3/adm/cmake/occt_defs_flags.cmake || \
  sed -i 's/^  add_definitions(-DOCC_CONVERT_SIGNALS)$/  if (NOT EMSCRIPTEN)\n    add_definitions(-DOCC_CONVERT_SIGNALS)\n  endif()/' OCCT-7_9_3/adm/cmake/occt_defs_flags.cmake
emcmake cmake -S OCCT-7_9_3 -B occt-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$TC/occt-wasm \
 -DBUILD_LIBRARY_TYPE=Static -DCMAKE_C_FLAGS="$EMFLAGS" -DCMAKE_CXX_FLAGS="$EMFLAGS" \
 -DCMAKE_CXX_FLAGS_RELEASE="-Os -DNDEBUG" -DCMAKE_C_FLAGS_RELEASE="-Os -DNDEBUG" \
 -DBUILD_MODULE_Draw=OFF -DBUILD_MODULE_DETools=OFF -DBUILD_DOC_Overview=OFF -DBUILD_SAMPLES_QT=OFF \
 -DUSE_OPENGL=OFF -DUSE_GLES2=OFF -DUSE_FREETYPE=OFF -DUSE_TK=OFF -DUSE_FREEIMAGE=OFF -DUSE_RAPIDJSON=OFF \
 -DUSE_DRACO=OFF -DUSE_TBB=OFF -DUSE_VTK=OFF -DUSE_FFMPEG=OFF -DUSE_OPENVR=OFF -DUSE_XLIB=OFF -DUSE_D3D=OFF
ninja -C occt-build -j$J install
