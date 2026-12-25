#!/usr/bin/env bash
# Configure the slim headless FreeCAD for wasm (Napkin play-only preview).
set -euo pipefail
: "${TC:=/opt/tc}"
source "$(dirname "$0")/env.sh"
embuilder build freetype-legacysjlj harfbuzz >/dev/null
TC=${TC}; SY=$EMSDK/upstream/emscripten/cache/sysroot; PY=$TC/python-wasm
SRC=${SRC:-$(cd "$(dirname "$0")/../.." && pwd)}; B=${B:-$TC/src/fc-slim}
PYLIBS="$PY/lib/libhacl.a;$PY/lib/libmpdec.a;$PY/lib/libffi.a;$PY/lib/libexpat.a;$TC/icu-wasm/lib/libicudata.a"
emcmake cmake -S "$SRC" -B "$B" -G Ninja -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_BUILD_TYPE=MinSizeRel \
  -DFREECAD_WASM_SLIM=ON -DCMAKE_INSTALL_PREFIX=$TC/fc-slim-dist \
  -DCMAKE_FIND_ROOT_PATH="$TC/qt-wasm;$TC/occt-wasm;$TC/xerces-wasm;$TC/fmt-wasm;$TC/yaml-wasm;$PY;$TC/boost-wasm;$TC/icu-wasm;$TC" \
  -DCMAKE_CXX_FLAGS="$EMFLAGS -DEIGEN_DONT_VECTORIZE -DBOOST_STACKTRACE_USE_NOOP" -DCMAKE_C_FLAGS="$EMFLAGS" \
  -DCMAKE_CXX_FLAGS_MINSIZEREL="-Os -DNDEBUG" -DCMAKE_C_FLAGS_MINSIZEREL="-Os -DNDEBUG" \
  -DFREECAD_QT_MAJOR_VERSION=6 -DQt6_DIR=$TC/qt-wasm/lib/cmake/Qt6 -DQT_HOST_PATH=$TC/qt-host \
  -DPython3_EXECUTABLE=$TC/src/cpython-3.14.4/cross-build/build/python -DPython3_INCLUDE_DIR=$PY/include/python3.14 -DPython3_LIBRARY=$PY/lib/libpython3.14.a \
  "-DFREECAD_WASM_EXTRA_LINK_LIBS=$PYLIBS" \
  -DBoost_USE_STATIC_LIBS=ON -DBoost_USE_STATIC_RUNTIME=ON -DBoost_DIR=$TC/boost-wasm/lib/cmake/Boost-1.86.0 -DEIGEN3_INCLUDE_DIR=/usr/include/eigen3 \
  -DXercesC_INCLUDE_DIR=$TC/xerces-wasm/include -DXercesC_LIBRARY=$TC/xerces-wasm/lib/libxerces-c.a \
  -Dfmt_DIR=$TC/fmt-wasm/lib/cmake/fmt -DOpenCASCADE_DIR=$TC/occt-wasm/lib/cmake/opencascade \
  -Dyaml-cpp_DIR=$TC/yaml-wasm/lib/cmake/yaml-cpp -DICU_ROOT=$TC/icu-wasm \
  -DZLIB_INCLUDE_DIR=$SY/include -DZLIB_LIBRARY=$SY/lib/wasm32-emscripten/libz.a \
  -DBUILD_GUI=OFF -DBUILD_PART=ON -DBUILD_PART_DESIGN=ON -DBUILD_SKETCHER=ON -DBUILD_MATERIAL=ON -DBUILD_DRAFT=ON \
  -DBUILD_SPREADSHEET=OFF -DBUILD_START=OFF -DBUILD_MEASURE=OFF -DBUILD_MESH=OFF -DBUILD_MESH_PART=OFF \
  -DBUILD_IMPORT=OFF -DBUILD_BIM=OFF -DBUILD_CAM=OFF -DBUILD_FEM=OFF -DBUILD_TECHDRAW=OFF -DBUILD_ASSEMBLY=OFF \
  -DBUILD_ROBOT=OFF -DBUILD_SURFACE=OFF -DBUILD_POINTS=OFF -DBUILD_INSPECTION=OFF -DBUILD_REVERSEENGINEERING=OFF \
  -DBUILD_OPENSCAD=OFF -DBUILD_PLOT=OFF -DBUILD_SHOW=OFF -DBUILD_TUX=OFF -DBUILD_WEB=OFF -DBUILD_HELP=OFF \
  -DBUILD_ADDONMGR=OFF -DBUILD_JTREADER=OFF -DBUILD_TEST=OFF -DBUILD_FLAT_MESH=OFF -DBUILD_IDF=OFF -DBUILD_MATERIAL_EXTERNAL=OFF \
  -DBUILD_DYNAMIC_LINK_PYTHON=OFF -DENABLE_DEVELOPER_TESTS=OFF -DFREECAD_USE_PYSIDE=OFF -DFREECAD_USE_SHIBOKEN=OFF \
  -DFREECAD_USE_PCL=OFF -DFREECAD_USE_FREETYPE=ON -DFREETYPE_INCLUDE_DIR_ft2build=$SY/include/freetype2 -DFREETYPE_INCLUDE_DIR_freetype2=$SY/include/freetype2 -DFREETYPE_LIBRARY=$SY/lib/wasm32-emscripten/libfreetype-legacysjlj.a -DHARFBUZZ_INCLUDE_DIR=$SY/include/harfbuzz -DHARFBUZZ_LIBRARY=$SY/lib/wasm32-emscripten/libharfbuzz.a -DFREECAD_USE_PYBIND11=OFF -DFREECAD_USE_EXTERNAL_ONDSELSOLVER=OFF "$@"
