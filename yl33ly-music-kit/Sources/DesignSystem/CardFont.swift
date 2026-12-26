import SwiftUI

public enum CardFont {
    #if os(macOS)
    public static let heading = Font.title2.weight(.semibold)
    public static let title = Font.body.weight(.semibold)
    public static let detail = Font.callout
    #else
    public static let heading = Font.title3.weight(.semibold)
    public static let title = Font.subheadline.weight(.semibold)
    public static let detail = Font.footnote
    #endif
}
