import SwiftUI

struct PatternGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    private static let sets: [[String]] = [
        ["🍎", "🍌", "🍇", "🍓", "🍊"],
        ["🔴", "🔵", "🟡", "🟢", "🟣"],
        ["🐶", "🐱", "🐰", "🐻", "🐸"],
        ["⭐️", "🌙", "☀️", "☁️", "⚡️"],
        ["🚗", "🚌", "🚲", "✈️", "🚀"],
    ]

    @State private var sequence: [String] = []
    @State private var answer = ""
    @State private var options: [String] = []
    @State private var praise: String?
    @State private var isActive = false
    @State private var revealed = false
    @State private var shakes: [String: CGFloat] = [:]

    private let prompt = "Sıradaki hangisi?"

    /// Her şablon, tekrar eden birimi gösterir (0 = ilk öğe, 1 = ikinci...).
    private var templates: [[Int]] {
        switch level {
        case ...1: [[0, 1]]
        case 2: [[0, 1], [0, 0, 1], [0, 1, 1]]
        case 3: [[0, 1, 2], [0, 0, 1], [0, 1, 1], [0, 1, 2, 1]]
        default: [[0, 1, 1, 2], [0, 0, 1, 1], [0, 1, 2, 3], [0, 1, 2, 1], [0, 0, 1, 2]]
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            PromptCard(text: prompt, speech: prompt)

            CenteredFlowLayout(spacing: 6, lineSpacing: 10) {
                ForEach(Array(sequence.enumerated()), id: \.offset) { _, item in
                    Text(item)
                        .font(.system(size: 40))
                        .frame(width: 56, height: 56)
                }
                slot
            }
            .kidCard(padding: 16)

            HStack(spacing: 16) {
                ForEach(options, id: \.self) { option in
                    Button { choose(option) } label: {
                        Text(option)
                            .font(.system(size: 46))
                            .frame(width: 92, height: 92)
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 26))
                    .modifier(Shake(shakes: shakes[option] ?? 0))
                }
            }
            .padding(.top, 8)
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

    private var slot: some View {
        ZStack {
            if revealed {
                Text(answer)
                    .font(.system(size: 40))
                    .transition(.scale)
            } else {
                Text("?")
                    .font(.kid(30, .heavy))
                    .foregroundStyle(Tint.mint.color)
            }
        }
        .frame(width: 56, height: 56)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Tint.mint.color, style: StrokeStyle(lineWidth: 3, dash: revealed ? [] : [7, 5]))
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Tint.mint.color.opacity(0.1)))
        )
        .animation(.spring, value: revealed)
    }

    private func choose(_ option: String) {
        guard praise == nil else { return }
        if option == answer {
            onAnswer(true)
            stars += 1
            revealed = true
            praise = Speaker.shared.praise()
            Task {
                try? await Task.sleep(for: .seconds(1.4))
                praise = nil
                // Oyundan çıkıldıysa yeni soruyu sesli okumasın.
                if isActive { newRound() }
            }
        } else {
            onAnswer(false)
            withAnimation(.linear(duration: 0.4)) { shakes[option, default: 0] += 1 }
            Speaker.shared.say("Tekrar bak, hangisi tekrar ediyor?")
        }
    }

    private func newRound() {
        let template = templates.randomElement() ?? [0, 1]
        let items = (Self.sets.randomElement() ?? Self.sets[0]).shuffled()
        let unit = template.map { items[$0] }
        let length = level <= 2 ? 6 : 8
        let full = (0...length).map { unit[$0 % unit.count] }

        sequence = Array(full.prefix(length))
        answer = full[length]
        var choices: Set<String> = [answer]
        for item in items where choices.count < 3 { choices.insert(item) }
        options = Array(choices).shuffled()
        revealed = false
        Speaker.shared.say(prompt)
    }
}
