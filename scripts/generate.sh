#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if ! command -v xcodegen >/dev/null 2>&1; then
    echo "XcodeGen is missing: brew install xcodegen" >&2
    exit 1
fi
printf 'MARKETING_VERSION = %s\n' "$(cat version.txt)" > Config/Version.xcconfig
: > Config/Signing.xcconfig
if [ -n "${YL33LY_MUSIC_DEVELOPMENT_TEAM:-}" ]; then
    printf 'DEVELOPMENT_TEAM = %s\nCODE_SIGN_IDENTITY[config=Debug] = Apple Development\n' \
        "$YL33LY_MUSIC_DEVELOPMENT_TEAM" > Config/Signing.xcconfig
fi
xcodegen generate
