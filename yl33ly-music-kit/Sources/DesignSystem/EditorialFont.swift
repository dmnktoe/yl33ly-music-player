import CoreText
import SwiftUI

enum EditorialFont {
    static func italic(size: CGFloat) -> Font {
        isRegistered
            ? .custom(name, fixedSize: size * scale)
            : .system(size: size, weight: .regular, design: .serif).italic()
    }

    static let isRegistered: Bool = {
        guard let url = Bundle.module.url(forResource: name, withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    private static let name = "InstrumentSerif-Italic"
    private static let scale: CGFloat = 1.1
}
