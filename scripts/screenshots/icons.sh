#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
raw="$PWD/build/screenshots/raw"
mkdir -p "$raw"
tool="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
for icon in yl33ly-music/cd.icon yl33ly-music/Icons/*.icon; do
    name=$(basename "$icon" .icon)
    for look in Default Dark; do
        "$tool" "$icon" --export-image --output-file "$raw/icon-$name-$look.png" \
            --platform iOS --rendition "$look" --width 512 --height 512 --scale 1
    done
done
