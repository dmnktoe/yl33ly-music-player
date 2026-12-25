import CoreText
import Testing
@testable import DesignSystem

@Suite("Editorial font")
struct EditorialFontTests {
    @Test("The bundled italic registers under the name the headline asks for")
    func registration() {
        #expect(EditorialFont.isRegistered)
        let font = CTFontCreateWithName("InstrumentSerif-Italic" as CFString, 20, nil)
        #expect(CTFontCopyPostScriptName(font) as String == "InstrumentSerif-Italic")
    }
}
