import SwiftUI
#if os(macOS)
import AppKit
#endif

public enum Palette {
    public static let accent = Color("AccentColor")
    public static let favorite = Color("FavoriteColor")
    public static let control = Color("ControlColor")
    public static let success = Color.green
    public static let warning = Color.orange
    public static let error = Color.red
    public static let idle = Color.gray
    public static let hoverFill = Color.primary.opacity(0.08)
    public static let selectedFill = Color.primary.opacity(0.14)

    public static let favoritesNight = Color(red: 0.02, green: 0.05, blue: 0.04)
    public static let favoritesDepth = Color(red: 0.03, green: 0.2, blue: 0.11)
    public static let rankGold = Color(red: 0.95, green: 0.7, blue: 0.16)
    public static let rankSilver = Color(red: 0.6, green: 0.65, blue: 0.73)
    public static let rankBronze = Color(red: 0.78, green: 0.47, blue: 0.27)
    public static let weekdayTints: [Color] = [.orange, .indigo, .teal, .pink, .purple, .blue, .red]

    #if os(macOS)
    public static let accentNSColor = NSColor(named: "AccentColor") ?? .labelColor
    public static let favoriteNSColor = NSColor(favorite)
    public static let onAccent = Color(nsColor: .textBackgroundColor)
    #elseif os(iOS)
    public static let onAccent = Color(uiColor: .systemBackground)
    #elseif os(watchOS)
    public static let onAccent = Color.black
    #endif
}
