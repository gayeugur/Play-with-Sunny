import SwiftUI

private struct MemoryCard: Identifiable {
    let id = UUID()
    let emoji: String
    var isFaceUp = false
    var isMatched = false
}

struct MemoryGame: View {
    let level: Int
    @Binding var stars: Int
    var onAnswer: (Bool) -> Void = { _ in }

    private static let emojis = ["🐶", "🐱", "🦊", "🐼", "🐸", "🦁", "🐵", "🐧", "🦄", "🐙", "🐢", "🦋"]

    @State private var cards: [MemoryCard] = []
    @State private var firstIndex: Int?
    @State private var isBusy = false
    @State private var moves = 0
    @State private var praise: String?

    private var pairCount: Int { [2, 3, 4, 6, 8][min(max(level, 1), 5) - 1] }

    private var columnCount: Int {
        switch cards.count {
        case ...4: 2
        case ...6: 3
        default: 4
        }
    }
    private var isWon: Bool { !cards.isEmpty && cards.allSatisfy(\.isMatched) }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                InfoPill(symbol: "hand.tap.fill", text: "\(moves) hamle")
                Spacer()
                Button(action: newGame) {
                    Label("Yeniden", systemImage: "arrow.clockwise")
                        .font(.kid(16, .heavy))
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 22, depth: 4))
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: columnCount), spacing: 14) {
                ForEach(cards.indices, id: \.self) { i in
                    CardView(card: cards[i])
                        .aspectRatio(0.8, contentMode: .fit)
                        .onTapGesture { flip(i) }
                }
            }
            .frame(maxWidth: 520)

            if isWon {
                Button(action: newGame) {
                    Label("Tekrar oyna", systemImage: "arrow.clockwise")
                        .font(.kid(22, .heavy))
                        .padding(.horizontal, 28)
                        .frame(height: 62)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .grape))
                .transition(.scale.combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .animation(.spring, value: isWon)
        .overlay { CelebrationOverlay(text: praise) }
        .sensoryFeedback(.success, trigger: stars)
        .onAppear { if cards.isEmpty { newGame() } }
    }

    private func flip(_ i: Int) {
        guard !isBusy, !cards[i].isFaceUp, !cards[i].isMatched else { return }
        withAnimation(.easeInOut(duration: 0.35)) { cards[i].isFaceUp = true }

        guard let first = firstIndex else {
            firstIndex = i
            return
        }
        firstIndex = nil
        moves += 1

        if cards[first].emoji == cards[i].emoji {
            withAnimation(.spring.delay(0.2)) {
                cards[first].isMatched = true
                cards[i].isMatched = true
            }
            if isWon {
                onAnswer(true)
                stars += 1
                praise = "Hepsini buldun!"
                Speaker.shared.say("Hepsini buldun! \(Speaker.praises.randomElement() ?? "")")
                Task {
                    try? await Task.sleep(for: .seconds(1.8))
                    praise = nil
                }
            }
        } else {
            isBusy = true
            Task {
                try? await Task.sleep(for: .seconds(0.9))
                withAnimation(.easeInOut(duration: 0.35)) {
                    cards[first].isFaceUp = false
                    cards[i].isFaceUp = false
                }
                isBusy = false
            }
        }
    }

    private func newGame() {
        let chosen = Self.emojis.shuffled().prefix(pairCount)
        withAnimation {
            cards = (chosen + chosen).map { MemoryCard(emoji: $0) }.shuffled()
        }
        firstIndex = nil
        moves = 0
        isBusy = false
    }
}

private struct CardView: View {
    let card: MemoryCard

    var body: some View {
        let showFront = card.isFaceUp || card.isMatched
        ZStack {
            face(fill: .white, shade: card.isMatched ? Tint.grass.shade : Theme.cardShade) {
                Text(card.emoji)
                    .font(.system(size: 44))
                    .minimumScaleFactor(0.5)
            }
            .overlay {
                if card.isMatched {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Tint.grass.color, lineWidth: 3)
                }
            }
            .opacity(showFront ? 1 : 0)
            .rotation3DEffect(.degrees(showFront ? 0 : -180), axis: (x: 0, y: 1, z: 0))

            face(fill: Tint.grape.color, shade: Tint.grape.shade) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 2)
                        .padding(7)
                    Image(systemName: "questionmark")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .opacity(showFront ? 0 : 1)
            .rotation3DEffect(.degrees(showFront ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        }
        .scaleEffect(card.isMatched ? 0.95 : 1)
        .accessibilityLabel(showFront ? card.emoji : "Kapalı kart")
        .accessibilityAddTraits(.isButton)
    }

    private func face<Content: View>(fill: Color, shade: Color, @ViewBuilder content: () -> Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return shape.fill(fill)
            .overlay { content() }
            .background(shape.fill(shade).offset(y: 5))
    }
}
