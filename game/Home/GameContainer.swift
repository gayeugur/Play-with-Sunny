import SwiftUI

/// Macera içindeki bir adım: hikâye cümlesi, hedef ve bitince ne olacağı.
struct AdventureStep {
    let index: Int
    let count: Int
    let onComplete: () -> Void
}

struct GameContainer: View {
    let game: GameKind
    var adventure: AdventureStep?
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    /// Bu oturumda kazanılan yıldızlar; toplam yıldıza eklenir.
    @State private var stars = 0
    @State private var toast: Toast?
    @State private var toastQueue: [Toast] = []
    @State private var isShowingToasts = false
    @State private var goalProgress = 0
    @State private var goalReported = false

    private var level: Int { state.level(for: game) }

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)
            if let adventure {
                storyCard(adventure)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
            }
            if state.isLastRound {
                Label("Son tur! Bitirince dinlenme zamanı", systemImage: "moon.stars.fill")
                    .font(.kid(16, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(height: 40)
                    .background(Capsule().fill(Tint.orange.color))
                    .padding(.bottom, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Label(toast.text, systemImage: toast.symbol)
                    .font(.kid(20, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(height: 56)
                    .background(Capsule().fill(toast.tint.color))
                    .background(Capsule().fill(toast.tint.shade).offset(y: 5))
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: toast)
        .animation(.spring, value: state.isLastRound)
        .sensoryFeedback(.levelChange, trigger: toast)
        .onChange(of: stars) { old, new in
            guard new > old else { return }
            if let adventure, !goalReported {
                goalProgress += new - old
                if goalProgress >= game.adventureGoal {
                    goalReported = true
                    Task {
                        // Kutlamayı izlemesine fırsat ver.
                        try? await Task.sleep(for: .seconds(1.6))
                        if state.currentGame == game { adventure.onComplete() }
                    }
                }
            }
            for accessory in state.addStars(new - old) {
                enqueue(Toast(text: "Yeni hediye: \(accessory.name) \(accessory.emoji)", symbol: "gift.fill",
                              tint: .coral, speech: "Yeni bir hediye kazandın! Koleksiyonuna bak."))
            }
        }
        .background {
            ZStack(alignment: .top) {
                Theme.background
                LinearGradient(colors: [game.tint.color.opacity(0.16), Theme.background],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 320)
            }
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            state.currentGame = game
            state.recordPlay(game)
        }
        .onDisappear {
            if state.currentGame == game { state.currentGame = nil }
            Speaker.shared.stop()
        }
    }

    private var topBar: some View {
        ZStack {
            HStack(spacing: 10) {
                GameIcon(game: game, size: 38)
                VStack(alignment: .leading, spacing: 0) {
                    Text(game.title)
                        .font(.kid(19, .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if game.maxLevel > 1 {
                        Text("Seviye \(level)")
                            .font(.kid(13, .heavy))
                            .foregroundStyle(game.tint.shade)
                            .contentTransition(.numericText())
                            .animation(.spring, value: level)
                    }
                }
            }
            .padding(.horizontal, 96)

            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .heavy))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 24, depth: 4))
                .accessibilityLabel("Geri")
                Spacer()
                if game != .drawing {
                    StarPill(stars: state.child.totalStars)
                }
            }
        }
    }

    private func storyCard(_ step: AdventureStep) -> some View {
        HStack(spacing: 12) {
            Mascot(size: 46, accessories: state.equippedAccessories)
            Text(game.adventureLine)
                .font(.kid(16, .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            VStack(spacing: 4) {
                Text("\(min(goalProgress, game.adventureGoal))/\(game.adventureGoal)")
                    .font(.kid(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText())
                    .animation(.spring, value: goalProgress)
                HStack(spacing: 3) {
                    ForEach(0..<step.count, id: \.self) { i in
                        Circle()
                            .fill(i <= step.index ? game.tint.color : Theme.track)
                            .frame(width: 7, height: 7)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.cardShade).offset(y: 4))
    }

    @ViewBuilder
    private var content: some View {
        switch game {
        case .colors: ColorsGame(level: level, stars: $stars, onAnswer: answer)
        case .counting: CountingGame(level: level, stars: $stars, onAnswer: answer)
        case .memory: MemoryGame(level: level, stars: $stars, onAnswer: answer)
        case .patterns: PatternGame(level: level, stars: $stars, onAnswer: answer)
        case .math: MathGame(level: level, stars: $stars, onAnswer: answer)
        case .words: WordsGame(level: level, stars: $stars, onAnswer: answer)
        case .drawing: DrawingGame()
        case .puzzle: PuzzleGame(level: level, stars: $stars, onAnswer: answer)
        }
    }

    /// Seviye düşüşü çocuğa gösterilmez; sadece yükselişte kutlanır.
    private func answer(_ correct: Bool) {
        guard case .up(let newLevel) = state.recordAnswer(game, correct: correct) else { return }
        enqueue(Toast(text: "Yeni seviye: \(newLevel)", symbol: "arrow.up.circle.fill",
                      tint: .grape, speech: "Tebrikler! Seviye atladın!"))
    }

    /// Bildirimleri sırayla gösterir; oyundan çıkılmışsa konuşmaz.
    private func enqueue(_ item: Toast) {
        toastQueue.append(item)
        guard !isShowingToasts else { return }
        isShowingToasts = true
        Task {
            try? await Task.sleep(for: .seconds(1.3))
            while !toastQueue.isEmpty {
                let next = toastQueue.removeFirst()
                guard state.currentGame == game else { break }
                toast = next
                Speaker.shared.say(next.speech)
                try? await Task.sleep(for: .seconds(2.5))
                toast = nil
                try? await Task.sleep(for: .seconds(0.4))
            }
            toastQueue.removeAll()
            isShowingToasts = false
        }
    }
}

private struct Toast: Equatable {
    let text: String
    let symbol: String
    let tint: Tint
    let speech: String
}
