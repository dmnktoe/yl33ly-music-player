# Changelog

## [1.24.2](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.24.1...v1.24.2) (2026-12-26)


### Fixes

* give every list the same cover header and tidy the library and toolbar ([#553](https://github.com/dmnktoe/yl33ly-music-player/issues/553)) ([3772023](https://github.com/dmnktoe/yl33ly-music-player/commit/3772023964fe492e40b98abc48d574f7c77c4bc3))

## [1.24.1](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.24.0...v1.24.1) (2026-12-26)


### Fixes

* **macos:** keep the player in the toolbar neutral unless cover colours are turned on ([#554](https://github.com/dmnktoe/yl33ly-music-player/issues/554)) ([165b902](https://github.com/dmnktoe/yl33ly-music-player/commit/165b902c0c6fc6c1af9be7b49f4bba8ba4b03a80))

## [1.24.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.23.0...v1.24.0) (2026-12-26)


### What’s New

* **ios:** let the watch and widgets start playback while the iPhone is locked ([#522](https://github.com/dmnktoe/yl33ly-music-player/issues/522)) ([13ab579](https://github.com/dmnktoe/yl33ly-music-player/commit/13ab579f5f91e0892cbfb2fed1c2a023217d8070))
* level bars that follow the sound, playlist filters by mood and genre, and new headers on iOS ([#519](https://github.com/dmnktoe/yl33ly-music-player/issues/519)) ([dc94701](https://github.com/dmnktoe/yl33ly-music-player/commit/dc9470155d3838adf6439ff4d22abe6ca35da9e8))


### Fixes

* count listening streaks across a clock change at midnight ([#537](https://github.com/dmnktoe/yl33ly-music-player/issues/537)) ([f2d0273](https://github.com/dmnktoe/yl33ly-music-player/commit/f2d02734fea53b946033dc2d696f4a995470ffaf))
* empty a playlist on the server when its last songs are removed ([#529](https://github.com/dmnktoe/yl33ly-music-player/issues/529)) ([cdbb978](https://github.com/dmnktoe/yl33ly-music-player/commit/cdbb978d6fef0d6beb18a7915ca41d883454722b))
* finish a sync when a playlist is deleted meanwhile ([#536](https://github.com/dmnktoe/yl33ly-music-player/issues/536)) ([6fa4136](https://github.com/dmnktoe/yl33ly-music-player/commit/6fa41367ddfa709615ec2fb7bc21373d40123973))
* ignore a seek that arrives after the song has changed ([#546](https://github.com/dmnktoe/yl33ly-music-player/issues/546)) ([7e57723](https://github.com/dmnktoe/yl33ly-music-player/commit/7e57723e899d4e5f3333c099dc5e3a07bab10fea))
* **ios:** find a Mac again that dropped out of the network ([#532](https://github.com/dmnktoe/yl33ly-music-player/issues/532)) ([3c0ae51](https://github.com/dmnktoe/yl33ly-music-player/commit/3c0ae51e494bbff8921e0c586ab11a29308d3b60))
* **ios:** keep music paused after a call when it was paused by hand ([#526](https://github.com/dmnktoe/yl33ly-music-player/issues/526)) ([d07f916](https://github.com/dmnktoe/yl33ly-music-player/commit/d07f9166b002eb12fa169711cf75ff97c0c981a4))
* keep a favorite, rating or play shown when it is saved during a library reload ([#544](https://github.com/dmnktoe/yl33ly-music-player/issues/544)) ([28c7bd9](https://github.com/dmnktoe/yl33ly-music-player/commit/28c7bd9550a41841b39596498f8022cb861d4120))
* keep a rating given during a sync that fails ([#535](https://github.com/dmnktoe/yl33ly-music-player/issues/535)) ([484cb8b](https://github.com/dmnktoe/yl33ly-music-player/commit/484cb8bdfd18b3d3d440ffe61f83e2c264ab7937))
* keep songs in the library when the server scans during a sync ([#524](https://github.com/dmnktoe/yl33ly-music-player/issues/524)) ([7880168](https://github.com/dmnktoe/yl33ly-music-player/commit/78801689ef81deaacc3ede1f0103b54da58ec190))
* leave the next song alone when the position knob is still held ([#539](https://github.com/dmnktoe/yl33ly-music-player/issues/539)) ([aaf2619](https://github.com/dmnktoe/yl33ly-music-player/commit/aaf26191bf92ae86ab7e0f189f78bdb66ab66faf))
* **macos:** apply a track menu's action to the song it was opened on ([#548](https://github.com/dmnktoe/yl33ly-music-player/issues/548)) ([b848de0](https://github.com/dmnktoe/yl33ly-music-player/commit/b848de0b1a6ca54bc761183d73677417d2701bf7))
* **macos:** control the radio from the Dock menu while a station plays ([#528](https://github.com/dmnktoe/yl33ly-music-player/issues/528)) ([2e2a203](https://github.com/dmnktoe/yl33ly-music-player/commit/2e2a203d28954409f90583bb81237788fd335a46))
* **macos:** keep room for the iPhone when other devices open connections to the remote ([#547](https://github.com/dmnktoe/yl33ly-music-player/issues/547)) ([6ae060d](https://github.com/dmnktoe/yl33ly-music-player/commit/6ae060dcba996d6db9c85b52a6699e601f7d75ed))
* **macos:** let Space press the focused button in a sheet ([#542](https://github.com/dmnktoe/yl33ly-music-player/issues/542)) ([85f4c98](https://github.com/dmnktoe/yl33ly-music-player/commit/85f4c982ed6d359562359bfe0b14391f3c2c2dc0))
* **macos:** skip deleted playlists when going back ([#543](https://github.com/dmnktoe/yl33ly-music-player/issues/543)) ([1aa7cd1](https://github.com/dmnktoe/yl33ly-music-player/commit/1aa7cd12e6b481b812d5635ba9d92ab9a0cb2c79))
* never derive the remote control's key without stretching the password ([#520](https://github.com/dmnktoe/yl33ly-music-player/issues/520)) ([f353f09](https://github.com/dmnktoe/yl33ly-music-player/commit/f353f097ff861687654be7bcaed93f0c9d964b8a))
* play a song announced at the last moment without a gap ([#533](https://github.com/dmnktoe/yl33ly-music-player/issues/533)) ([c0b43ea](https://github.com/dmnktoe/yl33ly-music-player/commit/c0b43ea9dfda4cb6facf85841562f8da305baadf))
* play a song to its end while the next one is still loading for a crossfade ([#534](https://github.com/dmnktoe/yl33ly-music-player/issues/534)) ([26ca4ee](https://github.com/dmnktoe/yl33ly-music-player/commit/26ca4ee614abffaa02c266f108f64c66f8e55b5b))
* remove a password from server addresses that are already stored ([#523](https://github.com/dmnktoe/yl33ly-music-player/issues/523)) ([800b3cd](https://github.com/dmnktoe/yl33ly-music-player/commit/800b3cdf19efb5d93bbf34c4f221ccafaa6df7eb))
* save favorites for many songs at once ([#525](https://github.com/dmnktoe/yl33ly-music-player/issues/525)) ([a60ad5f](https://github.com/dmnktoe/yl33ly-music-player/commit/a60ad5fe89a789476936ff01e66b859ead91ab39))
* send the password for the statistics only to Navidrome over a safe connection ([#521](https://github.com/dmnktoe/yl33ly-music-player/issues/521)) ([c53283d](https://github.com/dmnktoe/yl33ly-music-player/commit/c53283d92a8969e5c375a2515e9153ba44eb386b))
* stop loading covers from a server after signing out or switching ([#545](https://github.com/dmnktoe/yl33ly-music-player/issues/545)) ([4441b37](https://github.com/dmnktoe/yl33ly-music-player/commit/4441b3751c1e4b0932fa4a4df8184f647978eea8))

## [1.23.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.22.0...v1.23.0) (2026-12-26)


### What’s New

* give albums, playlists and genres the same calm header ([#512](https://github.com/dmnktoe/yl33ly-music-player/issues/512)) ([a30c7eb](https://github.com/dmnktoe/yl33ly-music-player/commit/a30c7ebe9619f6260dfe35f73e100c3253be75cc))
* give Songs You Love on Home a calmer look ([#496](https://github.com/dmnktoe/yl33ly-music-player/issues/496)) ([b0a8728](https://github.com/dmnktoe/yl33ly-music-player/commit/b0a87287df82913ec402610dcbc1c7496feed0b9))
* **ios:** choose the app icon from earlier ones ([#489](https://github.com/dmnktoe/yl33ly-music-player/issues/489)) ([a35e1cb](https://github.com/dmnktoe/yl33ly-music-player/commit/a35e1cb4dbf1b5d5978d9ddef66914a91238e548))
* **ios:** sort the settings like on the Mac ([#490](https://github.com/dmnktoe/yl33ly-music-player/issues/490)) ([d64d3d9](https://github.com/dmnktoe/yl33ly-music-player/commit/d64d3d92cac8e63ec91d715ed2798ef640a56feb))
* link the names in Statistics and give the page the text sizes of Home ([#514](https://github.com/dmnktoe/yl33ly-music-player/issues/514)) ([6fc7f28](https://github.com/dmnktoe/yl33ly-music-player/commit/6fc7f28df5253742d3ad29dc3d95a552749cfe09))
* **macos:** highlight the update button in the About window when there is a new version ([#492](https://github.com/dmnktoe/yl33ly-music-player/issues/492)) ([cb79f72](https://github.com/dmnktoe/yl33ly-music-player/commit/cb79f7273374ce8a81833e041728a033a83924fc))
* **macos:** line up the server bar with Now Playing in the sidebar ([#488](https://github.com/dmnktoe/yl33ly-music-player/issues/488)) ([524b09c](https://github.com/dmnktoe/yl33ly-music-player/commit/524b09c6baffa0ee23743f3db837fae8105523ee))
* **macos:** show when an iPhone or iPad is connected ([#511](https://github.com/dmnktoe/yl33ly-music-player/issues/511)) ([2048aa5](https://github.com/dmnktoe/yl33ly-music-player/commit/2048aa5f681e2a1c7874a3b95e2ff2e7324deb18))
* **macos:** sort the settings and name them like on iPhone and iPad ([#495](https://github.com/dmnktoe/yl33ly-music-player/issues/495)) ([bda4202](https://github.com/dmnktoe/yl33ly-music-player/commit/bda4202c2fa6bb06dfee91cc411cc5f21ecc7245))
* redraw the genre tiles with curved, layered symbols ([#500](https://github.com/dmnktoe/yl33ly-music-player/issues/500)) ([c81e114](https://github.com/dmnktoe/yl33ly-music-player/commit/c81e1148cb3ab75576e3546084da2503ed6679f0))
* refresh Home, Favorites and Most Played with stepped covers and calmer cards ([#498](https://github.com/dmnktoe/yl33ly-music-player/issues/498)) ([93cb0d5](https://github.com/dmnktoe/yl33ly-music-player/commit/93cb0d57b659c976b31fe02909864494335f34a1))
* show Continue Listening on Home as a Liquid Glass card ([#493](https://github.com/dmnktoe/yl33ly-music-player/issues/493)) ([b262c76](https://github.com/dmnktoe/yl33ly-music-player/commit/b262c76c1bc552247aaae72a2410f867e6886d7e))


### Fixes

* **ios:** show the widgets and the watch app in German, Spanish and French ([#506](https://github.com/dmnktoe/yl33ly-music-player/issues/506)) ([6db230c](https://github.com/dmnktoe/yl33ly-music-player/commit/6db230cd8f93e39b25b91ce69a46f9247d7e4790))
* **macos:** give the cards in Statistics the same height ([#497](https://github.com/dmnktoe/yl33ly-music-player/issues/497)) ([871aee9](https://github.com/dmnktoe/yl33ly-music-player/commit/871aee9b973ed593d17965a82d3e6e735623dc9b))
* **macos:** keep the Now Playing cover and Home still while the app starts ([#513](https://github.com/dmnktoe/yl33ly-music-player/issues/513)) ([4f2facb](https://github.com/dmnktoe/yl33ly-music-player/commit/4f2facb6e5a58f3b17a8185396737c904aefb18f))
* make the remaining interface texts translatable ([#503](https://github.com/dmnktoe/yl33ly-music-player/issues/503)) ([d8471e9](https://github.com/dmnktoe/yl33ly-music-player/commit/d8471e953ba2ee88dc92c154eb58848e8e60ca44))
* play the downloaded part of a song to its end when the connection is lost ([#507](https://github.com/dmnktoe/yl33ly-music-player/issues/507)) ([47cd322](https://github.com/dmnktoe/yl33ly-music-player/commit/47cd3221f07dbf4c1b9995d6603abb3b44eab5b7))
* show Continue Listening on Home as one tinted glass surface ([#509](https://github.com/dmnktoe/yl33ly-music-player/issues/509)) ([295988a](https://github.com/dmnktoe/yl33ly-music-player/commit/295988ad4c87d1a9b7537f5c0c5c6a1ea60f442b))
* show the app icon in graphite and silver without the glare in dark ([cc1c526](https://github.com/dmnktoe/yl33ly-music-player/commit/cc1c52661204b93ca98a1b9e411a2382b9d66c51))

## [1.22.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.21.0...v1.22.0) (2026-12-25)


### What’s New

* give the app a new icon with two glossy threes ([#480](https://github.com/dmnktoe/yl33ly-music-player/issues/480)) ([42bb49e](https://github.com/dmnktoe/yl33ly-music-player/commit/42bb49e4c1acff6711af860f28547e343e13d29a))
* tell your listening in one sentence in Statistics ([#481](https://github.com/dmnktoe/yl33ly-music-player/issues/481)) ([ba1ccbd](https://github.com/dmnktoe/yl33ly-music-player/commit/ba1ccbd76681391acd5def1ae3c29ec583e8c987))


### Fixes

* **macos:** show the selection at the top when changing how a view is shown ([#482](https://github.com/dmnktoe/yl33ly-music-player/issues/482)) ([0838abc](https://github.com/dmnktoe/yl33ly-music-player/commit/0838abc93c0e5a14e033052b56abdad5f1da3c1a))

## [1.21.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.20.2...v1.21.0) (2026-12-25)


### What’s New

* **macos:** add a setting that always shows the track time in the toolbar ([#474](https://github.com/dmnktoe/yl33ly-music-player/issues/474)) ([cdf5712](https://github.com/dmnktoe/yl33ly-music-player/commit/cdf5712e86faeab20d697f54b9fc5e781680b1a6))
* show a symbol for the topic of every release note, with what is new in blue and fixes in grey ([#475](https://github.com/dmnktoe/yl33ly-music-player/issues/475)) ([8fa7bb5](https://github.com/dmnktoe/yl33ly-music-player/commit/8fa7bb513b2b55ac1e1ab1a165de9378aee32af3))
* show each genre as a drawn tile with its own symbols and colour, and on the Mac at the top of its page ([#427](https://github.com/dmnktoe/yl33ly-music-player/issues/427)) ([4703a5e](https://github.com/dmnktoe/yl33ly-music-player/commit/4703a5e0dbcf2d94f98705590f04e483214a3125))
* show the listening time as a headline that cycles through your top album covers ([#428](https://github.com/dmnktoe/yl33ly-music-player/issues/428)) ([30154bc](https://github.com/dmnktoe/yl33ly-music-player/commit/30154bc3342350a8c10470d3bac6f89e778cfb67))


### Fixes

* **macos:** change the cover in the toolbar and in the sidebar at the same moment ([#473](https://github.com/dmnktoe/yl33ly-music-player/issues/473)) ([7b7eacc](https://github.com/dmnktoe/yl33ly-music-player/commit/7b7eacc60af92898a740ab9d137a7feeb7afc74a))

## [1.20.2](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.20.1...v1.20.2) (2026-12-25)


### Fixes

* keep a password typed into the server address out of the stored settings ([#431](https://github.com/dmnktoe/yl33ly-music-player/issues/431)) ([424db81](https://github.com/dmnktoe/yl33ly-music-player/commit/424db812b4a6b538d1b9c36831db20644dea0e3f))
* keep file paths and titles from server error messages out of the system log ([#432](https://github.com/dmnktoe/yl33ly-music-player/issues/432)) ([14f4369](https://github.com/dmnktoe/yl33ly-music-player/commit/14f4369b09f905379b934c9e44cc2e82034b6658))
* keep plays queued for the server when a sign-in page or proxy answers instead of it ([#430](https://github.com/dmnktoe/yl33ly-music-player/issues/430)) ([ed4de83](https://github.com/dmnktoe/yl33ly-music-player/commit/ed4de8314b9989cef2d756bec45544e982e5ee65))
* keep the whole saved queue when a library rebuild was interrupted ([#437](https://github.com/dmnktoe/yl33ly-music-player/issues/437)) ([5a5bb7f](https://github.com/dmnktoe/yl33ly-music-player/commit/5a5bb7f86f26bf7295b94e53026dfd45c256d40b))

## [1.20.1](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.20.0...v1.20.1) (2026-12-25)


### Fixes

* **ios:** stay signed in when the watch or a widget opens the app while the iPhone is locked ([#429](https://github.com/dmnktoe/yl33ly-music-player/issues/429)) ([74ae08d](https://github.com/dmnktoe/yl33ly-music-player/commit/74ae08d1a4834b7bbce2d2bef659684866cefdf0))

## [1.20.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.19.0...v1.20.0) (2026-12-25)


### What’s New

* **macos:** add favourite, shuffle, repeat, recent albums and the MiniPlayer to the Dock menu ([#420](https://github.com/dmnktoe/yl33ly-music-player/issues/420)) ([9192e7e](https://github.com/dmnktoe/yl33ly-music-player/commit/9192e7e3e0beb6377070f9be2b6680b46e82c2e7))
* see your listening statistics from the server's play history ([#419](https://github.com/dmnktoe/yl33ly-music-player/issues/419)) ([45a077e](https://github.com/dmnktoe/yl33ly-music-player/commit/45a077ea8e7f4a72c2c30846fe1ec7b578b0de7b))


### Fixes

* **macos:** give the three buttons in the About window the same width ([#418](https://github.com/dmnktoe/yl33ly-music-player/issues/418)) ([eeffadb](https://github.com/dmnktoe/yl33ly-music-player/commit/eeffadb8608cb984443afd97ec63980837a36db1))

## [1.19.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.18.0...v1.19.0) (2026-12-25)


### What’s New

* control the Mac from iPhone and iPad in the same network ([#417](https://github.com/dmnktoe/yl33ly-music-player/issues/417)) ([c14df76](https://github.com/dmnktoe/yl33ly-music-player/commit/c14df7620f80387d1190d974549935ef3bc807ee))
* **macos:** switch to the MiniPlayer from the sidebar, and keep the menu bar player steady while you change the volume ([#415](https://github.com/dmnktoe/yl33ly-music-player/issues/415)) ([aece3f7](https://github.com/dmnktoe/yl33ly-music-player/commit/aece3f7da5622056e9120cffb9cbb89614015811))
* show what’s new after an update and read the release notes inside the apps ([#416](https://github.com/dmnktoe/yl33ly-music-player/issues/416)) ([627a3d2](https://github.com/dmnktoe/yl33ly-music-player/commit/627a3d2def4c7ba95951b1658977e87f3d318f2d))


### Fixes

* **macos:** keep Play in album, artist and playlist headers readable while the window is in the background ([#413](https://github.com/dmnktoe/yl33ly-music-player/issues/413)) ([96d10bb](https://github.com/dmnktoe/yl33ly-music-player/commit/96d10bb1b70e32b80819001407d3d78a66fcd761))

## [1.18.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.17.1...v1.18.0) (2026-12-25)


### What’s New

* **macos:** choose Light or Dark and switch off cover colours in the toolbar and headers in Appearance settings ([#410](https://github.com/dmnktoe/yl33ly-music-player/issues/410)) ([0eead7f](https://github.com/dmnktoe/yl33ly-music-player/commit/0eead7fa081c03290ce5981c00f3437940115895))
* **macos:** redesign the MiniPlayer and the menu bar player around the cover ([#411](https://github.com/dmnktoe/yl33ly-music-player/issues/411)) ([4fa9d79](https://github.com/dmnktoe/yl33ly-music-player/commit/4fa9d793d52f1252147253bb4b4b96d805bf35db))


### Fixes

* **macos:** show Albums, Compilations, Artists and Genres at your place right away when you change the view ([#408](https://github.com/dmnktoe/yl33ly-music-player/issues/408)) ([93462b7](https://github.com/dmnktoe/yl33ly-music-player/commit/93462b73c0ebc8ee5c04fae5982b11dcc4149620))

## [1.17.1](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.17.0...v1.17.1) (2026-12-25)


### Fixes

* show the apps as yl33ly Music again on the Home Screen and in the Mac menu bar ([#406](https://github.com/dmnktoe/yl33ly-music-player/issues/406)) ([69962e4](https://github.com/dmnktoe/yl33ly-music-player/commit/69962e4d002e04c6ccdb292d6335db923f4ad18b))

## [1.17.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.16.0...v1.17.0) (2026-12-25)


### What’s New

* **ios:** give the widgets a plain white or dark surface when idle and livelier cover colours with readable text while playing ([#400](https://github.com/dmnktoe/yl33ly-music-player/issues/400)) ([b4fcbdd](https://github.com/dmnktoe/yl33ly-music-player/commit/b4fcbddec6131c37ff51b2314cb2cd99de88180b))
* **macos:** group the songs of an album under a heading for each disc ([#395](https://github.com/dmnktoe/yl33ly-music-player/issues/395)) ([75191a7](https://github.com/dmnktoe/yl33ly-music-player/commit/75191a7e7b2a25f2696fd3ba6dfeecff618d59f2))


### Fixes

* **ios:** show Settings controls in blue, colour the Playback row and keep symbols visible on the neutral accent on the watch ([#394](https://github.com/dmnktoe/yl33ly-music-player/issues/394)) ([12b4e98](https://github.com/dmnktoe/yl33ly-music-player/commit/12b4e987df29e9f2ee164066b538c5e3535c38b0))
* **macos:** keep the scroll position in Tracks when switching between Song List and Album List ([#399](https://github.com/dmnktoe/yl33ly-music-player/issues/399)) ([475af75](https://github.com/dmnktoe/yl33ly-music-player/commit/475af75eb280dd6ede84b0e62ec792d5187017f5))
* **macos:** keep your place in Albums, Compilations, Artists and Genres when you change the view ([#401](https://github.com/dmnktoe/yl33ly-music-player/issues/401)) ([3026d4c](https://github.com/dmnktoe/yl33ly-music-player/commit/3026d4cdf88401c4a7971aa590a53990f6d309d8))
* **macos:** show the link pointer over the Random Songs buttons, Missing Tracks and Endless Mix ([#403](https://github.com/dmnktoe/yl33ly-music-player/issues/403)) ([b199e6a](https://github.com/dmnktoe/yl33ly-music-player/commit/b199e6a882b98c5e08980239af8869924fbff677))
* show cover colours without a grey veil in headers, the toolbar and the Play button ([#397](https://github.com/dmnktoe/yl33ly-music-player/issues/397)) ([bb40bcd](https://github.com/dmnktoe/yl33ly-music-player/commit/bb40bcd6f320efdf0ad3247fe150c9772f45e605))
* show Shuffle in black or white next to the coloured Play button ([#404](https://github.com/dmnktoe/yl33ly-music-player/issues/404)) ([e3cc647](https://github.com/dmnktoe/yl33ly-music-player/commit/e3cc647f1a799f6a6c815afd8028a1a403da3e07))

## [1.16.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.15.0...v1.16.0) (2026-12-25)


### What’s New

* continue the play queue and position from your other device ([#382](https://github.com/dmnktoe/yl33ly-music-player/issues/382)) ([5868c2b](https://github.com/dmnktoe/yl33ly-music-player/commit/5868c2bdfaa152c92e46374a314eec928c722354))
* **macos:** add an Appearance tab in Settings with a pure black option for Dark Mode ([#388](https://github.com/dmnktoe/yl33ly-music-player/issues/388)) ([b33bf45](https://github.com/dmnktoe/yl33ly-music-player/commit/b33bf457802c4a1c2463a174db5a580212b9ba56))
* **macos:** play a track from its cover or from a hover button in track lists ([#391](https://github.com/dmnktoe/yl33ly-music-player/issues/391)) ([3af4988](https://github.com/dmnktoe/yl33ly-music-player/commit/3af4988688c111590ea683eaaff33527c1d09161))
* **macos:** reorder Home sections by dragging anywhere on a row, with handles and switches ([#392](https://github.com/dmnktoe/yl33ly-music-player/issues/392)) ([1bca809](https://github.com/dmnktoe/yl33ly-music-player/commit/1bca809a296a46731a956a961b0ba7bc5d3a7037))
* make the accent black and white, favorites green and controls blue ([#387](https://github.com/dmnktoe/yl33ly-music-player/issues/387)) ([d3396b3](https://github.com/dmnktoe/yl33ly-music-player/commit/d3396b37f5f5cc88d04561479336aa53cf20efb7))


### Fixes

* cut a long artist line at one place instead of squeezing every name ([#393](https://github.com/dmnktoe/yl33ly-music-player/issues/393)) ([197f008](https://github.com/dmnktoe/yl33ly-music-player/commit/197f008f473a25698310fdb1b6b485c4827f3926))
* give the app icon a softer sheen, a lighter disc in light appearance, less glare in dark and a hub that stays clear at small sizes ([#385](https://github.com/dmnktoe/yl33ly-music-player/issues/385)) ([986640e](https://github.com/dmnktoe/yl33ly-music-player/commit/986640e805a76f74691bd0d863a2d6565a2dc504))
* **macos:** scroll the artist line in the toolbar instead of cutting it off ([#383](https://github.com/dmnktoe/yl33ly-music-player/issues/383)) ([04a5912](https://github.com/dmnktoe/yl33ly-music-player/commit/04a5912ec9b043669b4aaf683e0f12dc75c9b2a1))
* **macos:** soften resting sidebar icons and keep the bold title on the selected row ([#390](https://github.com/dmnktoe/yl33ly-music-player/issues/390)) ([37b1301](https://github.com/dmnktoe/yl33ly-music-player/commit/37b13016dabd1a670fc21263853e169bd0e1b257))


### Faster

* **macos:** scroll the toolbar title smoothly and fade it at the edges ([#389](https://github.com/dmnktoe/yl33ly-music-player/issues/389)) ([da5059f](https://github.com/dmnktoe/yl33ly-music-player/commit/da5059fe12066d24863d9980e8f7bb5c8270b75e))

## [1.15.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.14.0...v1.15.0) (2026-12-24)


### What’s New

* new glass CD app icon with a blue-violet accent color, and Home as the title of the iPhone home page ([#371](https://github.com/dmnktoe/yl33ly-music-player/issues/371)) ([14e1163](https://github.com/dmnktoe/yl33ly-music-player/commit/14e11637a93139252f6335d1ccd1149120929fa7))
* restyle the Continue Listening card and the top search result as a plain tile with a labelled Play button ([#373](https://github.com/dmnktoe/yl33ly-music-player/issues/373)) ([73db029](https://github.com/dmnktoe/yl33ly-music-player/commit/73db0291193295987bb45603a872e7e3ee918d02))
* show the apps as NaviTunes on the Home Screen and in the Mac menu bar ([#379](https://github.com/dmnktoe/yl33ly-music-player/issues/379)) ([127787e](https://github.com/dmnktoe/yl33ly-music-player/commit/127787e00ba5fdd14e1617c21be74c232a263723))


### Fixes

* draw the medals on covers as a plain disc without an inner ring ([#376](https://github.com/dmnktoe/yl33ly-music-player/issues/376)) ([2fc1455](https://github.com/dmnktoe/yl33ly-music-player/commit/2fc1455bebb4a808f727d87889ac8fbbb5733743))
* give the app icon a clean dark edge in light appearance ([#380](https://github.com/dmnktoe/yl33ly-music-player/issues/380)) ([219ef15](https://github.com/dmnktoe/yl33ly-music-player/commit/219ef1576751cfd25499395401fb29af871264d3))
* **ios:** let the Favorites header run up behind the navigation bar, and label Shuffle in white on Favorites and Most Played ([#378](https://github.com/dmnktoe/yl33ly-music-player/issues/378)) ([d9ec22d](https://github.com/dmnktoe/yl33ly-music-player/commit/d9ec22da271c167f781b5a8d05cd10fd7d9deec2))
* keep Play and Pause next to their icon and blend between the two ([#377](https://github.com/dmnktoe/yl33ly-music-player/issues/377)) ([beebeb3](https://github.com/dmnktoe/yl33ly-music-player/commit/beebeb3cba8ab6d4e36dd5abef0e085c92ddc1bd))
* **macos:** keep the title of Favorites and Most Played where other playlists have it, with the Most Played podium on the right ([#375](https://github.com/dmnktoe/yl33ly-music-player/issues/375)) ([a873dcc](https://github.com/dmnktoe/yl33ly-music-player/commit/a873dcc5f933e14e5d1da2c2dcd81c7732e8bc19))
* redesign the Favorites and Most Played headers and make Home on the Mac customizable ([#368](https://github.com/dmnktoe/yl33ly-music-player/issues/368)) ([16ea52e](https://github.com/dmnktoe/yl33ly-music-player/commit/16ea52ea901f0d4ff3154143483676d7ab814482))

## [1.14.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.13.0...v1.14.0) (2026-12-24)


### What’s New

* bring the new queue to the Mac and close the lyrics window from its button ([#363](https://github.com/dmnktoe/yl33ly-music-player/issues/363)) ([2c73156](https://github.com/dmnktoe/yl33ly-music-player/commit/2c731568a3b780036686031018dc3fbbf3459ebf))
* continue albums where you stopped and show Pause while they play ([#361](https://github.com/dmnktoe/yl33ly-music-player/issues/361)) ([39e8d1f](https://github.com/dmnktoe/yl33ly-music-player/commit/39e8d1f187990d2d16c579fb0f99abc6de2e61f5))
* **ios:** tidier playlist page and pull to refresh for playlists ([#364](https://github.com/dmnktoe/yl33ly-music-player/issues/364)) ([249837c](https://github.com/dmnktoe/yl33ly-music-player/commit/249837cf6a8dfdc1e676f05bf2c1f8f8e207a54b))
* **macos:** show when songs were added in Recently Added and center the empty Home page ([#366](https://github.com/dmnktoe/yl33ly-music-player/issues/366)) ([8044028](https://github.com/dmnktoe/yl33ly-music-player/commit/8044028965cd09431b94fb96328caac60dd7ad5e))
* show Made for You with your playlists and redesign Favorites and Most Played ([#365](https://github.com/dmnktoe/yl33ly-music-player/issues/365)) ([00fe445](https://github.com/dmnktoe/yl33ly-music-player/commit/00fe44598c4f5dbd31381fcb5caab3f4f55de435))

## [1.13.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.12.0...v1.13.0) (2026-12-23)


### What’s New

* **ios:** make choosing and ordering tabs easier to follow ([#338](https://github.com/dmnktoe/yl33ly-music-player/issues/338)) ([c18cd8c](https://github.com/dmnktoe/yl33ly-music-player/commit/c18cd8ca71e8707cbf4ffe457afae42f435c5ddd))
* **ios:** show missing album tracks from MusicBrainz ([#340](https://github.com/dmnktoe/yl33ly-music-player/issues/340)) ([fa94234](https://github.com/dmnktoe/yl33ly-music-player/commit/fa94234e9d116d25d2361e5a133293952c3ec545))
* new CD app icon, pink accent and a tidier iPhone home and artist page ([#353](https://github.com/dmnktoe/yl33ly-music-player/issues/353)) ([8dc392d](https://github.com/dmnktoe/yl33ly-music-player/commit/8dc392dee882be8acf5ab16167f3a6c2cb6ddd3c))
* **playback:** keep similar songs playing with an endless mix ([#342](https://github.com/dmnktoe/yl33ly-music-player/issues/342)) ([55c60c0](https://github.com/dmnktoe/yl33ly-music-player/commit/55c60c035952937f9590f22d0d2f159e3c6eddde))
* **settings:** choose which outside services the app may contact ([#343](https://github.com/dmnktoe/yl33ly-music-player/issues/343)) ([71d5cc6](https://github.com/dmnktoe/yl33ly-music-player/commit/71d5cc6728fea7da8356c3ea8a58e80860f257ee))
* show new and upcoming releases on Home ([#344](https://github.com/dmnktoe/yl33ly-music-player/issues/344)) ([2c72145](https://github.com/dmnktoe/yl33ly-music-player/commit/2c72145ba16b56b145ab4f2c578872f9dcf488f5))
* show server-made mixes on their own Home shelf ([#335](https://github.com/dmnktoe/yl33ly-music-player/issues/335)) ([3e78a51](https://github.com/dmnktoe/yl33ly-music-player/commit/3e78a515c07b3bf8f28df9c0a685a8aefd28a2fb))
* start an Endless Mix right away and reorder the queue on iPhone ([#356](https://github.com/dmnktoe/yl33ly-music-player/issues/356)) ([99cf516](https://github.com/dmnktoe/yl33ly-music-player/commit/99cf516e1e1733c96d395efd20f40bd6125348ef))
* suggest artists that are not in the library ([#345](https://github.com/dmnktoe/yl33ly-music-player/issues/345)) ([010a1b6](https://github.com/dmnktoe/yl33ly-music-player/commit/010a1b660b8e3657784a0696cc30017fa5204f42))


### Fixes

* don't queue songs again that already played when turning shuffle on ([#350](https://github.com/dmnktoe/yl33ly-music-player/issues/350)) ([ab781ab](https://github.com/dmnktoe/yl33ly-music-player/commit/ab781ab77e54bccafc849bb2910e8aa7d84f7d68))
* keep Play and Pause labels aligned and readable in light and dark mode ([#349](https://github.com/dmnktoe/yl33ly-music-player/issues/349)) ([c48c8ee](https://github.com/dmnktoe/yl33ly-music-player/commit/c48c8eecfd8ca32a7348c5d7e1b8b02fbca7720e))
* **macos:** bring back the native settings tabs ([#352](https://github.com/dmnktoe/yl33ly-music-player/issues/352)) ([c755be9](https://github.com/dmnktoe/yl33ly-music-player/commit/c755be972f24901fde9c4d3cec299a28bf0fd22b))
* **macos:** keep the Home loading skeleton steady at every window size ([#336](https://github.com/dmnktoe/yl33ly-music-player/issues/336)) ([4719553](https://github.com/dmnktoe/yl33ly-music-player/commit/47195533edc284ba855e260675aa10c41218df5b))
* **macos:** show the active settings tab in the primary color ([#346](https://github.com/dmnktoe/yl33ly-music-player/issues/346)) ([90c9c42](https://github.com/dmnktoe/yl33ly-music-player/commit/90c9c429ecea51d9204539a52f466501241cc22a))
* try again when MusicBrainz is busy ([#351](https://github.com/dmnktoe/yl33ly-music-player/issues/351)) ([87b7dba](https://github.com/dmnktoe/yl33ly-music-player/commit/87b7dba42acb4be526411836ef00f210f9d5e884))

## [1.12.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.11.0...v1.12.0) (2026-12-22)


### What’s New

* **ios:** add Home Screen quick actions ([#317](https://github.com/dmnktoe/yl33ly-music-player/issues/317)) ([30e212a](https://github.com/dmnktoe/yl33ly-music-player/commit/30e212a5626abd2d3457cb7cbc6c1e3069bd3450))
* **macos:** add favorite and track context menu to Now Playing toolbar ([#313](https://github.com/dmnktoe/yl33ly-music-player/issues/313)) ([06b4995](https://github.com/dmnktoe/yl33ly-music-player/commit/06b4995acf55d5b19d4ad89b50c3f4454be10c42))


### Fixes

* **ios:** adapt accessory playback controls to tab bar placement ([#312](https://github.com/dmnktoe/yl33ly-music-player/issues/312)) ([8d49a57](https://github.com/dmnktoe/yl33ly-music-player/commit/8d49a57b161cc246fcf3c88d01c576df7570c783))
* **macos:** align Most Played header with playlist metadata ([#315](https://github.com/dmnktoe/yl33ly-music-player/issues/315)) ([559ec09](https://github.com/dmnktoe/yl33ly-music-player/commit/559ec09d0ab0c7fb6f4a7f14ba5ed0486f3c989f))
* **macos:** compact track list status and numbering columns ([#314](https://github.com/dmnktoe/yl33ly-music-player/issues/314)) ([cad03fa](https://github.com/dmnktoe/yl33ly-music-player/commit/cad03fa63930bee6380ad33f2066791e9ea5f545))

## [1.11.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.10.2...v1.11.0) (2026-12-21)


### What’s New

* **favorites:** confirm favorite changes with native toasts and haptics ([#298](https://github.com/dmnktoe/yl33ly-music-player/issues/298)) ([25a3648](https://github.com/dmnktoe/yl33ly-music-player/commit/25a3648c8349246196211077c74cf4c93ee076c9))
* **ios:** refresh home, search and library navigation ([#259](https://github.com/dmnktoe/yl33ly-music-player/issues/259)) ([d8bfc59](https://github.com/dmnktoe/yl33ly-music-player/commit/d8bfc594797b6903476c82ce0814c28a2bb470e8))
* **macos:** add chromatic glass and ambient artwork to Now Playing ([#294](https://github.com/dmnktoe/yl33ly-music-player/issues/294)) ([d36d10b](https://github.com/dmnktoe/yl33ly-music-player/commit/d36d10b4b516c29b7124b8b1f603aa570ecf6f8b))
* use black and white accents and keep favorites pink on iOS and macOS ([#308](https://github.com/dmnktoe/yl33ly-music-player/issues/308)) ([55d6878](https://github.com/dmnktoe/yl33ly-music-player/commit/55d6878eb403afe36706484cc317a6b1c03b9265))
* use the disk app icon on iOS and macOS ([#303](https://github.com/dmnktoe/yl33ly-music-player/issues/303)) ([0369492](https://github.com/dmnktoe/yl33ly-music-player/commit/03694923a734422f8ecb18688250dfabbef94817))


### Fixes

* **macos:** align the server footer with the library status bar ([#307](https://github.com/dmnktoe/yl33ly-music-player/issues/307)) ([2c19dc2](https://github.com/dmnktoe/yl33ly-music-player/commit/2c19dc26261e40e89971bbc3ea2d007cefffd384))
* **macos:** distinguish selected, hovered and pressed view controls ([#306](https://github.com/dmnktoe/yl33ly-music-player/issues/306)) ([11b27db](https://github.com/dmnktoe/yl33ly-music-player/commit/11b27db00501b27263f2bc4ad6cd56d4895a92f1))
* **macos:** resize Home album grids as the window changes ([#302](https://github.com/dmnktoe/yl33ly-music-player/issues/302)) ([ba1640f](https://github.com/dmnktoe/yl33ly-music-player/commit/ba1640f51c02705ff4ffc344547d4cf66adbb5ec))
* **macos:** show active shuffle and repeat modes in the toolbar ([#305](https://github.com/dmnktoe/yl33ly-music-player/issues/305)) ([69f119c](https://github.com/dmnktoe/yl33ly-music-player/commit/69f119cdace1c83db23e76b30dfd5f68473e72c2))
* **macos:** use a subtle highlight for selected sidebar rows ([#304](https://github.com/dmnktoe/yl33ly-music-player/issues/304)) ([c29b478](https://github.com/dmnktoe/yl33ly-music-player/commit/c29b478f23a735b3f88b2dff070f906ecab06c60))

## [1.10.2](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.10.1...v1.10.2) (2026-12-20)


### Fixes

* **macos:** preserve sidebar focus when opening cover flow ([#287](https://github.com/dmnktoe/yl33ly-music-player/issues/287)) ([04b5c8f](https://github.com/dmnktoe/yl33ly-music-player/commit/04b5c8fc2ba2fa949d9d23b578a25ddb9b051c11))

## [1.10.1](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.10.0...v1.10.1) (2026-12-20)


### Fixes

* **macos:** add pointer cursor to header playback buttons ([#284](https://github.com/dmnktoe/yl33ly-music-player/issues/284)) ([4e774ee](https://github.com/dmnktoe/yl33ly-music-player/commit/4e774eed2154afa1beb2867f80ac4171403e6c4b))
* **macos:** enable grid mode for playlists and radio ([#282](https://github.com/dmnktoe/yl33ly-music-player/issues/282)) ([410aadf](https://github.com/dmnktoe/yl33ly-music-player/commit/410aadf7fec2ce5c1c86cd75c2a5e23e899c15dc))
* **macos:** keep sidebar playback indicator static ([#281](https://github.com/dmnktoe/yl33ly-music-player/issues/281)) ([8745081](https://github.com/dmnktoe/yl33ly-music-player/commit/8745081468d3e1af7b93b061b5edb2f28c0ffffe))

## [1.10.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.9.0...v1.10.0) (2026-12-20)


### What’s New

* **library:** let users hide featured-only artists ([#225](https://github.com/dmnktoe/yl33ly-music-player/issues/225)) ([76efd13](https://github.com/dmnktoe/yl33ly-music-player/commit/76efd13f8f0d02a84a481f6121d0a46894966112))
* **macos:** add SF Symbols to View and Song menu commands ([#224](https://github.com/dmnktoe/yl33ly-music-player/issues/224)) ([cbabd55](https://github.com/dmnktoe/yl33ly-music-player/commit/cbabd553b0adf0fd27f3fc0acab4d6768a3e3a3c))
* **macos:** refine menu bar player and settings ([#258](https://github.com/dmnktoe/yl33ly-music-player/issues/258)) ([a595476](https://github.com/dmnktoe/yl33ly-music-player/commit/a595476c9d2c438f40dc390b7984666e53192651))
* **macos:** refine track column menus and view options ([#252](https://github.com/dmnktoe/yl33ly-music-player/issues/252)) ([d8db627](https://github.com/dmnktoe/yl33ly-music-player/commit/d8db6274154fb6ff5176ffcebd09bf80f7c143ee))
* **macos:** shared track components ([#250](https://github.com/dmnktoe/yl33ly-music-player/issues/250)) ([b13061e](https://github.com/dmnktoe/yl33ly-music-player/commit/b13061e5e508712c0242697ead4ec3c1a4d35fd2))


### Fixes

* **ci:** use pull_request for semantic title validation ([#218](https://github.com/dmnktoe/yl33ly-music-player/issues/218)) ([7459b5d](https://github.com/dmnktoe/yl33ly-music-player/commit/7459b5de52d17a10519d7523db24a50de7a68d03))
* **home:** keep macOS Home content stable across visits ([#221](https://github.com/dmnktoe/yl33ly-music-player/issues/221)) ([41c12ef](https://github.com/dmnktoe/yl33ly-music-player/commit/41c12efa2276814e398e74a4ec4768b28477109b))
* **mac:** keep Most Played rankings stable until leaving the view ([#222](https://github.com/dmnktoe/yl33ly-music-player/issues/222)) ([71d7dcb](https://github.com/dmnktoe/yl33ly-music-player/commit/71d7dcb3e7a2401e1258729c37eb114fa46c5345))
* **macos:** add missing header and toolbar hover tooltips ([#271](https://github.com/dmnktoe/yl33ly-music-player/issues/271)) ([2daa153](https://github.com/dmnktoe/yl33ly-music-player/commit/2daa1534fbd54ef4913f907e2f4dae6b46a20849))
* **macos:** align library page headlines and content spacing ([#268](https://github.com/dmnktoe/yl33ly-music-player/issues/268)) ([6fe102c](https://github.com/dmnktoe/yl33ly-music-player/commit/6fe102cfbdbc36c2b8b0600feeafb5b8e88d0225))
* **macos:** disable compact list in album views ([#277](https://github.com/dmnktoe/yl33ly-music-player/issues/277)) ([ab103d7](https://github.com/dmnktoe/yl33ly-music-player/commit/ab103d7b243682d4f21354168970e01b17e2900d))
* **macos:** enable sidebar songs double-click playback ([#276](https://github.com/dmnktoe/yl33ly-music-player/issues/276)) ([8b97b95](https://github.com/dmnktoe/yl33ly-music-player/commit/8b97b95b7aac59be69f7ac2b1c357d42f484e861))
* **macos:** improve playlist sorting and track reordering ([#251](https://github.com/dmnktoe/yl33ly-music-player/issues/251)) ([489da77](https://github.com/dmnktoe/yl33ly-music-player/commit/489da777c724d58178b557ceb28fa5198e1dc061))
* **macos:** keep Home scrollbar visible and subtitle on one line ([#261](https://github.com/dmnktoe/yl33ly-music-player/issues/261)) ([417486b](https://github.com/dmnktoe/yl33ly-music-player/commit/417486ba5ff46ad00467df243d80d2f4bebe4358))
* **macos:** make album list artwork and captions navigable ([ecfd715](https://github.com/dmnktoe/yl33ly-music-player/commit/ecfd715d328bf0b73c5121f2694b44a6453f92b9))
* **macos:** move missing album tracks to a compact menu ([#262](https://github.com/dmnktoe/yl33ly-music-player/issues/262)) ([2787291](https://github.com/dmnktoe/yl33ly-music-player/commit/2787291dcfccbc30f604b0140106af973b218f15))
* **macos:** open Home with Command+1 ([#223](https://github.com/dmnktoe/yl33ly-music-player/issues/223)) ([7fe1dec](https://github.com/dmnktoe/yl33ly-music-player/commit/7fe1dece14081bac3ccb8aa477dc2427ce633999))
* **macos:** preserve library navigation and display state ([#257](https://github.com/dmnktoe/yl33ly-music-player/issues/257)) ([f5039a8](https://github.com/dmnktoe/yl33ly-music-player/commit/f5039a8e6cd6d872b8aea651bf191574cb4e8e16))
* **macos:** prevent favorites and playlist entry flicker ([#278](https://github.com/dmnktoe/yl33ly-music-player/issues/278)) ([a0f9a94](https://github.com/dmnktoe/yl33ly-music-player/commit/a0f9a948e49ec870cefba3373144bc936531d3e8))
* **macos:** refine artist track actions and favorite toggle ([0447629](https://github.com/dmnktoe/yl33ly-music-player/commit/04476297dd2850562cf8d99633cf6114d4da84c4))
* **macos:** refine artist track grid hover and context actions ([#266](https://github.com/dmnktoe/yl33ly-music-player/issues/266)) ([1d72a9a](https://github.com/dmnktoe/yl33ly-music-player/commit/1d72a9a1824c0480e0cf2e296b1a69da4489e21f))
* **macos:** refine sidebar icon sizing ([#279](https://github.com/dmnktoe/yl33ly-music-player/issues/279)) ([b67f48e](https://github.com/dmnktoe/yl33ly-music-player/commit/b67f48e17256a6807b0f1bc6463ec7980e89bafc))
* **macos:** refine toolbar, library navigation and playback ([#264](https://github.com/dmnktoe/yl33ly-music-player/issues/264)) ([4fdea79](https://github.com/dmnktoe/yl33ly-music-player/commit/4fdea79d8edbc44c4bac355c47a4373cbabcfae1))
* **macos:** stabilize player and library rendering ([#253](https://github.com/dmnktoe/yl33ly-music-player/issues/253)) ([7f9962b](https://github.com/dmnktoe/yl33ly-music-player/commit/7f9962b18dd1de00d085895a80c5233731471b02))
* **macos:** stabilize toolbar resizing and use native settings tabs ([#265](https://github.com/dmnktoe/yl33ly-music-player/issues/265)) ([d771792](https://github.com/dmnktoe/yl33ly-music-player/commit/d771792e42f76e7e013235b6a63e71bb469d52bb))
* **macos:** unify layout and design system ([#256](https://github.com/dmnktoe/yl33ly-music-player/issues/256)) ([5f6b412](https://github.com/dmnktoe/yl33ly-music-player/commit/5f6b412fef62c6e6fc5a243a1e4461a813226b5e))
* **macos:** unify library scrolling and display mode transitions ([#272](https://github.com/dmnktoe/yl33ly-music-player/issues/272)) ([3868a48](https://github.com/dmnktoe/yl33ly-music-player/commit/3868a482e12698622731353c84575d93b8ac5e3d))
* **macos:** unify search and home hero card interactions ([#267](https://github.com/dmnktoe/yl33ly-music-player/issues/267)) ([f50c0d0](https://github.com/dmnktoe/yl33ly-music-player/commit/f50c0d014f7cdcb663e7aeb40fc223b3e73e7679))
* **playback:** match streaming delegate QoS to playback ([#260](https://github.com/dmnktoe/yl33ly-music-player/issues/260)) ([2279be7](https://github.com/dmnktoe/yl33ly-music-player/commit/2279be771214ca2c1f48e17be80c67ddfdc57ace))
* **playback:** respect shuffle mode when double-clicking playlists ([#239](https://github.com/dmnktoe/yl33ly-music-player/issues/239)) ([0afc569](https://github.com/dmnktoe/yl33ly-music-player/commit/0afc56915481795e2c482cbc1b6ec2d5e8858588))

## [1.9.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.8.0...v1.9.0) (2026-12-18)


### What’s New

* **mac:** grouped player toolbar, native view picker, hard scroll edge ([#204](https://github.com/dmnktoe/yl33ly-music-player/issues/204)) ([18722e8](https://github.com/dmnktoe/yl33ly-music-player/commit/18722e85186fbf0d2962e5bd2283ef9efc7d860b))
* **mac:** the player moves into the toolbar ([#202](https://github.com/dmnktoe/yl33ly-music-player/issues/202)) ([32d9000](https://github.com/dmnktoe/yl33ly-music-player/commit/32d900080dcdc869412cc967cf163ad984d473f9))

## [1.8.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.7.0...v1.8.0) (2026-12-18)


### What’s New

* a lower iOS favorites hero, smooth Play/Pause, Sync in the Mac toolbar ([#200](https://github.com/dmnktoe/yl33ly-music-player/issues/200)) ([8cca21b](https://github.com/dmnktoe/yl33ly-music-player/commit/8cca21b1f1b256a7c310e6f0d2053ab5c97ca8c7))
* **mac:** calmer toolbar toggles and headlines above the browse grids ([#196](https://github.com/dmnktoe/yl33ly-music-player/issues/196)) ([92915fa](https://github.com/dmnktoe/yl33ly-music-player/commit/92915fa81197d12f5b94e6116ab10bbe03226f8e))
* **mac:** one history across the library, pointers on Home, steadier lists ([#198](https://github.com/dmnktoe/yl33ly-music-player/issues/198)) ([f0293ac](https://github.com/dmnktoe/yl33ly-music-player/commit/f0293ac23ea4041cf5dde309ee69772113c7de2c))
* **mac:** the app knows which playlist is playing ([#194](https://github.com/dmnktoe/yl33ly-music-player/issues/194)) ([10282ba](https://github.com/dmnktoe/yl33ly-music-player/commit/10282ba3ea7eb198470f0763e00a901c62765154))


### Fixes

* **mac:** a heart over the favorite column, scroll bars on every page ([#199](https://github.com/dmnktoe/yl33ly-music-player/issues/199)) ([773c93f](https://github.com/dmnktoe/yl33ly-music-player/commit/773c93fd1cf2128229214d83c582d851655c962a))

## [1.7.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.6.0...v1.7.0) (2026-12-18)


### What’s New

* **mac:** a heart before every song, and an always visible scroll bar ([#193](https://github.com/dmnktoe/yl33ly-music-player/issues/193)) ([a946640](https://github.com/dmnktoe/yl33ly-music-player/commit/a9466403f11e51c9cc707f262014983b906f2997))

## [1.6.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.5.0...v1.6.0) (2026-12-18)


### What’s New

* **mac:** double-click a playlist in the sidebar to play it ([#187](https://github.com/dmnktoe/yl33ly-music-player/issues/187)) ([2eb3588](https://github.com/dmnktoe/yl33ly-music-player/commit/2eb3588e6b074f8c072ae4b148c7cbd0e029ba76))
* **mac:** playlists get a header like albums ([#189](https://github.com/dmnktoe/yl33ly-music-player/issues/189)) ([7f3f250](https://github.com/dmnktoe/yl33ly-music-player/commit/7f3f2502355222745bcf8fc804772f8aeb6b054e))
* **mac:** show the app name in the window toolbar ([#188](https://github.com/dmnktoe/yl33ly-music-player/issues/188)) ([eb4ac33](https://github.com/dmnktoe/yl33ly-music-player/commit/eb4ac33f17f5feb8c8fed9b3ba8e8e4f9ae577d2))
* widget deep links, Continue Listening and a way to clear Recently Played ([#190](https://github.com/dmnktoe/yl33ly-music-player/issues/190)) ([7e03152](https://github.com/dmnktoe/yl33ly-music-player/commit/7e03152e30d9f68d8f6bc162cb7b825e2444a349))


### Fixes

* main builds again and the idle widget gets a calmer pink ([#192](https://github.com/dmnktoe/yl33ly-music-player/issues/192)) ([7518bee](https://github.com/dmnktoe/yl33ly-music-player/commit/7518bee2df3ae603ee7c368f3b45a157fff37d7c))

## [1.5.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.4.0...v1.5.0) (2026-12-18)


### What’s New

* **ios:** a more polished radio player ([#184](https://github.com/dmnktoe/yl33ly-music-player/issues/184)) ([9763725](https://github.com/dmnktoe/yl33ly-music-player/commit/976372558cfb4a84210bc82ec92c814e7d1e1f06))
* **mac:** a calmer player bar that also shows the radio ([#185](https://github.com/dmnktoe/yl33ly-music-player/issues/185)) ([06dd264](https://github.com/dmnktoe/yl33ly-music-player/commit/06dd2643960355f46531419b944d4843b93976da))


### Fixes

* **mac:** Check for Updates is back in the app menu ([#183](https://github.com/dmnktoe/yl33ly-music-player/issues/183)) ([cee63cb](https://github.com/dmnktoe/yl33ly-music-player/commit/cee63cbdef85d966f8f360e7ef9acbf5084b35c3))

## [1.4.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.3.0...v1.4.0) (2026-12-18)


### What’s New

* a home for compilations on the Mac and iOS ([#177](https://github.com/dmnktoe/yl33ly-music-player/issues/177)) ([91b56cb](https://github.com/dmnktoe/yl33ly-music-player/commit/91b56cbdd4daf866a86b9be8b307e3cc0703b31d))
* **ios:** a favorites spotlight on the library home ([#178](https://github.com/dmnktoe/yl33ly-music-player/issues/178)) ([8f63e5a](https://github.com/dmnktoe/yl33ly-music-player/commit/8f63e5a8a70b62d27216e40e8c6f757c66408d73))
* **ios:** albums switch between grid and list ([#169](https://github.com/dmnktoe/yl33ly-music-player/issues/169)) ([029cd91](https://github.com/dmnktoe/yl33ly-music-player/commit/029cd91da3ab8f019e5de5e94109fedce326cc5b))
* **ios:** Artist Spotlight gets a bold title and an arrow to all artists ([#180](https://github.com/dmnktoe/yl33ly-music-player/issues/180)) ([2e362ca](https://github.com/dmnktoe/yl33ly-music-player/commit/2e362cab60c8326e23ed5a46d57b1bb57fb57534))
* **mac:** a column browser toggle and a slimmer artwork slider in the status bar ([#170](https://github.com/dmnktoe/yl33ly-music-player/issues/170)) ([ac3ea2e](https://github.com/dmnktoe/yl33ly-music-player/commit/ac3ea2e35d591dfd15c79c7e39f521df61aa1456))
* **mac:** a fuller artist hero with compact buttons ([#163](https://github.com/dmnktoe/yl33ly-music-player/issues/163)) ([75131f6](https://github.com/dmnktoe/yl33ly-music-player/commit/75131f63439f73da86b42123079549d318ded3bc))
* **mac:** album details under the cover in the album list, smoother resizing ([#164](https://github.com/dmnktoe/yl33ly-music-player/issues/164)) ([9f52e9d](https://github.com/dmnktoe/yl33ly-music-player/commit/9f52e9dce7486c581b849c0bc01e3c057a55f8e1))
* **mac:** album tiles, top songs and Continue Listening link their names ([#167](https://github.com/dmnktoe/yl33ly-music-player/issues/167)) ([59cad72](https://github.com/dmnktoe/yl33ly-music-player/commit/59cad72138050dc703fb2fd907c46997395b14c8))
* **mac:** back/forward in the toolbar and a floating now-playing bar ([#166](https://github.com/dmnktoe/yl33ly-music-player/issues/166)) ([7d05e7a](https://github.com/dmnktoe/yl33ly-music-player/commit/7d05e7a1227bca79cc48c96ade7c11d51b711b75))
* **mac:** card views for artists and genres, a list view for albums ([#171](https://github.com/dmnktoe/yl33ly-music-player/issues/171)) ([bbf784c](https://github.com/dmnktoe/yl33ly-music-player/commit/bbf784cbd99617dd2f9c36b38d22b7822d1e3668))
* **mac:** the album column links to its album ([#162](https://github.com/dmnktoe/yl33ly-music-player/issues/162)) ([058d2ef](https://github.com/dmnktoe/yl33ly-music-player/commit/058d2efbdf36cce3c5faa77ed4ff7e6c112e0348))
* **mac:** the album page takes its colors from the cover, like on iOS ([#165](https://github.com/dmnktoe/yl33ly-music-player/issues/165)) ([cb1d6f4](https://github.com/dmnktoe/yl33ly-music-player/commit/cb1d6f430004251e081db5e17273efbe225797dc))
* **mac:** the column browser slides open and closed ([#172](https://github.com/dmnktoe/yl33ly-music-player/issues/172)) ([a1088c1](https://github.com/dmnktoe/yl33ly-music-player/commit/a1088c105c76dfdf258df2ad68f7348f02522dc3))
* **mac:** the Continue Listening card looks like the iOS one ([#168](https://github.com/dmnktoe/yl33ly-music-player/issues/168)) ([13c676c](https://github.com/dmnktoe/yl33ly-music-player/commit/13c676c04146ed383884bd815ee1681f32028e64))
* Mix of the Day, Decades and one home for Mac and iOS ([#182](https://github.com/dmnktoe/yl33ly-music-player/issues/182)) ([47be3cc](https://github.com/dmnktoe/yl33ly-music-player/commit/47be3ccea8876be037e06e767b44cd034b572ab6))


### Fixes

* cover colours stay readable on dark and light backgrounds ([#173](https://github.com/dmnktoe/yl33ly-music-player/issues/173)) ([7426fd5](https://github.com/dmnktoe/yl33ly-music-player/commit/7426fd5fb3b867a9dc3a7300da15e01c0194b9ca))
* genre tiles show a different cover each and let the colour lead ([#179](https://github.com/dmnktoe/yl33ly-music-player/issues/179)) ([d00621e](https://github.com/dmnktoe/yl33ly-music-player/commit/d00621e948036318309147019335e989e80e31e8))
* **mac:** a playlist top hit in search shows its four-cover mosaic ([#159](https://github.com/dmnktoe/yl33ly-music-player/issues/159)) ([14f52ea](https://github.com/dmnktoe/yl33ly-music-player/commit/14f52ead644b89e4f549331f5463fa94170dfaae))
* **mac:** a steady loading state for the artist page ([#174](https://github.com/dmnktoe/yl33ly-music-player/issues/174)) ([ae79e5e](https://github.com/dmnktoe/yl33ly-music-player/commit/ae79e5ec3178d0fdcf1a91ee7672c812397d2a02))
* **mac:** going back restores the scroll position ([#175](https://github.com/dmnktoe/yl33ly-music-player/issues/175)) ([2c50ac7](https://github.com/dmnktoe/yl33ly-music-player/commit/2c50ac7bdd8f07d5ff3a13100acdeb6f2ec0e224))

## [1.3.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.2.0...v1.3.0) (2026-12-17)


### What’s New

* a new glass play icon, pink on iPhone and white on the Mac ([#110](https://github.com/dmnktoe/yl33ly-music-player/issues/110)) ([0d372a2](https://github.com/dmnktoe/yl33ly-music-player/commit/0d372a2c7083179c092991b7de3682eed28ff9c9))
* **ios:** a lighter library home, a Browse heading and a steadier pull to refresh ([#147](https://github.com/dmnktoe/yl33ly-music-player/issues/147)) ([6d9a1ce](https://github.com/dmnktoe/yl33ly-music-player/commit/6d9a1cebeb7eeb9c929d1b16c54f590c120c5512))
* **ios:** an Apple Music-style popup player with LNPopupUI ([#129](https://github.com/dmnktoe/yl33ly-music-player/issues/129)) ([01719f0](https://github.com/dmnktoe/yl33ly-music-player/commit/01719f01d668e6b8fa0dde6a39d2156ece4180d6))
* **ios:** calmer chrome for Up Next ([#113](https://github.com/dmnktoe/yl33ly-music-player/issues/113)) ([f1fff27](https://github.com/dmnktoe/yl33ly-music-player/commit/f1fff27322b51ce0957acc6d33afe5840d8b1dc8))
* **ios:** cover colours for every album, black and white for grey covers ([#136](https://github.com/dmnktoe/yl33ly-music-player/issues/136)) ([95cca3e](https://github.com/dmnktoe/yl33ly-music-player/commit/95cca3ecdcc0bb97813117797df63852b9044c61))
* **ios:** refresh the library without blocking and show sync progress inline ([#101](https://github.com/dmnktoe/yl33ly-music-player/issues/101)) ([c6a1e21](https://github.com/dmnktoe/yl33ly-music-player/commit/c6a1e2135aaf8e1109e069c3fdaa364a070ce4cc))
* **ios:** storage page and monochrome More icons ([#115](https://github.com/dmnktoe/yl33ly-music-player/issues/115)) ([235aa48](https://github.com/dmnktoe/yl33ly-music-player/commit/235aa484c0cceb4649494d7fe99cac944f5e2b45))
* **ios:** the new logo and a calmer Most Played lock screen widget ([#114](https://github.com/dmnktoe/yl33ly-music-player/issues/114)) ([39e0a6c](https://github.com/dmnktoe/yl33ly-music-player/commit/39e0a6cecdd76846347f1532b9998aa04e2dc9cd))
* **ios:** tint the album page from its cover ([#127](https://github.com/dmnktoe/yl33ly-music-player/issues/127)) ([a3ca163](https://github.com/dmnktoe/yl33ly-music-player/commit/a3ca1631015af869627bfaf4e8e72af716631d23))
* link each artist of a duo's album on its own ([#140](https://github.com/dmnktoe/yl33ly-music-player/issues/140)) ([397ec26](https://github.com/dmnktoe/yl33ly-music-player/commit/397ec262317b4e07900a9931c0bc9df303cf6c66))
* link every credited artist on a song, Spotify style ([#117](https://github.com/dmnktoe/yl33ly-music-player/issues/117)) ([c448ec1](https://github.com/dmnktoe/yl33ly-music-player/commit/c448ec1fb27f80f83309ad2d361b7eda4bf654c9))
* Mac radio tiles, a shared play button and a pink accent ([#105](https://github.com/dmnktoe/yl33ly-music-player/issues/105)) ([78c58f1](https://github.com/dmnktoe/yl33ly-music-player/commit/78c58f1a113c895cbeaca7ac949abb8926e90dc0))
* **mac:** a custom About window ([#132](https://github.com/dmnktoe/yl33ly-music-player/issues/132)) ([8554b09](https://github.com/dmnktoe/yl33ly-music-player/commit/8554b095a203ad257777fc0d08e43c4caee8b336))
* **mac:** a global library search with rich results ([#116](https://github.com/dmnktoe/yl33ly-music-player/issues/116)) ([c3355d9](https://github.com/dmnktoe/yl33ly-music-player/commit/c3355d995e6f27f1090959fea93ac78dac13130d))
* **mac:** a notification when the song changes in the background ([#134](https://github.com/dmnktoe/yl33ly-music-player/issues/134)) ([00a0e10](https://github.com/dmnktoe/yl33ly-music-player/commit/00a0e10a9590ef55a7d84a764d78b16f2c153ebc))
* **mac:** add a Home page ([#112](https://github.com/dmnktoe/yl33ly-music-player/issues/112)) ([45fba62](https://github.com/dmnktoe/yl33ly-music-player/commit/45fba627d15eeaf1fd8d4a0514aadbe079801581))
* **mac:** add a Playlists overview with collage covers and smart playlist cards ([#104](https://github.com/dmnktoe/yl33ly-music-player/issues/104)) ([1c6da39](https://github.com/dmnktoe/yl33ly-music-player/commit/1c6da399d24996dedb0cdb6b76855210d589f47c))
* **mac:** give Favorites and Most Played their own pages ([#109](https://github.com/dmnktoe/yl33ly-music-player/issues/109)) ([69bc21c](https://github.com/dmnktoe/yl33ly-music-player/commit/69bc21c875a15407c18b05bf48105e5b9a6c8828))
* **mac:** hover play on album tiles on Home, search and artist pages ([#130](https://github.com/dmnktoe/yl33ly-music-player/issues/130)) ([7b24add](https://github.com/dmnktoe/yl33ly-music-player/commit/7b24add94d75a37ba0df0f03754bb8b9e1d2fbb6))
* **mac:** show skeletons while albums and album pages load ([#108](https://github.com/dmnktoe/yl33ly-music-player/issues/108)) ([a546326](https://github.com/dmnktoe/yl33ly-music-player/commit/a546326e0748702ed5e0dd3a85d7cafb407cde9a))
* typed notices with an island toast on iPhone and a glass banner on the Mac ([#131](https://github.com/dmnktoe/yl33ly-music-player/issues/131)) ([85ca98d](https://github.com/dmnktoe/yl33ly-music-player/commit/85ca98dfe11b35c542278838b200fc050c1f6e4e))


### Fixes

* fade covers in, drop the loading note and tune the iOS player controls ([#99](https://github.com/dmnktoe/yl33ly-music-player/issues/99)) ([9e31675](https://github.com/dmnktoe/yl33ly-music-player/commit/9e31675336a906ea4b3055a28722d621657e71a7))
* **ios:** align the library home and Playlists to the title and calm the home spacing ([#103](https://github.com/dmnktoe/yl33ly-music-player/issues/103)) ([6682561](https://github.com/dmnktoe/yl33ly-music-player/commit/6682561836265b46109b5ceb13bd0d308ec7ee6b))
* **mac:** an opaque placeholder for the sidebar artwork ([#133](https://github.com/dmnktoe/yl33ly-music-player/issues/133)) ([221b923](https://github.com/dmnktoe/yl33ly-music-player/commit/221b923b6716c6eb52f0ef1cf9fecd5a83c17bb6))
* **mac:** stop the album page from sliding its songs in ([#111](https://github.com/dmnktoe/yl33ly-music-player/issues/111)) ([c844b63](https://github.com/dmnktoe/yl33ly-music-player/commit/c844b6377cfcb498c136103540371517c01b4105))
* **mac:** use the shared glass play button on playlist cards ([#107](https://github.com/dmnktoe/yl33ly-music-player/issues/107)) ([51b91c0](https://github.com/dmnktoe/yl33ly-music-player/commit/51b91c032cc0ef4b4e5b600abbfcb3f5bc2a3521))
* the pink accent everywhere, through one palette token ([#120](https://github.com/dmnktoe/yl33ly-music-player/issues/120)) ([5e3ea30](https://github.com/dmnktoe/yl33ly-music-player/commit/5e3ea30795aa532b1ef93ae9773804870ce3ffc9))

## [1.2.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.1.0...v1.2.0) (2026-12-17)


### What’s New

* **ios:** add a Favorites tab and move Radio into the library ([#84](https://github.com/dmnktoe/yl33ly-music-player/issues/84)) ([41a160b](https://github.com/dmnktoe/yl33ly-music-player/commit/41a160b70700af1d465336543e988dd552bbeaa4))
* **ios:** add a Top Songs screen for Most Played ([#92](https://github.com/dmnktoe/yl33ly-music-player/issues/92)) ([9cc3b60](https://github.com/dmnktoe/yl33ly-music-player/commit/9cc3b602be6bb0d8f51115ad4553533436116d8c))
* **ios:** give Favorites a full-bleed marquee header ([#91](https://github.com/dmnktoe/yl33ly-music-player/issues/91)) ([c5b2297](https://github.com/dmnktoe/yl33ly-music-player/commit/c5b2297a258d3cdedf8bd32469cdc6707507849e))
* **ios:** lead the library home with a Continue Listening hero ([#90](https://github.com/dmnktoe/yl33ly-music-player/issues/90)) ([e14951c](https://github.com/dmnktoe/yl33ly-music-player/commit/e14951cfef5aea86e61ab99cb7fd274413e8de0f))
* **ios:** open the library home with an artist spotlight carousel ([#89](https://github.com/dmnktoe/yl33ly-music-player/issues/89)) ([8c182c7](https://github.com/dmnktoe/yl33ly-music-player/commit/8c182c7691bb866ec00f4a04f8cebeae24607358))
* **ios:** show fading skeleton rows in the empty Most Played widget ([#87](https://github.com/dmnktoe/yl33ly-music-player/issues/87)) ([908cb83](https://github.com/dmnktoe/yl33ly-music-player/commit/908cb838e10eeed6bf089a495bd0edf22e5a5304))
* **ios:** show playlists as artwork cards with smart playlists below ([#83](https://github.com/dmnktoe/yl33ly-music-player/issues/83)) ([93f9d30](https://github.com/dmnktoe/yl33ly-music-player/commit/93f9d30ee62173d55203f2a04465414e34a5b34e))
* **ios:** show smart playlists as monochrome cards and load playlist covers right away ([#93](https://github.com/dmnktoe/yl33ly-music-player/issues/93)) ([4edb19d](https://github.com/dmnktoe/yl33ly-music-player/commit/4edb19d7290a8c1cd2a8d8ea3204d7b108037672))


### Fixes

* **ios:** remove CarPlay ([#86](https://github.com/dmnktoe/yl33ly-music-player/issues/86)) ([ff44d13](https://github.com/dmnktoe/yl33ly-music-player/commit/ff44d13a913e8822cdc6d2db6cad6685051a027a))
* **ios:** sign the app and its widgets with the shared app group ([#85](https://github.com/dmnktoe/yl33ly-music-player/issues/85)) ([f6de9e1](https://github.com/dmnktoe/yl33ly-music-player/commit/f6de9e104460971c5fc8951748a5215dae3dc80b))

## [1.1.0](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.0.2...v1.1.0) (2026-12-17)

A redesigned server page on the Mac, a name for every server right at sign-in, and a calmer sidebar.

### What’s New

* **Mac:** the server page opens with a header over the covers of your newest albums, the library counts in cards, and sync in one place
* Signing in asks for an optional name for the server, on the Mac, iPhone and iPad

### Fixes

* **Mac:** the Now Playing label moves with its bar when you open the artwork with the mouse
* **Mac:** the sidebar scrollbar stays slim, also while Songs is scrolled out of view
* **Mac:** the section arrows in the sidebar are always visible, and the add buttons line up with the counts

## [1.0.2](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.0.1...v1.0.2) (2026-12-17)

A small update, and the first one to arrive through **Check for Updates…** under the new name.

### Fixes

* **Mac:** the Now Playing label stays on its bar while the artwork in the sidebar folds in and out

## [1.0.1](https://github.com/dmnktoe/yl33ly-music-player/compare/v1.0.0...v1.0.1) (2026-12-17)

NaviTunes is now yl33ly Music: a new name and icon, a steadier Mac window, and a reworked iPhone app.

### What’s New

* **Mac:** artist pages open with a photo and biography, and each server can have a display name
* **iPhone and iPad:** a library home in the style of Music with a summary of the library under the title, genres to browse in Search, and a More tab with the settings and the equalizer
* **iPhone and iPad:** a full-screen player that blends into its artwork, with a volume slider, scrolling titles, a link to the artist, a progress bar without a knob, and the system's zoom gesture to drag it back down
* The welcome screen shows the app icon and sets the app name on its own line

### Fixes

* **Mac:** the toolbar, the sidebar and the Now Playing artwork stay put while the sidebar opens and closes, and the artwork fits a narrow sidebar
* **Mac:** the sidebar uses the system selection, and its add buttons stay visible and clear of the scroller
* **Mac:** the view switcher stays in the toolbar outside the song list and no longer redraws the whole window
* **iPhone and iPad:** radio starts without stalling the interface, the radio list no longer shows a now-playing banner, and an artist without a biography leaves no gap under the name

## 1.0.0 (2026-12-17)

The first release of yl33ly Music (then still called NaviTunes), a native Navidrome client for the Mac.

### Features

* **Library:** a local mirror of the server with background sync, search that ignores case and accents, ratings, favourites, playlists, smart playlists with rules, several servers, offline downloads and undo
* **Playback:** gapless playback, crossfade, ReplayGain, a ten-band equalizer, a queue shared with the server, lyrics, internet radio, similar-song mixes and scrobbling to Navidrome
* **Mac:** track table, column browser, album grid, Cover Flow, mini player, menu bar player, Get Info, duplicate and gap checks, a keyboard shortcut for everything, and updates through Sparkle
* English, with a German translation
