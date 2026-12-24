#if os(iOS)
import LNPopupUI
import UIKit

final class PopupBarLink {
    weak var bar: LNPopupBar?

    func fadeCover() {
        let fade = CATransition()
        fade.type = .fade
        fade.duration = Self.fadeDuration
        fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        bar?.imageView.layer.add(fade, forKey: Self.fadeKey)
    }

    func describe(_ label: String) {
        bar?.popupItem?.accessibilityImageLabel = label
        bar?.imageView.accessibilityTraits = .button
    }

    private static let fadeDuration: CFTimeInterval = 0.35
    private static let fadeKey = "coverFade"
}
#endif
