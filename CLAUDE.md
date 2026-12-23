# Coding Agent Guidelines

> Guide for AI coding agents working in `yl33ly-music-player`. Mirror existing conventions; don't invent new patterns without a strong reason.

## What this is

A native client for [Navidrome](https://www.navidrome.org) (Subsonic / OpenSubsonic) on the Mac, iPhone and iPad. The Mac app is the full library manager; the iOS app shares account, library mirror and playback with it and adds Home Screen widgets.

## Stack

- **Xcode 27**, Swift tools 6.2, Swift 6 language mode with complete concurrency checking, macOS 27 / iOS 27 deployment
- **SwiftPM local package** `yl33ly-music-kit`: every line of real code
- **XcodeGen**: `project.yml` is the source of truth for targets and `Info.plist` values; the `.xcodeproj` is generated and not checked in
- **xcconfig** build settings in `Config/` (`Shared`, `Mac`, `iOS`, `Widgets`)
- SwiftUI everywhere, AppKit where SwiftUI falls short on the Mac (the track table is an `NSTableView`), SwiftData for the library mirror, `AVAudioEngine` for playback
- Few dependencies, at most ten: Sparkle (Mac updates), MarqueeLabel (scrolling titles on iOS) and LNPopupUI (the iOS popup player bar)

## Commands

| Command | Purpose |
| --- | --- |
| `scripts/generate.sh` | generate `yl33lyMusic.xcodeproj`; needs XcodeGen |
| `scripts/test.sh` | run the kit tests; extra arguments go to `swift test` |

The schemes are `yl33lyMusic-mac` (Mac) and `yl33lyMusic` (iPhone, iPad and widgets); `.github/workflows/ci.yml` has the full `xcodebuild` calls. Building and testing need a Mac. Without one, leave both to CI and say what you couldn't verify.

## Layering

| Target | Contents | Depends on |
| --- | --- | --- |
| `Tokens` | spacing, radii, cover sizes, elevation, palette, strokes, motion; values only | – |
| `NavidromeKit` | the Subsonic client: requests, models, errors, keychain | – |
| `AudioEngine` | download, decoding, gapless mixdown, crossfade, equalizer, `AudioPlayer`, `PlayQueue` | – |
| `NowPlayingShare` | what the iOS app and its widgets exchange: snapshots, links, playback intents | – |
| `LibraryStore` | the SwiftData mirror, sync, cover cache, downloads, value rows (`TrackRow`, `AlbumRow`), sorting and filtering, edits, scrobble backlog | `NavidromeKit` |
| `DesignSystem` | views both apps share: cover, album tile, track label, play/shuffle buttons, formats | `Tokens`, `LibraryStore` |
| `yl33lyMusicCore` | app state both apps share: `AppModel`, `LibraryContent`, `Playback`, `PlaylistsModel`, smart lists, navigation values, Now Playing | everything above except `DesignSystem` |
| `WidgetFeature` | the Now Playing and Most Played widgets | `Tokens`, `NowPlayingShare` |
| `MacFeature` | the Mac app's windows, menus, views, app delegate, Sparkle | everything above except `NowPlayingShare` and `WidgetFeature` |
| `MobileFeature` | the iPhone and iPad screens, audio-session handling, publishing to the widgets | everything above except the other features |

**Direction.** Dependencies are one-way, as declared in `Package.swift`. Nothing below the features knows about either app. A hook only one platform needs goes into that platform's feature (for example `HitchMonitor` and `SpaceKeyGuard` start in `AppDelegate`).

**Imports.** No umbrella re-exports: a file imports the modules it names. Reading the import block tells you which layers it touches.

**App folders.** `yl33ly-music/`, `yl33ly-music-mac/` and `yl33ly-music-widgets/` hold an `@main` struct, `Info.plist`, entitlements and resources, nothing else. `yl33ly-music/` also holds what both apps share: `Assets.xcassets` and the String Catalogs. Both apps use the icon `cd.icon` in the repository root.

**Platforms.** `MacFeature` files sit inside `#if os(macOS)`, `MobileFeature` and `WidgetFeature` files inside `#if os(iOS)`, so `swift test` builds the whole package on a Mac. Everything else compiles for both.

**Isolation.** `yl33lyMusicCore`, `MacFeature` and `MobileFeature` default to the main actor (`.defaultIsolation(MainActor.self)` in `Package.swift`, the same as the app targets in `Config/Shared.xcconfig`). Work that must leave the main actor is `@concurrent nonisolated` and takes and returns `Sendable` values. The other modules use plain Swift 6 isolation; their shared mutable state lives in actors such as `AudioPlayer`, `DownloadStore` and `ScrobbleBacklog`.

**Public API.** Anything a higher layer uses is `public`, including the initializers of structs that a higher layer constructs (memberwise initializers are internal).

## Conventions

- English everywhere: code, logs, tests, docs and the interface. German is a translation.
- Interface text in `yl33lyMusicCore`, `MacFeature` and `MobileFeature` is `String(localized:)` or a SwiftUI string literal; both look in the app bundle, so new strings go into `yl33ly-music/Localizable.xcstrings` with their German translation. Modules that ship their own catalog (`NavidromeKit`, `AudioEngine`, `DesignSystem`, `WidgetFeature`) pass `bundle: .module`. Stored keys and identifiers are never translated.
- Swift API Design Guidelines; `lowerCamelCase` static members.
- Use tokens (`Spacing`, `Radius`, `CoverMetric`, `Elevation`, `Palette`, `Emphasis`, `Stroke`, `Motion`) instead of raw numbers in views, unless the value is genuinely one-off.
- Log with `Logger(subsystem: AppProfile.bundleID, category: …)`. Titles, names, paths and server addresses are never logged `.public`.
- No comments in code, configuration or scripts; names carry the meaning. `// MARK:` only to divide long files.

## Stored data

- Passwords live only in the keychain.
- The library mirror is disposable: when a SwiftData model changes, raise `LibraryLocation.schemaVersion` and the next sync rebuilds it. Accounts, the saved queue, downloads and the scrobble backlog are not disposable and must survive an update.
- Keys in `SettingsKey` are stored on users' devices. Don't rename one without reading the old value.

## Testing

Tests live in `yl33ly-music-kit/Tests/`, one target per module that has them, and use Swift Testing.

- `NavidromeKitTests` decode recorded Navidrome responses (`Fixtures/`). Keep the fixture data as recorded.
- `LibraryStoreTests` run sync, edits and playlists against `FakeNavidrome`, an in-process server.
- `AudioEngineTests` check `Mixdown` sample by sample without a device. The player tests need an audio output and run only with `YL33LY_MUSIC_AUDIO_DEVICE_TESTS=1`; CI runs them on pushes to `main`, in a job that never blocks.
- `PerformanceTests` run only with `YL33LY_MUSIC_PERF=1`.
- `MobileFeature` and `WidgetFeature` are empty in a test run, because the tests run on macOS. Logic worth testing belongs in `yl33lyMusicCore` or below.

CI runs the kit tests and builds both apps for every pull request that isn't a draft; changes to Markdown, `docs/` or `LICENSE` alone don't start it.

## Pull requests and releases

- Pull requests are squash-merged, so the title becomes the commit on `main`. It is a Conventional Commit of type `feat`, `fix`, `perf`, `refactor`, `chore`, `docs`, `test` or `ci`, with the scope `macos` or `ios` when only one app is affected.
- `feat`, `fix` and `perf` titles appear in the changelog and in the Mac app's update window. Describe what users notice.
- release-please owns `CHANGELOG.md`, `version.txt` and `.release-please-manifest.json`; never edit them by hand. Paths that belong only to the iOS app are listed under `exclude-paths` in `release-please-config.json` and don't start a Mac release. Add new iOS-only paths there.
- Renovate updates the dependencies.

## When in doubt

1. Open a neighbouring file in the same target and copy its shape.
2. Prefer fewer abstractions; three similar lines beat a half-baked helper.
3. Keep changes scoped: don't refactor and add features in one commit.
4. Read the code before reporting something as broken; some of what looks missing is a deliberate omission.
