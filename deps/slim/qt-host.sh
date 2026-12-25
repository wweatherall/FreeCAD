#!/usr/bin/env bash
# Host qtbase 6.11.1 (moc, rcc, qtpaths... for QT_HOST_PATH). download.qt.io isn't needed.
set -euo pipefail
: "${TC:=/opt/tc}"; J=${J:-4}; cd "$TC/src/qt"
cmake -S qtbase-6.11.1 -B host-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$TC/qt-host \
 -DQT_BUILD_EXAMPLES=OFF -DQT_BUILD_TESTS=OFF -DFEATURE_gui=OFF -DFEATURE_widgets=OFF -DFEATURE_sql=OFF \
 -DFEATURE_testlib=OFF -DFEATURE_dbus=OFF -DFEATURE_icu=OFF -DFEATURE_glib=OFF -DFEATURE_openssl=OFF \
 -DFEATURE_network=OFF -DFEATURE_printsupport=OFF -DFEATURE_concurrent=ON -DFEATURE_xml=ON
ninja -C host-build -j$J install
