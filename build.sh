#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "${1:-}" == "--install" ]]; then exec ./install.sh; fi
app="$PWD/.build/Water Shelf.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swiftc -target "$(uname -m)-apple-macosx14.0" -O -whole-module-optimization \
    Sources/*.swift -lsqlite3 -o "$app/Contents/MacOS/WaterShelf"
cp Info.plist "$app/Contents/"
icons="$PWD/.build/WaterShelf.iconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
    for factor in 1 2; do
        pixels=$((size*factor))
        suffix=""
        if [[ "$factor" == 2 ]]; then suffix="@2x"; fi
        sips -z "$pixels" "$pixels" Resources/AppIcon.png \
            --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/WaterShelf.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
