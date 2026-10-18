import SwiftUI

/// Günün macerası: Gün'ün hikâyesiyle sırayla oynanan 3 oyun ve net bir bitiş.
struct AdventureView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    private enum Phase: Equatable {
        case intro
        case playing
        case between(GameKind)
        case finished([Accessory])
    }

    @State private var phase: Phase = .intro
    @State private var celebration: String?

    private var theme: AdventureTheme { state.todayTheme }
    private var steps: [GameKind] { state.todayAdventureSteps }

    var body: some View {
        ZStack {
            switch phase {
            case .intro:
                intro
                    .transition(.opacity)
            case .playing:
                if state.adventureDone < steps.count {
                    let index = state.adventureDone
                    GameContainer(game: steps[index],
                                  adventure: AdventureStep(index: index, count: steps.count, onComplete: stepCompleted))
                        .id(index)
                        .transition(.opacity)
                }
            case .between(let next):
                between(next)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            case .finished(let unlocked):
                finished(unlocked)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: phase)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if state.isAdventureComplete { phase = .finished([]) }
        }
        .onDisappear { Speaker.shared.stop() }
    }

    private func stepCompleted() {
        let unlocked = state.completeAdventureStep()
        if state.isAdventureComplete {
            phase = .finished(unlocked)
        } else {
            let next = steps[state.adventureDone]
            phase = .between(next)
            Speaker.shared.say("Harika! Sıradaki oyun: \(next.title)")
            Task {
                try? await Task.sleep(for: .seconds(2.2))
                if phase == .between(next) { phase = .playing }
            }
        }
    }

    // MARK: Ekranlar

    private func backButton(tint: Tint = .white) -> some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 20, weight: .heavy))
                .frame(width: 48, height: 48)
        }
        .buttonStyle(ChunkyButtonStyle(tint: tint, foreground: Theme.ink, cornerRadius: 24, depth: 4))
        .accessibilityLabel("Geri")
    }

    private var background: some View {
        ZStack(alignment: .top) {
            Theme.background
            LinearGradient(colors: [theme.tint.color.opacity(0.28), Theme.background],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 480)
        }
        .ignoresSafeArea()
    }

    private var intro: some View {
        VStack(spacing: 18) {
            HStack {
                backButton()
                Spacer()
            }
            Spacer(minLength: 0)
            ZStack(alignment: .bottomTrailing) {
                Mascot(size: 150, accessories: state.equippedAccessories)
                Text(theme.emoji)
                    .font(.system(size: 54))
                    .offset(x: 26, y: 6)
            }
            Text("Günün Macerası")
                .font(.kid(17, .heavy))
                .foregroundStyle(theme.tint.shade)
            Text(theme.title)
                .font(.kid(32, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text(theme.intro)
                .font(.kid(18, .semibold))
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            HStack(spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, game in
                    if i > 0 {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(Theme.cardShade)
                    }
                    GameIcon(game: game, size: 56)
                        .opacity(i < state.adventureDone ? 0.45 : 1)
                        .overlay(alignment: .topTrailing) {
                            if i < state.adventureDone {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(.white, Tint.grass.color)
                                    .offset(x: 8, y: -8)
                            }
                        }
                }
            }
            .padding(.vertical, 8)

            Spacer(minLength: 0)

            Button {
                phase = .playing
            } label: {
                Text(state.adventureDone == 0 ? "Başlayalım!" : "Devam et")
                    .font(.kid(22, .heavy))
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
            }
            .buttonStyle(ChunkyButtonStyle(tint: theme.tint))
        }
        .padding(20)
        .background(background)
        .onAppear { Speaker.shared.say(theme.intro) }
    }

    private func between(_ next: GameKind) -> some View {
        VStack(spacing: 20) {
            Spacer()
            Mascot(size: 130, accessories: state.equippedAccessories)
            Text("Harika!")
                .font(.kid(34, .heavy))
                .foregroundStyle(Theme.ink)
            Text("Sıradaki oyun")
                .font(.kid(18, .semibold))
                .foregroundStyle(Theme.inkSoft)
            HStack(spacing: 12) {
                GameIcon(game: next, size: 52)
                Text(next.title)
                    .font(.kid(24, .heavy))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .background(Capsule().fill(.white))
            .background(Capsule().fill(Theme.cardShade).offset(y: 5))
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(background)
    }

    private func finished(_ unlocked: [Accessory]) -> some View {
        VStack(spacing: 18) {
            HStack {
                backButton()
                Spacer()
            }
            Spacer(minLength: 0)
            Mascot(size: 150, accessories: state.equippedAccessories)
            Text("Macera tamamlandı!")
                .font(.kid(32, .heavy))
                .foregroundStyle(Theme.ink)
            Text(theme.finale)
                .font(.kid(18, .semibold))
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .foregroundStyle(Tint.sun.color)
                Text("+5 bonus yıldız")
                    .foregroundStyle(Theme.ink)
            }
            .font(.kid(20, .heavy))
            .kidPill()
            if !unlocked.isEmpty {
                HStack(spacing: 8) {
                    Text("Yeni hediye:")
                        .font(.kid(17, .bold))
                        .foregroundStyle(Theme.inkSoft)
                    ForEach(unlocked) { item in
                        Text("\(item.emoji) \(item.name)")
                            .font(.kid(17, .heavy))
                            .foregroundStyle(Theme.ink)
                    }
                }
            }
            Text("Yarın Gün'le yeni bir macera seni bekliyor.")
                .font(.kid(15, .semibold))
                .foregroundStyle(Theme.inkSoft)
            Spacer(minLength: 0)
            Button { dismiss() } label: {
                Text("Ana sayfaya dön")
                    .font(.kid(22, .heavy))
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
            }
            .buttonStyle(ChunkyButtonStyle(tint: .grass))
        }
        .padding(20)
        .background(background)
        .overlay { CelebrationOverlay(text: celebration) }
        .onAppear {
            Speaker.shared.say("Macera tamamlandı! \(theme.finale)")
            celebration = "Tebrikler!"
            Task {
                try? await Task.sleep(for: .seconds(2))
                celebration = nil
            }
        }
    }
}
