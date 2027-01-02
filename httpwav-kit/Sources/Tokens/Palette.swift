import SwiftUI
#if os(macOS)
import AppKit
#endif

public enum Palette {
    public static let accent = Color("AccentColor")
    public static let favorite = Color("FavoriteColor")
    public static let control = Color("ControlColor")
    public static let sidebar = Color("SidebarColor")
    public static let success = Color.green
    public static let warning = Color.orange
    public static let error = Color.red
    public static let idle = Color.gray
    public static let hoverFill = Color.primary.opacity(FillOpacity.hover)
    public static let selectedFill = Color.primary.opacity(FillOpacity.selected)

    public static let neutralWash = Color.gray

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
