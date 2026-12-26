#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
build="build/demo"
mkdir -p "$build"
swiftc -O -o "$build/covers" scripts/demo/covers/*.swift
"$build/covers" scripts/demo/library.json "$build/artwork"
exec python3 scripts/demo/server.py --artwork "$build/artwork" --audio "$build/audio" "$@"
