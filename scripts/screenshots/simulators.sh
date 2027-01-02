#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
build="$PWD/build/screenshots"
raw="$build/raw"
orders="$build/orders"
products="$PWD/build/Build/Products"
mkdir -p "$raw" "$orders"

scripts/demo.sh > "$build/demo.log" 2>&1 &
trap 'pkill -f scripts/demo/server.py; kill $(jobs -p) 2> /dev/null || true' EXIT
until curl -s -o /dev/null http://localhost:4533; do sleep 1; done

create() {
    udid=$(xcrun simctl create "Screenshots $1" "$1" "$2") || return 1
    xcrun simctl boot "$udid"
    xcrun simctl bootstatus "$udid" > /dev/null
    echo "$udid"
}

statusbar() {
    xcrun simctl status_bar "$1" override --time "$2" --batteryState charging --batteryLevel 100 \
        --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4
}

settle() {
    for _ in $(seq 40); do
        load=$(sysctl -n vm.loadavg | awk '{ print int($2) }')
        [ "$load" -ge 8 ] || break
        sleep 10
    done
    echo "Load before the pictures: $(sysctl -n vm.loadavg)"
}

camera() {
    while :; do
        for order in "$orders"/*.request; do
            [ -e "$order" ] || continue
            name=$(basename "$order" .request)
            rm "$order"
            if [ "$2" = plain ]; then
                xcrun simctl io "$1" screenshot --type=png "$raw/$name.png"
            else
                for mode in light dark; do
                    xcrun simctl ui "$1" appearance "$mode"
                    sleep 3
                    xcrun simctl io "$1" screenshot --type=png --mask=alpha "$raw/$name-$mode.png"
                    xcrun simctl io "$1" screenshot --type=png --mask=ignored "$raw/store-$name-$mode.png"
                done
                xcrun simctl ui "$1" appearance light
            fi
            touch "$orders/$name.done"
        done
        sleep 0.5
    done
}

run() {
    camera "$1" "$4" &
    watcher=$!
    status=0
    TEST_RUNNER_SCREENSHOTS="$orders" xcodebuild test-without-building -xctestrun "$2" -destination "id=$1" \
        -only-testing "$3" -collect-test-diagnostics never -resultBundlePath "$build/$(basename "$3").xcresult" || status=$?
    kill "$watcher"
    [ "$status" = 0 ] || xcrun simctl io "$1" screenshot "$raw/failed-$(basename "$3").png"
    return "$status"
}

mobile=$(ls "$products"/httpwav-screenshots_*.xctestrun)
failed=0
runtimes=com.apple.CoreSimulator.SimRuntime
ios=$runtimes.iOS-27-2
watchos=$runtimes.watchOS-27-2

phone_and_watch() {
    phone=$(create "iPhone 18 Pro" "$ios") || return 1
    statusbar "$phone" 09:41
    settle
    run "$phone" "$mobile" httpwav-screenshots/MobileScreens/testPhone masked || return 1
    watch=$(xcrun simctl create "Screenshots Watch" "Apple Watch Series 12 (46mm)" "$watchos") || return 1
    xcrun simctl pair "$watch" "$phone"
    xcrun simctl boot "$watch"
    xcrun simctl bootstatus "$watch" > /dev/null
    xcrun simctl install "$watch" "$products/Debug-watchsimulator/httpwavWatch.app"
    SIMCTL_CHILD_HTTPWAV_PROFILE=screenshots SIMCTL_CHILD_NAVIDROME_TEST_URL=http://localhost:4533 \
        SIMCTL_CHILD_NAVIDROME_TEST_USER=demo SIMCTL_CHILD_NAVIDROME_TEST_PASSWORD=demo \
        xcrun simctl launch --terminate-running-process "$phone" dev.yl33ly.Music
    settle
    wrist=$(ls "$products"/httpwav-watch-screenshots_*.xctestrun)
    run "$watch" "$wrist" httpwav-watch-screenshots/WatchScreens/testWatch plain
}

pad() {
    pad=$(create "iPad Pro 13-inch (M5)" "$ios") || return 1
    statusbar "$pad" 9:41
    settle
    run "$pad" "$mobile" httpwav-screenshots/MobileScreens/testPad masked
}

[ $# -gt 0 ] || set -- phone_and_watch pad
for part in "$@"; do
    for attempt in 1 2; do
        succeeded=1
        "$part" && break
        succeeded=0
        echo "::warning::$part failed in attempt $attempt"
        xcrun simctl shutdown all
        rm -rf "$build"/*.xcresult "$orders"/*
    done
    [ "$succeeded" = 1 ] || { echo "::error::$part failed"; failed=1; }
    xcrun simctl shutdown all
done
exit "$failed"
