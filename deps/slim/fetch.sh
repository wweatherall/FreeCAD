#!/usr/bin/env bash
# Download every source the slim build needs (all from GitHub; CPython's bundled libmpdec is used).
set -euo pipefail
: "${TC:=/opt/tc}"; mkdir -p "$TC/src/qt"; cd "$TC"
[ -d emsdk ] || git clone -q --depth 1 https://github.com/emscripten-core/emsdk.git
(cd emsdk && ./emsdk install 4.0.12 >/dev/null && ./emsdk activate 4.0.12 >/dev/null)
cd "$TC/src"
g() { curl -sSLf "$1" | tar x$2; }
[ -d OCCT-7_9_3 ] || g https://github.com/Open-Cascade-SAS/OCCT/archive/refs/tags/V7_9_3.tar.gz z
[ -d qt/qtbase-6.11.1 ] || (cd qt && g https://github.com/qt/qtbase/archive/refs/tags/v6.11.1.tar.gz z)
[ -d cpython-3.14.4 ] || g https://github.com/python/cpython/archive/refs/tags/v3.14.4.tar.gz z
[ -d boost-1.86.0 ] || g https://github.com/boostorg/boost/releases/download/boost-1.86.0/boost-1.86.0-b2-nodocs.tar.xz J
[ -d xerces-c-3.3.0 ] || g https://github.com/apache/xerces-c/archive/refs/tags/v3.3.0.tar.gz z
[ -d fmt-11.1.4 ] || g https://github.com/fmtlib/fmt/archive/refs/tags/11.1.4.tar.gz z
[ -d yaml-cpp-0.8.0 ] || g https://github.com/jbeder/yaml-cpp/archive/refs/tags/0.8.0.tar.gz z
[ -d icu ] || g https://github.com/unicode-org/icu/releases/download/release-77-1/icu4c-77_1-src.tgz z
[ -f icu4c-77_1-data.zip ] || curl -sSLf -o icu4c-77_1-data.zip https://github.com/unicode-org/icu/releases/download/release-77-1/icu4c-77_1-data.zip
echo FETCH DONE
