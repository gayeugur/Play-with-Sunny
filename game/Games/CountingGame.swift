import SwiftUI

struct CountingGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    private static let things: [(emoji: String, name: String)] = [
        ("🍎", "elma"), ("⭐️", "yıldız"), ("🐟", "balık"), ("🎈", "balon"),
        ("🐞", "uğur böceği"), ("🌸", "çiçek"), ("🐥", "civciv"), ("🚗", "araba"),
    ]

    @State private var thing = CountingGame.things[0]
    @State private var count = 1
    @State private var options: [Int] = []
    @State private var praise: String?
    @State private var isActive = false
    @State private var shakes: [Int: CGFloat] = [:]

    private var maxCount: Int { [3, 5, 10, 15][min(max(level, 1), 4) - 1] }
    private var prompt: String { "Kaç tane \(thing.name) var?" }

    var body: some View {
        VStack(spacing: 24) {
            PromptCard(text: prompt, speech: prompt)

            CenteredFlowLayout(spacing: 10, lineSpacing: 10) {
                ForEach(0..<count, id: \.self) { _ in
                    Text(thing.emoji)
                        .font(.system(size: 44))
                        .frame(width: 54, height: 54)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(minHeight: 120)
            .kidCard(padding: 18)

            HStack(spacing: 16) {
                ForEach(options, id: \.self) { n in
                    Button { choose(n) } label: {
                        Text("\(n)")
                            .font(.kid(42, .heavy))
                            .frame(width: 92, height: 92)
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: .orange, cornerRadius: 26))
                    .modifier(Shake(shakes: shakes[n] ?? 0))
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

    private func choose(_ n: Int) {
        guard praise == nil else { return }
        if n == count {
            onAnswer(true)
            stars += 1
            let text = Speaker.praises.randomElement() ?? "Harika!"
            praise = text
            Speaker.shared.say("\(count) tane \(thing.name). \(text)")
            Task {
                try? await Task.sleep(for: .seconds(1.6))
                praise = nil
                // Oyundan çıkıldıysa yeni soruyu sesli okumasın.
                if isActive { newRound() }
            }
        } else {
            onAnswer(false)
            withAnimation(.linear(duration: 0.4)) { shakes[n, default: 0] += 1 }
            Speaker.shared.say("Bir daha sayalım!")
        }
    }

    private func newRound() {
        thing = Self.things.randomElement() ?? thing
        withAnimation { count = Int.random(in: 1...maxCount) }
        var set: Set<Int> = [count]
        while set.count < 3 { set.insert(Int.random(in: 1...maxCount)) }
        options = set.sorted()
        Speaker.shared.say(prompt)
    }
}
