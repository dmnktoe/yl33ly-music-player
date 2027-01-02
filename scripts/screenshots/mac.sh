#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
build="$PWD/build/screenshots"
raw="$build/raw"
app="$PWD/build/Build/Products/Debug/httpwav.app"
suite="dev.yl33ly.Music.screenshots"
width=1600
height=912
sidebar=320
mkdir -p "$raw"

swiftc -import-objc-header scripts/screenshots/VirtualDisplay.h -o "$build/desktop" scripts/screenshots/desktop.swift
"$build/desktop" display > "$build/display.log" &
display=$!
scripts/demo.sh > "$build/demo.log" 2>&1 &
trap 'kill "$display"; pkill -f scripts/demo/server.py; pkill -x "httpwav" || true' EXIT
until grep -q ready "$build/display.log" && curl -s -o /dev/null http://localhost:4533; do sleep 1; done
cat "$build/display.log"

hex() { printf '%s' "$1" | xxd -p | tr -d '\n'; }

appearance() {
    osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $1"
}

settings() {
    defaults delete "$suite" > /dev/null 2>&1 || true
    defaults write "$suite" account -data "$(hex '{"baseURL":"http://localhost:4533","username":"demo"}')"
    defaults write "$suite" accountNames -data "$(hex '[{"baseURL":"http://localhost:4533","username":"demo"},"httpwav"]')"
    defaults write "$suite" hasSeenIntroduction -bool true
    defaults write "$suite" whatsNewVersion "$(cat version.txt)"
    defaults write "$suite" toolbarCoverColors -bool false
    defaults write "$suite" sidebarArtworkExpanded -bool false
    defaults write "$suite" remoteControl -bool false
    defaults write "$suite" backgroundNotifications -bool false
    defaults write "$suite" songNotifications -bool false
    defaults write "$suite" sidebarSelection "$1"
}

shoot() {
    name=$1
    open -n "$app" --env HTTPWAV_PROFILE=screenshots --env NAVIDROME_TEST_URL=http://localhost:4533 \
        --env NAVIDROME_TEST_USER=demo --env NAVIDROME_TEST_PASSWORD=demo --args -AppleLanguages '(en)' -AppleLocale en_US
    sleep "$2"
    pid=$(pgrep -nx "httpwav")
    window=$("$build/desktop" arrange "$pid" $width $height $sidebar)
    sleep 6
    for mode in light dark; do
        appearance "$([ $mode = dark ] && echo true || echo false)"
        sleep 4
        screencapture -x -l "$window" "$raw/mac-$name-$mode.png"
    done
    appearance false
    kill "$pid"
    while kill -0 "$pid" 2> /dev/null; do sleep 1; done
}

defaults write -g AppleShowScrollBars Always
defaults write com.apple.universalaccess reduceTransparency -bool false
killall universalaccessd || true
sleep 3
"$build/desktop" transparency
settings home
shoot home 40
settings statistics
shoot statistics 15
settings music
defaults write "$suite" showColumnBrowser -bool true
shoot songs 10
settings albums
defaults write "$suite" albumViewMode grid
shoot grid 10
settings albums
defaults write "$suite" albumViewMode coverFlow
defaults write "$suite" coverFlowAlbum slow-bloom
shoot coverflow 10
