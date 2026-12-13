#!/bin/bash
# Developer-only artwork generation using seeded examples, never local history.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v ffmpeg >/dev/null || { echo 'ffmpeg is required for preview GIFs.' >&2; exit 1; }
./build.sh
mkdir -p docs
cd .build
app='Water Shelf.app/Contents/MacOS/WaterShelf'
"$app" --demo
"$app" --preview
sips -Z 1200 library.png --out ../docs/shelf.png
ffmpeg -y -v error -framerate 8 -i frame-%d.png -frames:v 56 \
    -filter_complex 'split[s0][s1];[s0]palettegen=reserve_transparent=1[p];[s1][p]paletteuse=dither=none:alpha_threshold=128' \
    -loop 0 ../docs/pip.gif
