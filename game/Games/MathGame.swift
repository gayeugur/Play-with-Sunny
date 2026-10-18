import SwiftUI

struct MathGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    @State private var question = ""
    @State private var spoken = ""
    @State private var answer = 0
    @State private var options: [Int] = []
    @State private var streak = 0
    @State private var praise: String?
    @State private var isActive = false
    @State private var shakes: [Int: CGFloat] = [:]

    var body: some View {
        VStack(spacing: 22) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 6) {
                    Text("Sonuç kaç?")
                        .font(.kid(17, .bold))
                        .foregroundStyle(Theme.inkSoft)
                    Text(question)
                        .font(.kid(58, .heavy))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                SpeakButton(text: spoken)
            }
            .kidCard(padding: 16)

            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                Text("\(streak) doğru üst üste!")
            }
            .font(.kid(16, .heavy))
            .foregroundStyle(Tint.orange.color)
            .opacity(streak >= 3 ? 1 : 0)
            .scaleEffect(streak >= 3 ? 1 : 0.8)
            .animation(.spring, value: streak)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                ForEach(options, id: \.self) { n in
                    Button { choose(n) } label: {
                        Text("\(n)")
                            .font(.kid(38, .heavy))
                            .frame(maxWidth: .infinity)
                            .frame(height: 84)
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: .sky, cornerRadius: 24))
                    .modifier(Shake(shakes: shakes[n] ?? 0))
                }
            }
            .frame(maxWidth: 480)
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
        if n == answer {
            onAnswer(true)
            stars += 1
            streak += 1
            praise = Speaker.shared.praise()
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                praise = nil
                // Oyundan çıkıldıysa yeni soruyu sesli okumasın.
                if isActive { newRound() }
            }
        } else {
            onAnswer(false)
            streak = 0
            withAnimation(.linear(duration: 0.4)) { shakes[n, default: 0] += 1 }
            Speaker.shared.say("Neredeyse! Bir daha dene.")
        }
    }

    private func newRound() {
        var a = 0, b = 0, symbol = "+", word = "artı"
        // Seviye 1: +10 · 2: ±10 · 3: ±20 · 4: ±50 ve küçük çarpım · 5: ±100 ve çarpım · 6: dört işlem
        let ops: [String] = switch level {
        case ...1: ["+"]
        case 2, 3: ["+", "-"]
        case 4, 5: ["+", "-", "×"]
        default: ["+", "-", "×", "÷"]
        }
        let limit = [10, 10, 20, 50, 100, 100][min(max(level, 1), 6) - 1]
        let maxFactor = level <= 4 ? 5 : 10

        switch ops.randomElement() ?? "+" {
        case "-":
            a = Int.random(in: 2...limit)
            b = Int.random(in: 1...a)
            answer = a - b
            symbol = "−"; word = "eksi"
        case "×":
            a = Int.random(in: 2...maxFactor)
            b = Int.random(in: 2...10)
            answer = a * b
            symbol = "×"; word = "çarpı"
        case "÷":
            b = Int.random(in: 2...10)
            answer = Int.random(in: 2...10)
            a = b * answer
            symbol = "÷"; word = "bölü"
        default:
            a = Int.random(in: 1...(limit - 1))
            b = Int.random(in: 1...(limit - a))
            answer = a + b
        }

        question = "\(a) \(symbol) \(b)"
        spoken = "\(a) \(word) \(b) kaç eder?"

        var set: Set<Int> = [answer]
        while set.count < 4 {
            let candidate = answer + Int.random(in: -5...5)
            if candidate >= 0 { set.insert(candidate) }
        }
        options = Array(set).shuffled()
        Speaker.shared.say(spoken)
    }
}
