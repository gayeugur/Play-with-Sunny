import SwiftUI

private struct NamedColor: Identifiable, Equatable {
    let id: String
    let tint: Tint
}

private let palette: [NamedColor] = [
    .init(id: "Kırmızı", tint: Tint(color: Color(hex: 0xF2453D), shade: Color(hex: 0xC22E27))),
    .init(id: "Mavi", tint: Tint(color: Color(hex: 0x3B82F6), shade: Color(hex: 0x2462C7))),
    .init(id: "Sarı", tint: Tint(color: Color(hex: 0xFFD23F), shade: Color(hex: 0xDDAA00))),
    .init(id: "Yeşil", tint: Tint(color: Color(hex: 0x34C759), shade: Color(hex: 0x229E44))),
    .init(id: "Turuncu", tint: Tint(color: Color(hex: 0xFF8A1F), shade: Color(hex: 0xD86A00))),
    .init(id: "Mor", tint: .grape),
    .init(id: "Pembe", tint: .pink),
    .init(id: "Kahverengi", tint: Tint(color: Color(hex: 0xA0673A), shade: Color(hex: 0x7A4A24))),
]

struct ColorsGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    @State private var options: [NamedColor] = []
    @State private var target: NamedColor?
    @State private var praise: String?
    @State private var isActive = false
    @State private var shakes: [String: CGFloat] = [:]

    private var prompt: String { "\(target?.id ?? "") olanı bul!" }
    private var columnCount: Int { options.count == 4 ? 2 : 3 }

    var body: some View {
        VStack(spacing: 32) {
            PromptCard(text: prompt, speech: prompt) {
                Circle()
                    .fill(target?.tint.color ?? .clear)
                    .frame(width: 36, height: 36)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columnCount), spacing: 24) {
                ForEach(options) { item in
                    Button { tap(item) } label: {
                        Color.clear.frame(width: 96, height: 96)
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: item.tint, cornerRadius: 48, depth: 7))
                    .modifier(Shake(shakes: shakes[item.id] ?? 0))
                    .accessibilityLabel(item.id)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .overlay { CelebrationOverlay(text: praise) }
        .sensoryFeedback(.success, trigger: stars)
        .onAppear {
            isActive = true
            newRound()
        }
        .onDisappear { isActive = false }
    }

    private func tap(_ item: NamedColor) {
        guard praise == nil else { return }
        if item == target {
            onAnswer(true)
            stars += 1
            praise = Speaker.shared.praise()
            Task {
                try? await Task.sleep(for: .seconds(1.4))
                praise = nil
                // Oyundan çıkıldıysa yeni soruyu sesli okumasın.
                if isActive { newRound() }
            }
        } else {
            onAnswer(false)
            withAnimation(.linear(duration: 0.4)) { shakes[item.id, default: 0] += 1 }
            Speaker.shared.say("Bu \(item.id.lowercased(with: Locale(identifier: "tr_TR"))). Tekrar dene!")
        }
    }

    private func newRound() {
        let count = [3, 4, 6][min(max(level, 1), 3) - 1]
        var pool = palette.shuffled()
        if pool.first == target { pool.swapAt(0, 1) }
        options = Array(pool.prefix(count)).shuffled()
        target = pool.first
        Speaker.shared.say(prompt)
    }
}
