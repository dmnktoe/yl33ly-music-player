# Coding Agent Guidelines

> Guide for AI coding agents working in `yl33ly-music-player`. Mirror existing conventions; don't invent new patterns without a strong reason.

## What this is

A native client for [Navidrome](https://www.navidrome.org) (Subsonic / OpenSubsonic) on the Mac, iPhone, iPad and Apple Watch. The Mac app is the full library manager; the iOS app shares account, library mirror and playback with it, adds Home Screen widgets and controls a Mac in the same network. The watch app is a companion to the iPhone app: it browses the library and controls playback, and the music plays on the iPhone.

## Stack

- **Xcode 27**, Swift tools 6.2, Swift 6 language mode with complete concurrency checking, macOS 27 / iOS 27 / watchOS 27 deployment
- **SwiftPM local package** `yl33ly-music-kit`: every line of real code
- **XcodeGen**: `project.yml` is the source of truth for targets and `Info.plist` values; the `.xcodeproj` is generated and not checked in
- **xcconfig** build settings in `Config/` (`Shared`, `Mac`, `iOS`, `Widgets`, `Watch`, `WatchWidgets`)
- SwiftUI everywhere, AppKit where SwiftUI falls short on the Mac (the track table is an `NSTableView`), SwiftData for the library mirror, `AVAudioEngine` for playback
- Few dependencies, at most ten: Sparkle (Mac updates), MarqueeLabel (scrolling titles on iOS) and LNPopupUI (the iOS popup player bar)

## Commands

| Command | Purpose |
| --- | --- |
| `scripts/generate.sh` | generate `yl33ly-music.xcodeproj`; needs XcodeGen. With `YL33LY_MUSIC_DEVELOPMENT_TEAM` set to a team id, Debug builds of the Mac app are signed with that team's Apple Development certificate |
| `scripts/test.sh` | run the kit tests; extra arguments go to `swift test` |
| `python3 scripts/tokens.py` | write the design tokens from `design-tokens/tokens.json` into Swift, the colour sets and `docs/tokens.css`; `--check` only compares |

The schemes are `yl33ly-music-mac` (Mac), `yl33ly-music` (iPhone, iPad and widgets, with the watch app embedded) and `yl33ly-music-watch` (the watch app and its complications alone); `.github/workflows/ci.yml` has the full `xcodebuild` calls. Building and testing need a Mac. Without one, leave both to CI and say what you couldn't verify.

## Layering

| Target | Contents | Depends on |
| --- | --- | --- |
| `Tokens` | spacing, radii, cover sizes, elevation, palette, strokes, motion; values only | – |
| `NavidromeKit` | the Subsonic client: requests, models, errors, keychain | – |
| `AudioEngine` | download, decoding, gapless mixdown, crossfade, equalizer, `AudioPlayer`, `PlayQueue` | – |
| `NowPlayingShare` | what an app and its widgets exchange, on iOS and on the watch: snapshots, links, playback intents | – |
| `LibraryStore` | the SwiftData mirror, sync, cover cache, downloads, value rows (`TrackRow`, `AlbumRow`), sorting and filtering, edits, scrobble backlog | `NavidromeKit` |
| `DesignSystem` | views both apps share: cover, album tile, track label, play/shuffle buttons, formats | `Tokens`, `LibraryStore` |
| `yl33lyMusicCore` | app state both apps share: `AppModel`, `LibraryContent`, `Playback`, `PlaylistsModel`, smart lists, navigation values, Now Playing | everything above except `DesignSystem` |
| `WatchLink` | what the iPhone and the watch exchange: snapshots, requests, replies and their wire format | `NowPlayingShare` |
| `RemoteLink` | what the Mac and the iPhone exchange in the local network: player state, commands, replies, their wire format, discovery and the encrypted connection | – |
| `WidgetFeature` | the Now Playing and Most Played widgets, and the watch complications | `Tokens`, `NowPlayingShare` |
| `WatchFeature` | the watch app's screens, its connection to the iPhone, cover cache, publishing to the complications | `Tokens`, `NowPlayingShare`, `WatchLink` |
| `MacFeature` | the Mac app's windows, menus, views, app delegate, Sparkle, answering the iPhone remote | everything above except `NowPlayingShare`, `WatchLink`, `WidgetFeature` and `WatchFeature` |
| `MobileFeature` | the iPhone and iPad screens, audio-session handling, publishing to the widgets, answering the watch, controlling a Mac | everything above except the other features |

**Direction.** Dependencies are one-way, as declared in `Package.swift`. Nothing below the features knows about either app. A hook only one platform needs goes into that platform's feature (for example `HitchMonitor` and `SpaceKeyGuard` start in `AppDelegate`).

**Imports.** No umbrella re-exports: a file imports the modules it names. Reading the import block tells you which layers it touches.

**App folders.** `yl33ly-music/`, `yl33ly-music-mac/`, `yl33ly-music-widgets/`, `yl33ly-music-watch/` and `yl33ly-music-watch-widgets/` hold an `@main` struct, `Info.plist`, entitlements and resources, nothing else. `yl33ly-music/` also holds what the apps share: the app icon `cd.icon`, `Assets.xcassets` and the String Catalogs. `Icons/` belongs to the iOS app alone: the earlier icons people can choose in the settings, one per case of `AppIcon`. iOS can't draw them inside the app, so the picker uses the pictures in `IconPreviews.xcassets`.

**Platforms.** `MacFeature` files sit inside `#if os(macOS)`, `MobileFeature` files inside `#if os(iOS)`, `WatchFeature` files inside `#if os(watchOS)` and `WidgetFeature` files inside the platform they draw for, so `swift test` builds the whole package on a Mac. The watch app compiles only `Tokens`, `NowPlayingShare`, `WatchLink`, `WidgetFeature` and `WatchFeature`; everything else compiles for the Mac and iOS.

**Watch.** The iPhone owns the session, the library and the player. `WatchBridge` in `MobileFeature` publishes a `WatchSnapshot` whenever they change and answers each `WatchRequest`; the watch keeps the last snapshot and asks for track lists, the queue and covers when a screen needs them. A new capability is a new case in `WatchRequest`, answered in `WatchBridge`.

**Remote.** A Mac advertises itself in the local network and keeps its own library and player; `RemoteHost` in `MacFeature` pushes a `RemotePlayer` whenever they change, sends sound levels while a controller follows them and answers each `RemoteCommand`. `RemoteControl` in `MobileFeature` finds the Macs and shows the one it controls in the popup player. Both derive the connection key from the account, so only devices signed in with the same account connect, and nothing but that key protects the connection. A new capability is a new case in `RemoteCommand`, answered in `RemoteHost`.

**Remote key.** The connection key and the tag a Mac advertises are derived from the password, so they are only as strong as it: anyone in the network can test guesses against the tag. Without a password, or when the derivation fails, there is no key, and neither side starts the remote.

**Isolation.** `yl33lyMusicCore`, `MacFeature`, `MobileFeature` and `WatchFeature` default to the main actor (`.defaultIsolation(MainActor.self)` in `Package.swift`, the same as the app targets in `Config/Shared.xcconfig`). Work that must leave the main actor is `@concurrent nonisolated` and takes and returns `Sendable` values. The other modules use plain Swift 6 isolation; their shared mutable state lives in actors such as `AudioPlayer`, `DownloadStore` and `ScrobbleBacklog`.

**Public API.** Anything a higher layer uses is `public`, including the initializers of structs that a higher layer constructs (memberwise initializers are internal).

## Conventions

- English everywhere: code, logs, tests, docs and the interface. Every other language, German included, is a translation.
- Interface text in `yl33lyMusicCore`, `MacFeature` and `MobileFeature` is `String(localized:)` or a SwiftUI string literal; both look in the app bundle, so new strings go into `yl33ly-music/Localizable.xcstrings`. Modules that ship their own catalog (`NavidromeKit`, `AudioEngine`, `DesignSystem`, `WidgetFeature`, `WatchFeature`) pass `bundle: .module`. Stored keys and identifiers are never translated.
- Translations are written on [Crowdin](https://crowdin.com/project/yl33ly-music-player), never in this repository. A new string goes into its catalog as a key without localizations (`"Key" : {}`); `crowdin.yml` lists the catalogs, and Crowdin's pull request `chore: update translations` brings the translations. Until it does, the string shows in English. Don't add, change or remove a translation by hand: Crowdin rewrites each catalog from its own copy and the edit is lost.
- Swift API Design Guidelines; `lowerCamelCase` static members.
- Use tokens (`Spacing`, `Radius`, `CoverMetric`, `Elevation`, `Palette`, `Emphasis`, `Stroke`, `Motion`) instead of raw numbers in views, unless the value is genuinely one-off. The website uses the same tokens as CSS variables. Their values live in `design-tokens/tokens.json`; never edit `GeneratedTokens.swift`, the generated colour sets or `docs/tokens.css` by hand.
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
- `WatchLinkTests` check the wire format and the state the watch predicts while a request is on its way.
- `RemoteLinkTests` check the wire format, the predicted state, the key derivation and an encrypted exchange between a listener and a channel on the loopback interface.
- `MobileFeature`, `WidgetFeature` and `WatchFeature` are empty in a test run, because the tests run on macOS. Logic worth testing belongs in `yl33lyMusicCore`, `WatchLink` or below.

CI runs the kit tests and builds the apps for every pull request that isn't a draft (the iOS build includes the watch app); changes to Markdown, `docs/` or `LICENSE` alone don't start it.

## Pull requests and releases

- Pull requests are squash-merged, so the title becomes the commit on `main`. It is a Conventional Commit of type `feat`, `fix`, `perf`, `refactor`, `chore`, `docs`, `test` or `ci`, with the scope `macos` or `ios` when only one app is affected; the watch app ships inside the iOS app and uses `ios`.
- `feat`, `fix` and `perf` titles appear in the changelog and in the Mac app's update window. Describe what users notice.
- release-please owns `CHANGELOG.md`, `version.txt` and `.release-please-manifest.json`; never edit them by hand. Paths that belong only to the iOS app or the watch app are listed under `exclude-paths` in `release-please-config.json` and don't start a Mac release. Add new iOS-only paths there.
- Renovate updates the dependencies.

## When in doubt

1. Open a neighbouring file in the same target and copy its shape.
2. Prefer fewer abstractions; three similar lines beat a half-baked helper.
3. Keep changes scoped: don't refactor and add features in one commit.
4. Read the code before reporting something as broken; some of what looks missing is a deliberate omission.
