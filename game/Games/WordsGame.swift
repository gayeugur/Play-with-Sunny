import SwiftUI

private struct LetterTile: Identifiable {
    let id = UUID()
    let letter: Character
    var isUsed = false
}

struct WordsGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    private static let words: [(String, String)] = [
        ("ARI", "🐝"), ("AYI", "🐻"), ("TOP", "⚽️"), ("EV", "🏠"), ("AY", "🌙"), ("KUŞ", "🐦"),
        ("SÜT", "🥛"), ("BAL", "🍯"), ("AT", "🐴"), ("EL", "✋"),
        ("ELMA", "🍎"), ("KEDİ", "🐱"), ("BALIK", "🐟"), ("UÇAK", "✈️"), ("ARABA", "🚗"),
        ("GÜNEŞ", "☀️"), ("ÇİÇEK", "🌸"), ("KALEM", "✏️"), ("KİTAP", "📚"), ("ÇİLEK", "🍓"), ("ROKET", "🚀"),
        ("ZÜRAFA", "🦒"), ("KELEBEK", "🦋"), ("ŞEMSİYE", "☂️"), ("KAPLUMBAĞA", "🐢"),
        ("PENGUEN", "🐧"), ("GÖKKUŞAĞI", "🌈"), ("DONDURMA", "🍦"), ("BİSİKLET", "🚲"),
        ("TAVŞAN", "🐰"), ("YILDIZ", "⭐️"),
    ]

    /// Seviye 1: 2–3 harf · 2: 4–5 harf · 3: 6+ harf
    private var pool: [(String, String)] {
        let range: ClosedRange<Int> = switch level {
        case ...1: 2...3
        case 2: 4...5
        default: 6...12
        }
        return Self.words.filter { range.contains($0.0.count) }
    }

    @State private var word: [Character] = []
    @State private var wordText = ""
    @State private var emoji = ""
    @State private var tiles: [LetterTile] = []
    @State private var filled = 0
    @State private var praise: String?
    @State private var isActive = false
    @State private var shakes: [UUID: CGFloat] = [:]

    private var spokenWord: String { wordText.lowercased(with: Locale(identifier: "tr_TR")) }

    private var slotWidth: CGFloat {
        let count = CGFloat(max(word.count, 1))
        return min(46, (340 - (count - 1) * 6) / count)
    }

    var body: some View {
        VStack(spacing: 20) {
            ZStack(alignment: .topTrailing) {
                Text(emoji)
                    .font(.system(size: 88))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                SpeakButton(text: spokenWord)
            }
            .kidCard(padding: 16)

            Text("Harflere sırayla dokun")
                .font(.kid(17, .bold))
                .foregroundStyle(Theme.inkSoft)

            HStack(spacing: 6) {
                ForEach(word.indices, id: \.self) { i in
                    let isFilled = i < filled
                    Text(isFilled ? String(word[i]) : "")
                        .font(.kid(slotWidth * 0.62, .heavy))
                        .foregroundStyle(.white)
                        .frame(width: slotWidth, height: slotWidth * 1.2)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isFilled ? Tint.pink.color : .white)
                        )
                        .overlay {
                            if !isFilled {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Theme.inkSoft.opacity(0.35), style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
                            }
                        }
                        .scaleEffect(isFilled ? 1 : 0.94)
                }
            }

            CenteredFlowLayout(spacing: 12, lineSpacing: 8) {
                ForEach(tiles) { tile in
                    Button { tap(tile) } label: {
                        Text(String(tile.letter))
                            .font(.kid(30, .heavy))
                            .frame(width: 64, height: 64)
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: .pink, cornerRadius: 20))
                    .opacity(tile.isUsed ? 0.2 : 1)
                    .disabled(tile.isUsed)
                    .modifier(Shake(shakes: shakes[tile.id] ?? 0))
                }
            }
            .padding(.top, 6)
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

    private func tap(_ tile: LetterTile) {
        guard praise == nil, filled < word.count else { return }
        guard tile.letter == word[filled], let index = tiles.firstIndex(where: { $0.id == tile.id }) else {
            onAnswer(false)
            withAnimation(.linear(duration: 0.4)) { shakes[tile.id, default: 0] += 1 }
            return
        }
        withAnimation(.spring) {
            tiles[index].isUsed = true
            filled += 1
        }
        if filled == word.count {
            onAnswer(true)
            stars += 1
            let text = Speaker.praises.randomElement() ?? "Harika!"
            praise = text
            Speaker.shared.say("\(spokenWord). \(text)")
            Task {
                try? await Task.sleep(for: .seconds(1.8))
                praise = nil
                // Oyundan çıkıldıysa yeni soruyu sesli okumasın.
                if isActive { newRound() }
            }
        }
    }

    private func newRound() {
        let candidates = pool.isEmpty ? Self.words : pool
        var pick = candidates.randomElement() ?? candidates[0]
        if pick.0 == wordText, let other = candidates.filter({ $0.0 != wordText }).randomElement() { pick = other }
        wordText = pick.0
        emoji = pick.1
        word = Array(pick.0)
        tiles = word.map { LetterTile(letter: $0) }.shuffled()
        filled = 0
        Speaker.shared.say(spokenWord)
    }
}
