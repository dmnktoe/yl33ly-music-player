import SwiftUI

public struct Elevation: Sendable {
    public var color: Color
    public var radius: CGFloat
    public var y: CGFloat
}

public enum BrandMark {
    public static let layers: [(scale: CGFloat, opacity: Double)] = [(1, 0.35), (0.69, 0.6), (0.39, 1)]
}

public enum Motion {
    public static let quick: Animation = .snappy(duration: MotionDuration.quick)
    public static let standard: Animation = .smooth(duration: MotionDuration.standard)
    public static let notice: Animation = .spring(response: 0.48, dampingFraction: 0.78)
}

extension View {
    public func elevation(_ elevation: Elevation) -> some View {
        shadow(color: elevation.color, radius: elevation.radius, y: elevation.y)
    }
}
