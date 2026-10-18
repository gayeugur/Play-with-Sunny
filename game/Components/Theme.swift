import SwiftUI

extension Color {
    nonisolated init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

/// Uygulamanın ortak renkleri.
nonisolated enum Theme {
    static let ink = Color(hex: 0x23304A)
    static let inkSoft = Color(hex: 0x6B7690)
    static let background = Color(hex: 0xFFF8EE)
    static let cardShade = Color(hex: 0xEDE3D3)
    static let track = Color(hex: 0xF3EBDD)
}

/// Bir renk ve "tıknaz" butonların alt kenarı için koyu tonu.
nonisolated struct Tint: Equatable {
    let color: Color
    let shade: Color

    static let coral = Tint(color: Color(hex: 0xFF6B5B), shade: Color(hex: 0xD94A3B))
    static let orange = Tint(color: Color(hex: 0xFF9F1C), shade: Color(hex: 0xD98000))
    static let sun = Tint(color: Color(hex: 0xFFC93C), shade: Color(hex: 0xE0A400))
    static let mint = Tint(color: Color(hex: 0x2EC4B6), shade: Color(hex: 0x1E9A8E))
    static let grass = Tint(color: Color(hex: 0x5CC46B), shade: Color(hex: 0x3FA151))
    static let sky = Tint(color: Color(hex: 0x4D96FF), shade: Color(hex: 0x2F72D6))
    static let grape = Tint(color: Color(hex: 0x9B5DE5), shade: Color(hex: 0x7641BE))
    static let pink = Tint(color: Color(hex: 0xFF70A6), shade: Color(hex: 0xD94E84))
    static let white = Tint(color: .white, shade: Theme.cardShade)

    static let all: [Tint] = [.coral, .orange, .sun, .mint, .grass, .sky, .grape, .pink]
}

extension Font {
    static func kid(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}
