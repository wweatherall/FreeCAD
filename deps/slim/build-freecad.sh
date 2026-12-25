#!/usr/bin/env bash
# Build the slim FreeCADCmd, its Python packs, and write sizes.md. Needs the deps built (see README.md).
set -euo pipefail
: "${TC:=/opt/tc}"; HERE="$(cd "$(dirname "$0")" && pwd)"; source "$HERE/env.sh"; J=${J:-4}
B=${B:-$TC/src/fc-slim}; OUT=${OUT:-$TC/fc-slim-out}
B=$B "$HERE/freecad-cfg.sh"
ninja -C "$B" -j$J FreeCADMainCmd Draft PartScripts PartDesignScripts PartDesignHole SketcherScripts MaterialScripts \
  MaterialLib AppearanceLib MaterialModelLib lazy_loader fc_version
B=$B OUT=$OUT "$HERE/pack.sh"
