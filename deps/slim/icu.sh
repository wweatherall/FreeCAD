#!/usr/bin/env bash
# ICU 77.1 for wasm with a data filter: root + en only (FreeCAD Base uses ICU for char types and decimal symbols).
set -euo pipefail
: "${TC:=/opt/tc}"
S=${TC}/src; J=${J:-4}
cd $S/icu/source
if [ ! -f data/.filtered ]; then rm -rf data && unzip -q -o $S/icu4c-77_1-data.zip -d $S/icu-data && cp -r $S/icu-data/data data && touch data/.filtered; fi
cp $S/icu/source/config/mh-linux $S/icu/source/config/mh-unknown
cat > $S/icu-filter.json <<'J'
{ "localeFilter": { "filterType": "locale", "includelist": ["en", "root"] },
  "featureFilters": { "brkitr_rules": "exclude", "brkitr_dictionaries": "exclude", "brkitr_tree": "exclude",
    "conversion_mappings": "exclude", "cnvalias": "exclude", "rbnf_tree": "exclude", "translit": "exclude",
    "zone_tree": "exclude", "timezoneTypes": "exclude", "metaZones": "exclude", "windowsZones": "exclude",
    "unames": "exclude", "curr_tree": "exclude", "lang_tree": "exclude", "region_tree": "exclude", "unit_tree": "exclude",
    "coll_tree": "exclude", "coll_ucadata": "exclude", "confusables": "exclude", "stringprep": "exclude" } }
J
export ICU_DATA_FILTER_FILE=$S/icu-filter.json
mkdir -p $S/b-icu-native && cd $S/b-icu-native
[ -f Makefile ] || $S/icu/source/configure --disable-tests --disable-samples --disable-extras --enable-static --disable-shared
make -j$J > native.log 2>&1 || { tail -20 native.log; exit 1; }
source "$(dirname "$0")/env.sh"
mkdir -p $S/b-icu-wasm && cd $S/b-icu-wasm
[ -f Makefile ] || CFLAGS="$EMFLAGS" CXXFLAGS="$EMFLAGS" emconfigure $S/icu/source/configure --host=wasm32-unknown-emscripten \
  --with-cross-build=$S/b-icu-native --enable-static --disable-shared --disable-tools --disable-tests --disable-samples \
  --disable-extras --disable-icuio --disable-layoutex --with-data-packaging=static --prefix=${TC}/icu-wasm
emmake make -j$J > wasm.log 2>&1 || { tail -30 wasm.log; exit 1; }
emmake make install > install.log 2>&1
ls -la ${TC}/icu-wasm/lib; echo ICU DONE
# The cross build makes no data (its tools can't run), and the locale filter didn't take: trim the native build's
# data with icupkg to root + en and the few tables FreeCAD's Base needs (~1 MB), turn it into C, compile for wasm.
N=$S/b-icu-native; export LD_LIBRARY_PATH=$N/lib; T=$S/icu-trim; rm -rf $T; mkdir -p $T/in $T/out
cp $N/data/out/tmp/icudt77l.dat $T/in/
$N/bin/icupkg -r "$(dirname "$0")/icu-remove-list.txt" $T/in/icudt77l.dat $T/out/icudt77l.dat
$N/bin/genccode -e icudt77 -d $T $T/out/icudt77l.dat
emcc -Os -I$TC/icu-wasm/include -c $T/icudt77l_dat.c -o $T/icudt77l_dat.o
rm -f $TC/icu-wasm/lib/libicudata.a; emar rcs $TC/icu-wasm/lib/libicudata.a $T/icudt77l_dat.o
