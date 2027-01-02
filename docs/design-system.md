# Design system

The values and shared views that give httpwav one look on the Mac, iPhone and iPad, and on its website.

| Layer | Where | Contents |
| --- | --- | --- |
| Source | `design-tokens/tokens.json` | every value the apps and the website use; the only place to change one |
| Tokens | `httpwav-kit/Sources/Tokens/` | `GeneratedTokens.swift` holds the values; `Palette.swift` and `Tokens.swift` add what only SwiftUI knows, such as system colours and animation curves |
| Colour sets | `httpwav/Assets.xcassets/` | generated; colours that differ between light and dark |
| Website | `docs/tokens.css` | generated; the values as CSS variables, used by `docs/landing.css` |
| Components | `httpwav-kit/Sources/DesignSystem/` | views both apps share |

Views use a token instead of a raw number unless the value is genuinely one-off.

## Changing a value

1. Change it in `design-tokens/tokens.json`.
2. Run `python3 scripts/tokens.py`. It writes the Swift file, the colour sets and `docs/tokens.css`.
3. Commit all of them together. CI fails when a generated file doesn't match the source.

| Group in `tokens.json` | Goes to |
| --- | --- |
| `color`, `spacing`, `radius`, `cover`, `duration`, `easing` | the apps and the website |
| `app` | the apps |
| `web` | the website |

On the website a token keeps its name in kebab case: `Spacing.xl` is `--spacing-xl`, `Palette.control` is `--palette-control`, and its dark value is `--palette-control-on-dark`. Points become `rem` for spacing and `px` for radii and covers.

The website follows the system appearance. A `web` colour that differs in the dark is a `light-dark()` pair, so an element with `color-scheme: light` keeps the light values inside a dark page.

## Colour

### Roles

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `Palette.accent` | `#111112` | `#FFFFFF` | primary buttons, links, the playing track, sidebar icons on the Mac |
| `Palette.onAccent` | window background | window background | text and symbols on an accent fill |
| `Palette.favorite` | `#1DB954` | `#1DB954` | hearts, the Favorites page and its badges |
| `Palette.control` | `#0066CC` | `#2997FF` | switches, buttons and links in Settings and in popovers |
| `MacSelectionColor` | `#0066CC` | `#0A84FF` | the Mac's system accent: selected rows, the active Settings tab |
| `Palette.sidebar` | `#111112` | `#757579` | the sidebar on the iPad: symbols and the focused row, whose label iOS always draws in white |

`AccentColor`, `FavoriteColor`, `ControlColor`, `MacSelectionColor` and `SidebarColor` are colour sets. `Config/Shared.xcconfig` makes `AccentColor` the global accent; `Config/Mac.xcconfig` replaces it with `MacSelectionColor` on the Mac.

The accent is neutral on purpose. Colour belongs to the content, to favourites and to controls, so the three never compete.

### Status

| Token | Value | Used for |
| --- | --- | --- |
| `Palette.success` | system green | connected, done |
| `Palette.warning` | system orange | needs attention |
| `Palette.error` | system red | failed |
| `Palette.idle` | system gray | not connected, nothing to report |

### Surfaces

| Token | Value | Used for |
| --- | --- | --- |
| `Palette.hoverFill` | primary at 8 % | a row, tile or button under the pointer |
| `Palette.selectedFill` | primary at 14 % | a selected tile, sidebar item or toolbar button |

### Accents with a meaning

| Token | Value | Used for |
| --- | --- | --- |
| `Palette.neutralWash` | system gray | the headers of Recently Added, Recently Played, Most Played and Top Rated on the Mac, and of Most Played on the iPhone |
| `Palette.rankGold` | `#F2B329` | first place in Top Songs |
| `Palette.rankSilver` | `#99A6BA` | second place |
| `Palette.rankBronze` | `#C77845` | third place |

The widgets cannot read the app's colour sets, so their brand gradient lives in `NowPlayingShare/WidgetTint.swift` as `brandTop` `#525257`, `brand` `#2C2C2E` and `brandBottom` `#141416`.

## Spacing

| Token | Points |
| --- | --- |
| `Spacing.xxs` | 2 |
| `Spacing.xs` | 4 |
| `Spacing.s` | 8 |
| `Spacing.m` | 12 |
| `Spacing.l` | 16 |
| `Spacing.xl` | 24 |
| `Spacing.xxl` | 32 |

## Radius

| Token | Points | Used for |
| --- | --- | --- |
| `Radius.thumbnail` | 6 | covers in rows |
| `Radius.tile` | 10 | album and playlist covers |
| `Radius.artwork` | 16 | large artwork and cards: mixes, smart playlists, artists, statistics |
| `Radius.card` | 32 | Continue Listening and the headline of the statistics |

