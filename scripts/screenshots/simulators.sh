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
    runtime=$(xcrun simctl list runtimes -j | jq -er --arg device "$1" --arg version "$ios" \
        'first(.runtimes[] | select(.isAvailable and .version == $version and any(.supportedDeviceTypes[]; .name == $device))).identifier') \
        || { echo "::error::iOS $ios for $1 isn't installed" >&2; return 1; }
    udid=$(xcrun simctl create "Screenshots $1" "$1" "$runtime") || return 1
    xcrun simctl boot "$udid"
    xcrun simctl bootstatus "$udid" > /dev/null
    echo "$udid"
}

statusbar() {
    xcrun simctl status_bar "$1" override --time "$2" --batteryState charging --batteryLevel 100 \
        --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4
}

camera() {
    display=(${3:+--display="$3"})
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
                    xcrun simctl io "$1" screenshot --type=png --mask=alpha ${display[@]+"${display[@]}"} "$raw/$name-$mode.png"
                done
                xcrun simctl ui "$1" appearance light
            fi
            touch "$orders/$name.done"
        done
        sleep 0.5
    done
}

run() {
    camera "$1" "$4" "${5:-}" &
    watcher=$!
    status=0
    TEST_RUNNER_SCREENSHOTS="$orders" xcodebuild test-without-building -xctestrun "$2" -destination "id=$1" \
        -only-testing "$3" -resultBundlePath "$build/$(basename "$3").xcresult" || status=$?
    kill "$watcher"
    [ "$status" = 0 ] || xcrun simctl io "$1" screenshot ${5:+--display="$5"} "$raw/failed-$(basename "$3").png"
    return "$status"
}

mobile=$(ls "$products"/yl33ly-music-screenshots_*.xctestrun)
wrist=$(ls "$products"/yl33ly-music-watch-screenshots_*.xctestrun)
failed=0
ios=${IOS_VERSION:-27.3}
duo_outer_display=1
duo_inner_display=3

phone_and_watch() {
    phone=$(create "iPhone 18 Pro") || return 1
    statusbar "$phone" 09:41
    run "$phone" "$mobile" yl33ly-music-screenshots/MobileScreens/testPhone masked || return 1
    watch=$(xcrun simctl create "Screenshots Watch" "Apple Watch Series 12 (46mm)")
    xcrun simctl pair "$watch" "$phone"
    xcrun simctl boot "$watch"
    xcrun simctl bootstatus "$watch" > /dev/null
    xcrun simctl status_bar "$watch" override --time 9:41 || true
    xcrun simctl install "$watch" "$products/Debug-watchsimulator/yl33lyMusicWatch.app"
    SIMCTL_CHILD_YL33LY_MUSIC_PROFILE=screenshots SIMCTL_CHILD_NAVIDROME_TEST_URL=http://localhost:4533 \
        SIMCTL_CHILD_NAVIDROME_TEST_USER=demo SIMCTL_CHILD_NAVIDROME_TEST_PASSWORD=demo \
        xcrun simctl launch --terminate-running-process "$phone" dev.yl33ly.Music
    sleep 20
    run "$watch" "$wrist" yl33ly-music-watch-screenshots/WatchScreens/testWatch plain
}

pad() {
    pad=$(create "iPad Pro 13-inch (M5)") || return 1
    statusbar "$pad" 9:41
    run "$pad" "$mobile" yl33ly-music-screenshots/MobileScreens/testPad masked
}

duo() {
    duo=$(create "iPhone Duo") || return 1
    statusbar "$duo" 9:41
    xcrun simctl io "$duo" enumerate
    run "$duo" "$mobile" yl33ly-music-screenshots/MobileScreens/testDuoOpen masked "$duo_inner_display" || return 1
    run "$duo" "$mobile" yl33ly-music-screenshots/MobileScreens/testDuoClosed masked "$duo_outer_display"
}

for part in phone_and_watch pad duo; do
    "$part" || { echo "::error::$part failed"; failed=1; }
    xcrun simctl shutdown all
done
exit "$failed"
