import SwiftUI

private struct Stroke {
    var points: [CGPoint]
    var color: Color
    var width: CGFloat
}

/// Puan ya da süre baskısı olmayan serbest çizim alanı.
struct DrawingGame: View {
    @State private var strokes: [Stroke] = []
    @State private var current: Stroke?
    @State private var color = Color(hex: 0xF2453D)
    @State private var width: CGFloat = 12

    private let colors: [Color] = [
        Color(hex: 0xF2453D), Color(hex: 0xFF8A1F), Color(hex: 0xFFD23F), Color(hex: 0x34C759),
        Color(hex: 0x2EC4B6), Color(hex: 0x3B82F6), Color(hex: 0x9B5DE5), Color(hex: 0xFF70A6),
        Color(hex: 0xA0673A), Theme.ink,
    ]
    private let widths: [CGFloat] = [6, 12, 24]

    var body: some View {
        VStack(spacing: 16) {
            canvas
            tools
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var canvas: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return Canvas { context, _ in
            for stroke in strokes + (current.map { [$0] } ?? []) {
                if stroke.points.count == 1, let p = stroke.points.first {
                    let r = stroke.width / 2
                    context.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: stroke.width, height: stroke.width)),
                                 with: .color(stroke.color))
                } else {
                    var path = Path()
                    path.addLines(stroke.points)
                    context.stroke(path, with: .color(stroke.color),
                                   style: StrokeStyle(lineWidth: stroke.width, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .background(shape.fill(.white))
        .clipShape(shape)
        .background(shape.fill(Theme.cardShade).offset(y: 5))
        .overlay {
            if strokes.isEmpty && current == nil {
                VStack(spacing: 8) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 40))
                    Text("Parmağınla çiz!")
                        .font(.kid(18, .bold))
                }
                .foregroundStyle(Theme.cardShade)
                .allowsHitTesting(false)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if current == nil { current = Stroke(points: [], color: color, width: width) }
                    current?.points.append(value.location)
                }
                .onEnded { _ in
                    if let current { strokes.append(current) }
                    current = nil
                }
        )
    }

    private var tools: some View {
        VStack(spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(colors, id: \.self) { c in
                        Button { color = c } label: {
                            Circle()
                                .fill(c)
                                .frame(width: 38, height: 38)
                                .padding(4)
                                .overlay(Circle().strokeBorder(color == c ? Theme.ink : .clear, lineWidth: 3))
                        }
                        .buttonStyle(.plain)
                    }
                    Button { color = .white } label: {
                        Image(systemName: "eraser.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.inkSoft)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Theme.track))
                            .padding(4)
                            .overlay(Circle().strokeBorder(color == .white ? Theme.ink : .clear, lineWidth: 3))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Silgi")
                }
                .padding(.horizontal, 4)
            }

            HStack(spacing: 10) {
                ForEach(widths, id: \.self) { w in
                    Button { width = w } label: {
                        Circle()
                            .fill(color == .white ? Theme.inkSoft : color)
                            .frame(width: w + 4, height: w + 4)
                            .frame(width: 46, height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(width == w ? Theme.track : .clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button {
                    if !strokes.isEmpty { strokes.removeLast() }
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 18, weight: .heavy))
                        .frame(width: 48, height: 46)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 16, depth: 4))
                .accessibilityLabel("Geri al")

                Button {
                    withAnimation { strokes.removeAll() }
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 18, weight: .heavy))
                        .frame(width: 48, height: 46)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .coral, cornerRadius: 16, depth: 4))
                .accessibilityLabel("Temizle")
            }
        }
        .kidCard(padding: 14, radius: 24)
    }
}