## Cover sizes

| Token | Points |
| --- | --- |
| `CoverMetric.accessory` | 30 |
| `CoverMetric.row` | 44 |
| `CoverMetric.listItem` | 52 |
| `CoverMetric.shelf` | 140 |
| `CoverMetric.tileMinimum` | 150 |
| `CoverMetric.portrait` | 180 |
| `CoverMetric.tileMaximum` | 220 |
| `CoverMetric.header` | 240 |
| `CoverMetric.heroMaximum` | 340 |

## Text sizes

Text uses the system styles (`.body`, `.callout`, `.caption`, …) and `CardFont`. Only text larger than those has a token, set with `.headlineText(size:)`, which also tightens the letters.

| Token | Points | Used for |
| --- | --- | --- |
| `TextSize.figure` | 34 | numbers in the statistics and of a server, the welcome |
| `TextSize.headline` | 38 | headlines of the large cards on Home, names of albums, playlists and artists on the Mac, names of genres on all devices |
| `TextSize.statementCompact` | 44 | the listening time in the statistics on the iPhone |
| `TextSize.statement` | 68 | the listening time in the statistics on the Mac and iPad |

## Elevation

Applied with `.elevation(_:)`.

| Token | Shadow | Used for |
| --- | --- | --- |
| `Elevation.tile` | black 18 %, radius 6, y 3 | tiles |
| `Elevation.control` | black 30 %, radius 6, y 2 | controls on artwork |
| `Elevation.artwork` | black 35 %, radius 24, y 12 | hero artwork |

## Stroke and emphasis

| Token | Value | Used for |
| --- | --- | --- |
| `Stroke.hairline` | 0.5 | outlines of covers and tiles |
| `Emphasis.secondaryOnArtwork` | 75 % | secondary text on artwork |

## Motion

Every animation steps aside for Reduce Motion.

| Token | Curve | Used for |
| --- | --- | --- |
| `Motion.hover` | ease-out, 0.15 s | the highlight under the pointer |
| `Motion.quick` | snappy, 0.2 s | press feedback and small changes |
| `Motion.standard` | smooth, 0.35 s | content that changes in place |
| `Motion.notice` | spring, response 0.48, damping 0.78 | notices that enter or leave |

## Components

`DesignSystem` holds the views both apps share. The ones most screens are built from:

| View | Purpose |
| --- | --- |
| `CoverView` | a cover from the cache, with placeholder |
| `AlbumTile`, `ReleaseTile`, `MixTile`, `GenreTile` | tiles for grids and shelves |
| `TrackLabel` | title, artists and album of a track in a row |
| `ArtistLinks` | a row of artist names that open their pages |
| `PlayShuffleButtons`, `CoverPlayButton`, `PlayPauseLabel` | playback controls |
| `PodiumTile`, `RankedArtistRow`, `PlayCountBadge` | the first three places, the ranked artists and the number of plays in Most Played |
| `CoverCascade` | several covers in steps, each smaller and further back than the one before |
| `CardFont` | title and detail of every card; on iOS a size larger than on the Mac |
| `CoverGlassCard` | clear glass over a blurred cover, for large cards; Continue Listening and the headline of the statistics, where the cover changes with the shuffle |
| `CoverWall`, `FadedCoverWall` | a tilted mosaic of covers in one colour; behind the mix for the time of day on Home, faded out towards the text |
| `TintGradient` | a colour from dark to bright, in light mode from pale to bright; behind `TintBand` |
| `TintMesh` | soft areas of one or two colours that run into each other; behind the headers of Favorites, Most Played and playlists on the Mac, and fading out behind Favorites and Most Played on the iPhone and iPad |
| `TintBand` | a flat band in a colour, edge to edge; behind Favorites and the mix for the time of day on Home |
| `heroWash(_:)` | a colour that fades into the page behind a header, equally long on every page, in light and dark |
| `SkeletonShimmer`, `TextShimmer` | loading states |
| `SummaryText` | a playlist summary that keeps its space while it loads |
| `NoticeLabel`, `StorageBar` | status and storage |

`Onboarding` holds the welcome, because the watch app needs it too:

| View | Purpose |
| --- | --- |
| `WaveStage` | forty pieces that form the colon of the logo, a wave, the covers of the demo library, its genres, two songs without a gap, an endless loop, three devices or a ring; follows a finger or the pointer |
| `OnboardingFlow` | the pages and the sign-in on the Mac, iPhone and iPad; at the end the ring opens into the app |

The covers in `DemoCovers.jpg` are those of the demo library, in the order of `scripts/demo/library.json`; `DemoAlbum` lists the same albums, and a test compares the two.

A view that only one platform needs stays in that platform's feature.
