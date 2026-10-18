import SwiftUI

// MARK: - Butonlar ve kartlar

/// Basınca aşağı inen, alt kenarı koyu "tıknaz" buton.
struct ChunkyButtonStyle: ButtonStyle {
    var tint: Tint = .sky
    var foreground: Color = .white
    var cornerRadius: CGFloat = 22
    var depth: CGFloat = 6

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        configuration.label
            .foregroundStyle(foreground)
            .background(shape.fill(tint.color))
            .overlay {
                if tint == .white { shape.strokeBorder(Theme.cardShade, lineWidth: 2) }
            }
            .offset(y: pressed ? depth - 1 : 0)
            .background(shape.fill(tint.shade).offset(y: depth))
            .padding(.bottom, depth)
            .contentShape(Rectangle())
            .animation(.spring(response: 0.18, dampingFraction: 0.7), value: pressed)
    }
}

struct KidCard: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity)
            .background(shape.fill(.white))
            .background(shape.fill(Theme.cardShade).offset(y: 5))
            .padding(.bottom, 5)
    }
}

extension View {
    func kidCard(padding: CGFloat = 20, radius: CGFloat = 28) -> some View {
        modifier(KidCard(padding: padding, radius: radius))
    }

    /// Küçük beyaz bilgi kapsülü.
    /// Kayan içeriğin durum çubuğunun altında görünmemesi için üstte zemin rengi.
    func statusBarBackdrop() -> some View {
        overlay(alignment: .top) {
            Theme.background
                .frame(height: 0)
                .background(Theme.background.ignoresSafeArea(edges: .top))
        }
    }

    func kidPill() -> some View {
        self
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Capsule().fill(.white))
            .background(Capsule().fill(Theme.cardShade).offset(y: 4))
            .padding(.bottom, 4)
    }
}

// MARK: - Küçük parçalar

struct StarPill: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill")
                .foregroundStyle(Tint.sun.color)
            Text("\(stars)")
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
        }
        .font(.kid(20, .heavy))
        .kidPill()
        .animation(.spring, value: stars)
        .accessibilityLabel("\(stars) yıldız")
    }
}

struct InfoPill: View {
    let symbol: String
    let text: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.kid(17, .heavy))
            .foregroundStyle(Theme.ink)
            .contentTransition(.numericText())
            .kidPill()
    }
}

struct SpeakButton: View {
    let text: String

    var body: some View {
        Button {
            Speaker.shared.say(text)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 19, weight: .bold))
                .frame(width: 48, height: 48)
        }
        .buttonStyle(ChunkyButtonStyle(tint: .sky, cornerRadius: 24, depth: 4))
        .accessibilityLabel("Tekrar dinle")
    }
}

/// Oyunun yönergesini gösteren beyaz kart.
struct PromptCard<Accessory: View>: View {
    let text: String
    var speech: String?
    @ViewBuilder var accessory: Accessory

    var body: some View {
        HStack(spacing: 14) {
            accessory
            Text(text)
                .font(.kid(24, .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let speech { SpeakButton(text: speech) }
        }
        .kidCard(padding: 16, radius: 26)
    }
}

extension PromptCard where Accessory == EmptyView {
    init(text: String, speech: String? = nil) {
        self.init(text: text, speech: speech) { EmptyView() }
    }
}

struct GameIcon: View {
    let game: GameKind
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: game.symbol)
            .font(.system(size: size * 0.46, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).fill(game.tint.color))
    }
}

struct ChunkyProgress: View {
    let value: Double
    var tint: Tint = .grass

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                Capsule()
                    .fill(tint.color)
                    .frame(width: max(14, geo.size.width * min(max(value, 0), 1)))
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.35)).frame(height: 4).padding(.horizontal, 6).padding(.top, 3)
                    }
            }
        }
        .frame(height: 14)
        .animation(.easeInOut, value: value)
    }
}

