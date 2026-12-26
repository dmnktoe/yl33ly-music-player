// swift-tools-version: 6.2
import PackageDescription

let appLayer: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "yl33ly-music-kit",
    defaultLocalization: "en",
    platforms: [.macOS("27.0"), .iOS("27.0"), .watchOS("27.0")],
    products: [
        .library(name: "Tokens", targets: ["Tokens"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "NavidromeKit", targets: ["NavidromeKit"]),
        .library(name: "LibraryStore", targets: ["LibraryStore"]),
        .library(name: "AudioEngine", targets: ["AudioEngine"]),
        .library(name: "yl33lyMusicCore", targets: ["yl33lyMusicCore"]),
        .library(name: "MacFeature", targets: ["MacFeature"]),
        .library(name: "MobileFeature", targets: ["MobileFeature"]),
        .library(name: "WidgetFeature", targets: ["WidgetFeature"]),
        .library(name: "WatchFeature", targets: ["WatchFeature"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0"),
        .package(url: "https://github.com/cbpowell/MarqueeLabel", from: "4.5.3"),
        .package(url: "https://github.com/LeoNatan/LNPopupUI", from: "4.0.6"),
    ],
    targets: [
        // MARK: - Foundation

        .target(name: "Tokens"),

        .target(name: "NavidromeKit", resources: [.process("Resources")]),

        .target(name: "LibraryStore", dependencies: ["NavidromeKit"]),

        .target(name: "AudioEngine", resources: [.process("Resources")]),

        .target(
            name: "DesignSystem",
            dependencies: ["Tokens", "LibraryStore"],
            resources: [.process("Resources")]
        ),

        .target(name: "NowPlayingShare"),

        .target(name: "WatchLink", dependencies: ["NowPlayingShare"]),

        .target(name: "RemoteLink"),

        // MARK: - App layers

        .target(
            name: "yl33lyMusicCore",
            dependencies: ["Tokens", "NavidromeKit", "LibraryStore", "AudioEngine", "NowPlayingShare"],
            swiftSettings: appLayer
        ),

        .target(
            name: "MacFeature",
            dependencies: [
                "yl33lyMusicCore", "DesignSystem", "Tokens", "LibraryStore", "NavidromeKit", "AudioEngine", "RemoteLink",
                .product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS])),
            ],
            swiftSettings: appLayer
        ),

        .target(
            name: "MobileFeature",
            dependencies: [
                "yl33lyMusicCore", "DesignSystem", "Tokens", "LibraryStore", "NavidromeKit", "AudioEngine", "NowPlayingShare",
                "WatchLink", "RemoteLink",
                .product(name: "MarqueeLabel", package: "MarqueeLabel", condition: .when(platforms: [.iOS])),
                .product(name: "LNPopupUI-Static", package: "LNPopupUI", condition: .when(platforms: [.iOS])),
            ],
            swiftSettings: appLayer
        ),

        .target(
            name: "WidgetFeature",
            dependencies: ["Tokens", "NowPlayingShare"],
            resources: [.process("Resources")]
        ),

        .target(
            name: "WatchFeature",
            dependencies: ["Tokens", "NowPlayingShare", "WatchLink"],
            resources: [.process("Resources")],
            swiftSettings: appLayer
        ),

        // MARK: - Tests

        .testTarget(
            name: "NavidromeKitTests",
            dependencies: ["NavidromeKit"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(name: "LibraryStoreTests", dependencies: ["LibraryStore", "NavidromeKit"]),
        .testTarget(
            name: "AudioEngineTests",
            dependencies: ["AudioEngine"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(name: "DesignSystemTests", dependencies: ["DesignSystem", "LibraryStore"]),
        .testTarget(name: "MacFeatureTests", dependencies: ["MacFeature", "RemoteLink"]),
        .testTarget(name: "yl33lyMusicCoreTests", dependencies: ["yl33lyMusicCore"]),
        .testTarget(name: "NowPlayingShareTests", dependencies: ["NowPlayingShare"]),
        .testTarget(name: "WatchLinkTests", dependencies: ["WatchLink", "NowPlayingShare"]),
        .testTarget(name: "RemoteLinkTests", dependencies: ["RemoteLink"]),
    ],
    swiftLanguageModes: [.v6]
)

