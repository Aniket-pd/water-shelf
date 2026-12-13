#!/bin/bash
# Build locally, then safely replace a previous per-user install.
set -euo pipefail
cd "$(dirname "$0")"

if [[ "$(uname -s)" != Darwin ]] || (( $(sw_vers -productVersion | cut -d. -f1) < 14 )); then
    echo 'Water Shelf requires macOS 14 or newer.' >&2
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find swiftc >/dev/null 2>&1; then
    echo 'Install Apple Command Line Tools with xcode-select --install, then try again.' >&2
    exit 1
fi
apps="$HOME/Applications"
target="$apps/Water Shelf.app"
binary="$target/Contents/MacOS/WaterShelf"
if [[ -L "$target" ]] || { [[ -e "$target" ]] &&
    [[ "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist" 2>/dev/null || true)" != local.watershelf.Pip ]]; }; then
    echo "There is a different app or link at $target. Nothing was replaced." >&2
    exit 1
fi
echo 'Building Water Shelf locally…'
./build.sh
mkdir -p "$apps"
stage=$(mktemp -d "$apps/.watershelf.XXXXXXXX")
trap 'rmdir "$stage" 2>/dev/null || true' EXIT
ditto '.build/Water Shelf.app' "$stage/new.app"
codesign --verify --strict "$stage/new.app"

running() {
    local pid
    for pid in $(pgrep -x -u "$(id -u)" WaterShelf || true); do
        if [[ "$(ps -p "$pid" -o comm= || true)" == "$binary" ]]; then
            echo "$pid"
            return 0
        fi
    done
    return 1
}

if [[ -d "$target" ]]; then
    if pid=$(running); then
        kill -TERM "$pid"
        for _ in {1..25}; do
            if ! running >/dev/null; then break; fi
            sleep 0.2
        done
        if running >/dev/null; then
            echo "Please quit Water Shelf and retry. The previous copy is intact." >&2
            exit 1
        fi
    fi
    mv "$target" "$stage/previous.app"
fi
launch() {
    open -g "$target" || return 1
    for _ in {1..25}; do
        sleep 0.2
        if running >/dev/null; then return 0; fi
    done
    return 1
}
if ! mv "$stage/new.app" "$target" || ! launch; then
    echo 'Launch failed. Check the macOS app launch settings.' >&2
    if [[ -d "$stage/previous.app" ]]; then
        if [[ -d "$target" ]]; then mv "$target" "$stage/failed.app"; fi
        mv "$stage/previous.app" "$target"
        open -g "$target" || true
    fi
    exit 1
fi
if [[ -d "$stage/previous.app" ]]; then
    # Only remove the superseded bundle in the freshly created staging folder.
    rm -r "$stage/previous.app"
fi
echo "Water Shelf is running from $target. Bring Codex to the front to see Pip."
