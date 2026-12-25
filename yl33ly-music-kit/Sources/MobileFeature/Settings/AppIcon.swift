#if os(iOS)
import UIKit

enum AppIcon: String, CaseIterable, Identifiable {
    case threes = "cd"
    case glassDisc = "GlassDisc"
    case drive = "Drive"
    case pinkPlay = "PinkPlay"

    static let standard = AppIcon.threes

    static var current: AppIcon { AppIcon(alternateName: UIApplication.shared.alternateIconName) }

    var id: Self { self }

    var alternateName: String? { self == .standard ? nil : rawValue }

    init(alternateName: String?) {
        self = alternateName.flatMap(AppIcon.init(rawValue:)) ?? .standard
    }

    var title: String {
        switch self {
        case .threes: "33"
        case .glassDisc: String(localized: "Glass Disc")
        case .drive: String(localized: "Record Drive")
        case .pinkPlay: String(localized: "Pink Play")
        }
    }
}
#endif