/// Öğeleri satırlara sığdırıp her satırı ortalayan düzen.
nonisolated struct CenteredFlowLayout: Layout {
    var spacing: CGFloat = 12
    var lineSpacing: CGFloat = 12

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(for: subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + CGFloat(max(rows.count - 1, 0)) * lineSpacing
        return CGSize(width: proposal.width ?? (rows.map(\.width).max() ?? 0), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var x = bounds.minX + (bounds.width - row.width) / 2
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if !current.indices.isEmpty, current.width + spacing + size.width > width {
                rows.append(current)
                current = Row()
            }
            current.width += (current.indices.isEmpty ? 0 : spacing) + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

/// Yanlış cevapta nazikçe sallanma efekti.
nonisolated struct Shake: GeometryEffect {
    var amount: CGFloat = 10
    var shakes: CGFloat

    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(shakes * .pi * 4), y: 0))
    }
}

// MARK: - Kutlama

private struct ConfettiPiece: Identifiable {
    let id = UUID()
    let x = Double.random(in: 0.04...0.96)
    let size = CGFloat.random(in: 8...14)
    let spin = Double.random(in: 180...720)
    let duration = Double.random(in: 1.0...1.6)
    let delay = Double.random(in: 0...0.25)
    let color = (Tint.all.randomElement() ?? .sun).color
}

/// Doğru cevapta konfeti ve tebrik yazısı. `text` nil değilken görünür.
struct CelebrationOverlay: View {
    let text: String?
    @State private var pieces = (0..<36).map { _ in ConfettiPiece() }

    private var show: Bool { text != nil }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces) { piece in
                    let animation: Animation? = show ? .easeIn(duration: piece.duration).delay(piece.delay) : nil
                    RoundedRectangle(cornerRadius: 3)
                        .fill(piece.color)
                        .frame(width: piece.size, height: piece.size * 1.5)
                        .rotationEffect(.degrees(show ? piece.spin : 0))
                        .position(x: piece.x * geo.size.width, y: show ? geo.size.height + 30 : -20)
                        .animation(animation, value: show)
                        .opacity(show ? 1 : 0)
                }

                ZStack {
                    if let text {
                        Text(text)
                            .font(.kid(38, .heavy))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 16)
                            .background(Capsule().fill(.white))
                            .background(Capsule().fill(Theme.cardShade).offset(y: 6))
                            .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.55), value: text)
                .position(x: geo.size.width / 2, y: geo.size.height * 0.4)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Maskot

nonisolated struct SmileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                          control: CGPoint(x: rect.midX, y: rect.maxY * 2))
        return path
    }
}

/// Gülen güneş maskotu.
struct Mascot: View {
    var size: CGFloat = 64
    var accessories: [Accessory] = []

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .fill(Tint.sun.color)
                    .frame(width: size * 0.1, height: size * 0.2)
                    .offset(y: -size * 0.42)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
            Circle()
                .fill(Tint.sun.color)
                .overlay(Circle().strokeBorder(Tint.sun.shade, lineWidth: size * 0.04))
                .frame(width: size * 0.7, height: size * 0.7)
            HStack(spacing: size * 0.16) {
                Circle().fill(Theme.ink).frame(width: size * 0.08)
                Circle().fill(Theme.ink).frame(width: size * 0.08)
            }
            .offset(y: -size * 0.06)
            HStack(spacing: size * 0.3) {
                Circle().fill(Tint.coral.color.opacity(0.45)).frame(width: size * 0.1)
                Circle().fill(Tint.coral.color.opacity(0.45)).frame(width: size * 0.1)
            }
            .offset(y: size * 0.05)
            SmileShape()
                .stroke(Theme.ink, style: StrokeStyle(lineWidth: size * 0.045, lineCap: .round))
                .frame(width: size * 0.2, height: size * 0.07)
                .offset(y: size * 0.09)

            ForEach(accessories) { accessory in
                accessoryView(accessory)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func accessoryView(_ accessory: Accessory) -> some View {
        switch accessory.slot {
        case .head:
            Text(accessory.emoji)
                .font(.system(size: size * 0.4))
                .rotationEffect(.degrees(-10))
                .offset(x: size * 0.04, y: -size * 0.42)
                .zIndex(3)
        case .eyes:
            Text(accessory.emoji)
                .font(.system(size: size * 0.34))
                .offset(y: -size * 0.06)
                .zIndex(1)
        case .side:
            Text(accessory.emoji)
                .font(.system(size: size * 0.22))
                .rotationEffect(.degrees(15))
                .offset(x: size * 0.26, y: -size * 0.2)
                .zIndex(2)
        }
    }
}
