<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/icon-dark.png">
  <img src="docs/icon.png" width="144" alt="yl33ly music icon">
</picture>

# ⇝yl33ly music

･ﾟ⋆ ♪ ♫ ･ﾟ⋆

**swiftui · swiftdata · avaudioengine · xcodegen**

native [navidrome](https://www.navidrome.org) client for mac, iphone, ipad and apple watch.<br>
your own library on the device: instant, offline, gapless.

[![ci](https://img.shields.io/github/actions/workflow/status/dmnktoe/yl33ly-music-player/ci.yml?branch=main&logo=github&logoColor=fff&label=ci&labelColor=000&style=plastic)](https://github.com/dmnktoe/yl33ly-music-player/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/dmnktoe/yl33ly-music-player?logo=semanticrelease&logoColor=fff&label=release&labelColor=000&color=0066cc&style=plastic)](https://github.com/dmnktoe/yl33ly-music-player/releases/latest)
[![translations](https://img.shields.io/badge/dynamic/xml?url=https%3A%2F%2Fbadges.crowdin.net%2Fyl33ly-music-player%2Flocalized.svg&query=%28%2F%2F%2A%5Blocal-name%28%29%3D%27text%27%5D%29%5Blast%28%29%5D&label=translations&logo=crowdin&logoColor=fff&labelColor=000&color=fff&style=plastic)](https://crowdin.com/project/yl33ly-music-player)<br>
[![swift](https://img.shields.io/badge/swift-6.2-f05138?logo=swift&logoColor=fff&labelColor=000&style=plastic)](yl33ly-music-kit/Package.swift)
[![xcode](https://img.shields.io/badge/xcode-27-fff?logo=xcode&logoColor=fff&labelColor=000&style=plastic)](#building)
[![macos](https://img.shields.io/badge/macos-27-fff?logo=apple&logoColor=fff&labelColor=000&style=plastic)](#building)
[![ios](https://img.shields.io/badge/ios-27-fff?logo=apple&logoColor=fff&labelColor=000&style=plastic)](#building)
[![navidrome](https://img.shields.io/badge/navidrome-opensubsonic-fff?labelColor=000&style=plastic)](https://www.navidrome.org)

[screenshots](#screenshots) ⋆ [features](#features) ⋆ [building](#building) ⋆ [code](#code)

▰▰▰▱▱▱▰▰▰▱▱▱▰▰▰

<img src="docs/overview.webp" alt="yl33ly music at a glance: cover flow, crossfade, the iphone remote, genres, statistics, synced lyrics, apple watch, widgets, the offline library, app icons, iphone duo, the equalizer, smart playlists and the miniplayer">

</div>

( o.o ) ·° ⋆ a navidrome client in the spirit of itunes. the library lives on the device: browsing, sorting and searching stay instant, even when the server is gone. audio streams through its own engine, gapless and crossfaded.

on the mac a full library manager: home page, track table, column browser, album grid, cover flow, mini player, menu bar player. on iphone and ipad a player with the artwork behind everything and the queue shared with the mac. on the apple watch the library and the controls for what the iphone plays.

## ⇝screenshots

<details>
<summary>mac</summary>

<table>
  <tr>
    <th colspan="2">✦ ✧ ⋆ mac ⋆ ✧ ✦</th>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/mac-home-dark.png"><img src="docs/mac-home-light.png" alt="the home page on the mac"></picture></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/mac-statistics-dark.png"><img src="docs/mac-statistics-light.png" alt="the listening statistics on the mac"></picture></td>
  </tr>
  <tr>
    <td align="center">home</td>
    <td align="center">statistics</td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/mac-songs-dark.png"><img src="docs/mac-songs-light.png" alt="the song list with the column browser on the mac"></picture></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/mac-coverflow-dark.png"><img src="docs/mac-coverflow-light.png" alt="cover flow on the mac"></picture></td>
  </tr>
  <tr>
    <td align="center">songs with the column browser</td>
    <td align="center">cover flow</td>
  </tr>
</table>

</details>

<details>
<summary>iphone</summary>

<table>
  <tr>
    <th colspan="4">♡ ♥ ♡ iphone ♡ ♥ ♡</th>
  </tr>
  <tr>
    <td align="center" width="25%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ios-home-dark.png"><img src="docs/ios-home-light.png" alt="the home page on the iphone"></picture></td>
    <td align="center" width="25%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ios-artist-dark.png"><img src="docs/ios-artist-light.png" alt="an artist on the iphone"></picture></td>
    <td align="center" width="25%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ios-album-dark.png"><img src="docs/ios-album-light.png" alt="an album on the iphone"></picture></td>
    <td align="center" width="25%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ios-player-dark.png"><img src="docs/ios-player-light.png" alt="the full player on the iphone"></picture></td>
  </tr>
  <tr>
    <td align="center">home</td>
    <td align="center">artist</td>
    <td align="center">album</td>
    <td align="center">now playing</td>
  </tr>
</table>

</details>

<details>
<summary>apple watch</summary>

<table>
  <tr>
    <th colspan="4">◌ ◎ ◌ apple watch ◌ ◎ ◌</th>
  </tr>
  <tr>
    <td align="center" width="25%"><img src="docs/watch-player.png" alt="now playing on the apple watch"></td>
    <td align="center" width="25%"><img src="docs/watch-library.png" alt="the library on the apple watch"></td>
    <td align="center" width="25%"><img src="docs/watch-lists.png" alt="the smart lists on the apple watch"></td>
    <td align="center" width="25%"><img src="docs/watch-favorites.png" alt="the favorites on the apple watch"></td>
  </tr>
  <tr>
    <td align="center">now playing</td>
    <td align="center">library</td>
    <td align="center">lists</td>
    <td align="center">favorites</td>
  </tr>
</table>

</details>

<details>
<summary>ipad</summary>

<table>
  <tr>
    <th colspan="2">▫ ▪ ▫ ipad ▫ ▪ ▫</th>
  </tr>
  <tr>
    <td align="center" colspan="2"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ipad-home-dark.png"><img src="docs/ipad-home-light.png" alt="the home page on the ipad"></picture></td>
  </tr>
  <tr>
    <td align="center" colspan="2">home</td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ipad-statistics-dark.png"><img src="docs/ipad-statistics-light.png" alt="the listening statistics on the ipad"></picture></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/ipad-albums-dark.png"><img src="docs/ipad-albums-light.png" alt="the album grid on the ipad"></picture></td>
  </tr>
  <tr>
    <td align="center">statistics</td>
    <td align="center">albums</td>
  </tr>
</table>

</details>

<details>
<summary>iphone duo</summary>

<table>
  <tr>
    <th colspan="3">◧ ◨ ◧ iphone duo ◧ ◨ ◧</th>
  </tr>
  <tr>
    <td align="center" width="40%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/duo-home-dark.png"><img src="docs/duo-home-light.png" alt="the home page on the open iphone duo"></picture></td>
    <td align="center" width="40%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/duo-statistics-dark.png"><img src="docs/duo-statistics-light.png" alt="the listening statistics on the open iphone duo"></picture></td>
    <td align="center" width="20%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/duo-closed-dark.png"><img src="docs/duo-closed-light.png" alt="the home page on the closed iphone duo"></picture></td>
  </tr>
  <tr>
    <td align="center">home, open</td>
    <td align="center">statistics, open</td>
    <td align="center">home, closed</td>
  </tr>
</table>

</details>

the pictures show the [demo library](#demo-library). its artists, albums and covers are made up.

## ⇝features

| | |
|---|---|
| ✦ **library** | local mirror with background sync, search that ignores case and accents, ratings, favourites, playlists, smart playlists with rules, several servers, offline downloads, listening statistics from the server's play history, undo |
| ☆ **home** | a mix for the time of day and more mixes from your server, new and upcoming releases, artists you don't have yet |
| ♪ **playback** | gapless, crossfade, replaygain, ten-band equalizer, queue shared with the server, lyrics, internet radio, endless mix with similar songs, scrobbling to navidrome |
| ◆ **mac** | track table, column browser, album grid, cover flow, mini player, menu bar player, get info, duplicate and gap checks, a shortcut for everything, updates through [sparkle](https://sparkle-project.org) |
| ♥ **iphone and ipad** | tabs and home sections you arrange yourself, full player, a queue you can reorder, background audio, airplay, home screen quick actions, now playing and most played widgets, a remote for the mac in the same network that also moves playback between the two. not part of a release yet |
| ◎ **apple watch** | now playing with artwork, the queue, shuffle and repeat, favourites, iphone volume on the digital crown, albums, mixes, playlists and radio from your library, complications and a smart stack widget. the music plays on the iphone. not part of a release yet |
| ◇ **outside services** | missing album tracks, artist details and pictures of suggested artists from [musicbrainz](https://musicbrainz.org) and wikimedia commons, similar artists and moods for the playlist filters from [listenbrainz](https://listenbrainz.org), station icons. each one has its own switch, listenbrainz is off until you turn it on |

▰▱▰▱▰▱ english, with a german translation. more languages are welcome on [crowdin](https://crowdin.com/project/yl33ly-music-player)

## ⇝building

you need xcode 27 and [xcodegen](https://github.com/yonaskolb/XcodeGen). the xcode project is generated from `project.yml` and not checked in.

```bash
brew install xcodegen
scripts/generate.sh
open yl33ly-music.xcodeproj
```

debug builds of the mac app are signed to run locally, so the keychain asks for your password again after every build. to sign them with your apple development certificate instead, set `YL33LY_MUSIC_DEVELOPMENT_TEAM` to your team id before you generate the project:

```bash
YL33LY_MUSIC_DEVELOPMENT_TEAM=ABCDE12345 scripts/generate.sh
```

the schemes are `yl33ly-music-mac` (macos), `yl33ly-music` (iphone and ipad, with the watch app inside) and `yl33ly-music-watch` (the watch app alone). the tests need no network:

```bash
scripts/test.sh
```

### demo library

`scripts/demo.sh` draws the covers and starts a small server on your mac with 12 invented artists, 28 albums and a listening history that always ends today. it needs python 3 and the swift compiler that comes with xcode:

```bash
scripts/demo.sh
```

sign in with `http://localhost:4533`, user `demo` and password `demo`. a debug build can do that by itself, with settings of its own next to your real account: set `YL33LY_MUSIC_PROFILE` to any name and the three `NAVIDROME_TEST_` variables from the table below.

## ⇝code

the app folders hold an entry point and resources. all real code lives in the local swift package `yl33ly-music-kit`, in modules that depend on each other in one direction:

| module | contents |
|---|---|
| `MacFeature`, `MobileFeature`, `WidgetFeature`, `WatchFeature` | the mac app, the ios app, the widgets and the watch app |
| `WatchLink`, `NowPlayingShare` | what the iphone exchanges with the watch and with its widgets |
| `RemoteLink` | what the mac and the iphone exchange in the local network when one controls the other |
| `yl33lyMusicCore` | app state both apps share: session, library in memory, playback, playlists |
| `DesignSystem`, `Tokens` | shared views and their spacing, sizes and timings |
| `LibraryStore` | the swiftdata mirror, sync, cover cache, sorting and filtering, edits, downloads |
| `AudioEngine` | progressive download, decoding, gapless mixdown, crossfade, the player on `AVAudioEngine` |
| `NavidromeKit` | the subsonic and opensubsonic client |

environment variables change how the project is generated, which tests run and what a debug build does. a release build of the app reads none of them:

| variable | effect |
|---|---|
| `YL33LY_MUSIC_DEVELOPMENT_TEAM` | read by `scripts/generate.sh`: the team id whose apple development certificate signs debug builds of the mac app |
| `YL33LY_MUSIC_AUDIO_DEVICE_TESTS` | `1` also runs the player tests, which need an audio output |
| `YL33LY_MUSIC_PERF` | any value also runs the performance tests |
| `YL33LY_MUSIC_PROFILE` | a name that gives the app its own settings and keychain entries, apart from the installed app |
| `YL33LY_MUSIC_DEMO_TRACKS` | a number of made-up tracks the app shows instead of the server's library |
| `YL33LY_MUSIC_ASSUME_PLAYABLE` | file extensions, separated by commas, that the app treats as playable |
| `YL33LY_MUSIC_AUDIO_LOG` | `1` logs once a second what the player is doing |
| `YL33LY_MUSIC_HITCH_LOG` | any value logs on the mac whenever the main thread is blocked for 100 ms or longer |
| `NAVIDROME_TEST_URL`, `NAVIDROME_TEST_USER`, `NAVIDROME_TEST_PASSWORD` | fill in the sign-in form, when all three are set |

↳↳↳ conventions are in [claude.md](CLAUDE.md)

## ⇝license

[mit](LICENSE)

╱╱ #welovemusic ╱╱

*ੈ✩‧₊˚༺☆༻*ੈ✩‧₊˚

**domenik töfflinger** · [@dmnktoe](https://github.com/dmnktoe)<br/>
**instagram** · [@icon.icon.iconn](https://instagram.com/icon.icon.iconn)
