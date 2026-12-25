#!/usr/bin/env bash
# Small wasm deps: fmt, yaml-cpp, xerces-c, boost. Same flags as OCCT.
set -euo pipefail
: "${TC:=/opt/tc}"
source "$(dirname "$0")/env.sh"
S=${TC}/src; J=${J:-4}
FL="$EMFLAGS"
emcmake cmake -S $S/fmt-11.1.4 -B $S/b-fmt -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel -DCMAKE_INSTALL_PREFIX=${TC}/fmt-wasm \
  -DFMT_TEST=OFF -DFMT_DOC=OFF -DCMAKE_CXX_FLAGS="$FL" && ninja -C $S/b-fmt -j$J install
emcmake cmake -S $S/yaml-cpp-0.8.0 -B $S/b-yaml -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel -DCMAKE_INSTALL_PREFIX=${TC}/yaml-wasm \
  -DYAML_CPP_BUILD_TESTS=OFF -DYAML_CPP_BUILD_TOOLS=OFF -DYAML_BUILD_SHARED_LIBS=OFF -DCMAKE_CXX_FLAGS="$FL" -DCMAKE_POLICY_VERSION_MINIMUM=3.5 && ninja -C $S/b-yaml -j$J install
emcmake cmake -S $S/xerces-c-3.3.0 -B $S/b-xerces -G Ninja -DCMAKE_BUILD_TYPE=MinSizeRel -DCMAKE_INSTALL_PREFIX=${TC}/xerces-wasm \
  -DBUILD_SHARED_LIBS=OFF -Dnetwork=OFF -Dthreads=OFF -Dtranscoder=iconv -Dmessage-loader=inmemory -Dxmlch-type=char16_t \
  -DCMAKE_CXX_FLAGS="$FL" -DCMAKE_C_FLAGS="$FL" && ninja -C $S/b-xerces -j$J install
cd $S/boost-1.86.0
[ -x b2 ] || ./bootstrap.sh
./b2 -j$J toolset=emscripten address-model=32 link=static variant=release threading=single runtime-link=static \
  --with-program_options --with-regex --with-date_time --with-system \
  cxxflags="$FL" cflags="$FL" --prefix=${TC}/boost-wasm install > $S/boost-b2.log 2>&1 || { tail -30 $S/boost-b2.log; exit 1; }
echo SMALLDEPS DONE
