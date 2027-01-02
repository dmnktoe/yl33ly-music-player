# Coding Agent Guidelines

> Guide for AI coding agents working in `httpwav`. Mirror existing conventions; don't invent new patterns without a strong reason.

## What this is

A native client for [Navidrome](https://www.navidrome.org) (Subsonic / OpenSubsonic) on the Mac, iPhone, iPad and Apple Watch. The Mac app is the full library manager; the iOS app shares account, library mirror and playback with it, adds Home Screen widgets and controls a Mac in the same network. The watch app browses the library and controls playback on the iPhone; without the iPhone it connects to the server itself and plays the music on the watch.

The code is public under the MIT license, and anyone can build the apps from it. The finished apps are sold in the App Store; GitHub releases carry the source and the notes, no built app.

## Stack

- **Xcode 27**, Swift tools 6.2, Swift 6 language mode with complete concurrency checking, macOS 27 / iOS 27 / watchOS 27 deployment
- **SwiftPM local package** `httpwav-kit`: every line of real code
- **XcodeGen**: `project.yml` is the source of truth for targets and `Info.plist` values; the `.xcodeproj` is generated and not checked in
- **xcconfig** build settings in `Config/` (`Shared`, `Mac`, `iOS`, `Widgets`, `Watch`, `WatchWidgets`)
- SwiftUI everywhere, AppKit where SwiftUI falls short on the Mac (the track table is an `NSTableView`), SwiftData for the library mirror, `AVAudioEngine` for playback
- Few dependencies, at most ten: MarqueeLabel (scrolling titles on iOS), LNPopupUI (the iOS popup player bar) and TelemetryDeck (usage data)

## Commands

| Command | Purpose |
| --- | --- |
| `scripts/generate.sh` | generate `httpwav.xcodeproj`; needs XcodeGen. With `HTTPWAV_DEVELOPMENT_TEAM` set to a team id, Debug builds of the Mac app are signed with that team's Apple Development certificate |
| `scripts/test.sh` | run the kit tests; extra arguments go to `swift test` |
| `python3 scripts/tokens.py` | write the design tokens from `design-tokens/tokens.json` into Swift, the colour sets and `docs/tokens.css`; `--check` only compares |
| `python3 scripts/website.py` | collect the texts of `docs/index.html` in `docs/Localizable.xcstrings` and write the translated pages, such as `docs/de/index.html`; `--check` only compares |
| `python3 scripts/store_notes.py --platform IOS` | show the release notes for TestFlight and the App Store that come from `CHANGELOG.md`; `MAC_OS` shows those for the Mac. `testflight.yml` passes `--build` and writes them to App Store Connect, only where a field is still empty |
| `python3 scripts/store_listing.py --platform IOS` | fill in the empty fields of the store page, TestFlight and the review contact in App Store Connect from `store/listing.json`; `testflight.yml` runs it after every upload. Needs the App Store Connect key in the environment. The phone number of the contact comes from the secret `APP_REVIEW_PHONE` and never goes into the repository |
| `node scripts/overview/render.mjs` | draw the README's feature overview (`docs/overview-light.webp`, `docs/overview-dark.webp`) and the name and Cover Flow pictures in `docs/media/bento/` from `scripts/overview/` and the design tokens; needs Node 22 and Google Chrome (`CHROME` sets another path) |

`scripts/screenshots/` takes the README pictures of the apps with the demo library, `.github/workflows/screenshots.yml` runs it after every release and from the Actions tab and opens a pull request with the result. After a release it also replaces the screenshots of that version in App Store Connect; `STORE` in `export.py` lists them. The pictures of the iPhone Duo are taken by hand, because its simulator on the runner stays closed. `mac.sh` changes the appearance and the displays of the Mac it runs on, so leave it to the runner. The watch simulator can't be given a time, so its pictures show the one of the run. The labels the UI tests in `MobileScreens.swift` and `WatchScreens.swift` look for are those of the English interface; change them along with it.

The schemes are `httpwav-mac` (Mac), `httpwav` (iPhone, iPad and widgets, with the watch app embedded) and `httpwav-watch` (the watch app and its complications alone); `.github/workflows/ci.yml` has the full `xcodebuild` calls. Building and testing need a Mac. Without one, leave both to CI and say what you couldn't verify.

## Layering

| Target | Contents | Depends on |
| --- | --- | --- |
| `Tokens` | spacing, radii, cover sizes, elevation, palette, strokes, motion; values only | – |
| `NavidromeKit` | the Subsonic client: requests, models, errors, keychain | – |
| `AudioEngine` | download, decoding, gapless mixdown, crossfade, equalizer, `AudioPlayer`, `PlayQueue` | – |
| `NowPlayingShare` | what an app and its widgets exchange, on iOS and on the watch: snapshots, links, playback intents | – |
| `LibraryStore` | the SwiftData mirror, sync, cover cache, downloads, value rows (`TrackRow`, `AlbumRow`), sorting and filtering, edits, scrobble backlog | `NavidromeKit` |
| `Onboarding` | the welcome on all devices: the wave that changes its shape, the pages and the opening into the app on the Mac and iOS | `Tokens` |
| `DesignSystem` | views both apps share: cover, album tile, track label, play/shuffle buttons, formats | `Tokens`, `LibraryStore` |
| `httpwavCore` | app state both apps share: `AppModel`, `LibraryContent`, `Playback`, `PlaylistsModel`, smart lists, navigation values, Now Playing | everything above except `Onboarding` and `DesignSystem` |
| `WatchLink` | what the iPhone and the watch exchange: snapshots, requests, replies and their wire format | `NowPlayingShare` |
| `WatchServer` | the watch's own connection to the server, answering in the types of `WatchLink` | `NavidromeKit`, `NowPlayingShare`, `WatchLink` |
| `RemoteLink` | what the Mac and the iPhone exchange in the local network: player state, commands, replies, their wire format, discovery and the encrypted connection | – |
| `Telemetry` | usage data through TelemetryDeck, and its switch | – |
| `WidgetFeature` | the Now Playing, Most Played, Mix, Favorites, Continue Listening and listening time widgets, and the watch complications | `Tokens`, `NowPlayingShare` |
| `WatchFeature` | the watch app's screens, its connection to the iPhone, its sign-in, cover cache, publishing to the complications | `Tokens`, `NavidromeKit`, `NowPlayingShare`, `WatchLink`, `WatchServer`, `Telemetry`, `Onboarding` |
| `MacFeature` | the Mac app's windows, menus, views, app delegate, answering the iPhone remote | everything above except `NowPlayingShare`, `WatchLink`, `WatchServer`, `WidgetFeature` and `WatchFeature` |
| `MobileFeature` | the iPhone and iPad screens, audio-session handling, publishing to the widgets, answering the watch, controlling a Mac | everything above except `WatchServer` and the other features |

**Direction.** Dependencies are one-way, as declared in `Package.swift`. Nothing below the features knows about either app. A hook only one platform needs goes into that platform's feature (for example `HitchMonitor` and `SpaceKeyGuard` start in `AppDelegate`).

**Imports.** No umbrella re-exports: a file imports the modules it names. Reading the import block tells you which layers it touches.

**App folders.** `httpwav/`, `httpwav-mac/`, `httpwav-widgets/`, `httpwav-watch/` and `httpwav-watch-widgets/` hold an `@main` struct, `Info.plist`, entitlements and resources, nothing else. The one exception is `MusicShortcuts.swift`: Xcode finds the phrases for Siri only in the app target. `httpwav/` also holds what the apps share: the app icon `cd.icon`, `Assets.xcassets` and the String Catalogs. `Icons/` belongs to the iOS app alone: the earlier icon people can choose in the settings, one per case of `AppIcon`. iOS can't draw them inside the app, so the picker uses the pictures in `IconPreviews.xcassets`.

**Platforms.** `MacFeature` files sit inside `#if os(macOS)`, `MobileFeature` files inside `#if os(iOS)`, `WatchFeature` files inside `#if os(watchOS)` and `WidgetFeature` files inside the platform they draw for, so `swift test` builds the whole package on a Mac. The watch app compiles only `Tokens`, `NavidromeKit`, `NowPlayingShare`, `WatchLink`, `WatchServer`, `Telemetry`, `Onboarding`, `WidgetFeature` and `WatchFeature`; everything else compiles for the Mac and iOS.

**Watch.** While the iPhone is in reach, it owns the session, the library and the player. `WatchBridge` in `MobileFeature` publishes a `WatchSnapshot` whenever they change and answers each `WatchRequest`; the watch keeps the last snapshot and asks for track lists, the queue and covers when a screen needs them. A new capability is a new case in `WatchRequest`, answered in `WatchBridge`. Songs kept on the watch: the watch decides which lists it keeps and sends the ids it is missing (`WatchSongs`); `WatchSongSender` loads them from the server as small MP3 files and hands them over with `transferFile`. Every request replaces the one before. `WatchLocalPlayer` plays them without the iPhone: always from On This Watch, elsewhere only while the iPhone is out of reach.

**Watch on its own.** The watch takes the sign-in from the iPhone (`WatchRequest.signIn`) or from its own `SignInScreen` and keeps it in `WatchSignInStore`, the password in the keychain. The iPhone's account always wins. `WatchModel.ask` sends each request to the iPhone first and answers it through `WatchServer` when the iPhone is out of reach; `WatchModel.isDirect` says so. Then `WatchSongLoader` loads each song before `WatchLocalPlayer` plays it, and `WatchSongs` downloads the lists kept on the watch itself. Radio and the smart lists other than Favorites need the iPhone.

**Watch plays.** What was played goes to the iPhone with `transferUserInfo`, which waits for it, and into the scrobble backlog there. With a sign-in of its own, the watch reports it to the server and keeps what it couldn't send.

**Usage data.** `Telemetry` sends only the events TelemetryDeck sends by itself: a new installation and the start of a session. Titles, names, server addresses and anything else about the library or the account never go into an event. The switch is `SettingsKey.sharesUsageData`; the watch follows the iPhone and sends nothing until it knows its setting. What is sent has to match `docs/privacy.html`.

**Remote.** A Mac advertises itself in the local network and keeps its own library and player; `RemoteHost` in `MacFeature` pushes a `RemotePlayer` whenever they change, sends sound levels while a controller follows them and answers each `RemoteCommand`. `RemoteControl` in `MobileFeature` finds the Macs and shows the one it controls in the popup player. Both derive the connection key from the account, so only devices signed in with the same account connect, and nothing but that key protects the connection. A new capability is a new case in `RemoteCommand`, answered in `RemoteHost`.

**Remote key.** The connection key and the tag a Mac advertises are derived from the password, so they are only as strong as it: anyone in the network can test guesses against the tag. Without a password, or when the derivation fails, there is no key, and neither side starts the remote.

**Isolation.** `httpwavCore`, `MacFeature`, `MobileFeature` and `WatchFeature` default to the main actor (`.defaultIsolation(MainActor.self)` in `Package.swift`, the same as the app targets in `Config/Shared.xcconfig`). Work that must leave the main actor is `@concurrent nonisolated` and takes and returns `Sendable` values. The other modules use plain Swift 6 isolation; their shared mutable state lives in actors such as `AudioPlayer`, `DownloadStore` and `ScrobbleBacklog`.

**Public API.** Anything a higher layer uses is `public`, including the initializers of structs that a higher layer constructs (memberwise initializers are internal).

## Conventions

- English everywhere: code, logs, tests, docs and the interface. Every other language, German included, is a translation.
- Interface text in `httpwavCore`, `Onboarding`, `MacFeature` and `MobileFeature` is `String(localized:)` or a SwiftUI string literal; both look in the app bundle, so new strings go into `httpwav/Localizable.xcstrings`. Modules that ship their own catalog (`NavidromeKit`, `AudioEngine`, `DesignSystem`, `WidgetFeature`, `WatchFeature`) pass `bundle: .module`. Stored keys and identifiers are never translated.
- Translations are written on [Crowdin](https://crowdin.com/project/yl33ly-music-player), never in this repository. A new string goes into its catalog as a key without localizations (`"Key" : {}`); `crowdin.yml` lists the catalogs, and Crowdin's pull request `chore: update translations` brings the translations. Until it does, the string shows in English. Don't add, change or remove a translation by hand: Crowdin rewrites each catalog from its own copy and the edit is lost.
- The website is written in English in `docs/index.html`; the pages in the language folders are generated, never edit them by hand. Run `scripts/website.py` after every change to the page. Names and demo content that stay English carry `translate="no"`; texts that `landing.js` shows sit in `data-text-…` attributes. A page is published for each `hreflang` link in the head, and the footer links to it. `.github/workflows/website.yml` writes the pages in Crowdin's pull request. `docs/privacy.html` exists only in English.
- Swift API Design Guidelines; `lowerCamelCase` static members.
- Use tokens (`Spacing`, `Radius`, `CoverMetric`, `Elevation`, `Palette`, `Emphasis`, `Stroke`, `Motion`) instead of raw numbers in views, unless the value is genuinely one-off. The website uses the same tokens as CSS variables. Their values live in `design-tokens/tokens.json`; never edit `GeneratedTokens.swift`, the generated colour sets or `docs/tokens.css` by hand.
- Log with `Logger(subsystem: AppProfile.bundleID, category: …)`. Titles, names, paths and server addresses are never logged `.public`.
- No comments in code, configuration or scripts; names carry the meaning. `// MARK:` only to divide long files.

## Stored data

- Passwords live only in the keychain. Every device keeps its own copy; `SharedSignIns` puts a second one, with address, username and name, into iCloud Keychain. Signing out never removes the shared one, or the other devices would lose the offer.
- `SettingsSync` keeps the settings listed in `SettingsSync.entries` the same through the iCloud key-value store. Add a key there only if it isn't about the device: volume, window sizes, downloads, streaming quality and the resume point stay local. Where the Mac and iOS use different keys for the same setting, both name one cloud key. Never rename a cloud key. What is synced has to match `docs/privacy.html`.
- iCloud needs an entitlement. iOS always has it; the Mac app only in the App Store build, which `testflight.yml` signs with `httpwav-mac.entitlements`. Local builds use `Local.entitlements`, the same sandbox without iCloud. `CloudAccess` checks for it, and without it the Mac app hides the switches.
- Each app and extension has its own `PrivacyInfo.xcprivacy` in its app folder. A new use of an API for which Apple requires a reason, such as `UserDefaults`, file dates, free disk space or the system uptime, needs its entry there.
- The Mac app is sandboxed: it reaches only its container, the network and files chosen in an open or save panel. A new capability needs its entitlement in both files.
- The library mirror is disposable: when a SwiftData model changes, raise `LibraryLocation.schemaVersion` and the next sync rebuilds it. Accounts, the saved queue, downloads and the scrobble backlog are not disposable and must survive an update.
- Genre artwork is drawn once and kept as an image in the caches folder: when its look changes (`GenreCanvas`, `GenreDrawing`), raise `GenreArtworkStore.edition`.
- Keys in `SettingsKey` are stored on users' devices. Don't rename one without reading the old value.
- Some names still carry the app's former name, because devices, other versions of the app or Apple know them: the bundle ids and everything derived from `dev.yl33ly.Music`, which includes the salt of the remote's key derivation, the app group, the iCloud store and the `yl33lyMusic` folders of `LibraryLocation`. Don't rename them without a migration. The URL scheme `httpwav` and the Bonjour service `_httpwav-remote._tcp` are part of what the widgets and the other devices expect; changing them cuts off older versions. The `dest` paths in `crowdin.yml` are the files' names on Crowdin; changing one loses its translations there.

## Testing

Tests live in `httpwav-kit/Tests/`, one target per module that has them, and use Swift Testing.

- `NavidromeKitTests` decode recorded Navidrome responses (`Fixtures/`). Keep the fixture data as recorded.
- `LibraryStoreTests` run sync, edits and playlists against `FakeNavidrome`, an in-process server.
- `AudioEngineTests` check `Mixdown` sample by sample without a device. The player tests need an audio output and run only with `HTTPWAV_AUDIO_DEVICE_TESTS=1`; CI runs them on pushes to `main`, in a job that never blocks.
- `PerformanceTests` run only with `HTTPWAV_PERF=1`.
- `WatchLinkTests` check the wire format and the state the watch predicts while a request is on its way.
- `WatchServerTests` check what the watch asks the server and how it reads the answers.
- `RemoteLinkTests` check the wire format, the predicted state, the key derivation and an encrypted exchange between a listener and a channel on the loopback interface.
- `MobileFeature`, `WidgetFeature` and `WatchFeature` are empty in a test run, because the tests run on macOS. Logic worth testing belongs in `httpwavCore`, `WatchLink` or below.

CI runs the kit tests and builds the apps for every pull request that isn't a draft (the iOS build includes the watch app); changes to Markdown, `docs/` or `LICENSE` alone don't start it.

## Pull requests and releases

- Pull requests are squash-merged, so the title becomes the commit on `main`. It is a Conventional Commit of type `feat`, `fix`, `perf`, `refactor`, `chore`, `docs`, `test` or `ci`, with the scope `macos` or `ios` when only one app is affected; the watch app ships inside the iOS app and uses `ios`.
- `feat`, `fix` and `perf` titles appear in the changelog and in the release notes inside the apps. Describe what users notice.
- release-please owns `CHANGELOG.md`, `version.txt` and `.release-please-manifest.json`; never edit them by hand. Paths that belong only to the iOS app or the watch app are listed under `exclude-paths` in `release-please-config.json` and don't start a Mac release. Add new iOS-only paths there.
- Renovate updates the dependencies.

## When in doubt

1. Open a neighbouring file in the same target and copy its shape.
2. Prefer fewer abstractions; three similar lines beat a half-baked helper.
3. Keep changes scoped: don't refactor and add features in one commit.
4. Read the code before reporting something as broken; some of what looks missing is a deliberate omission.
