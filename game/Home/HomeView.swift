import SwiftUI

/// Ana ekrandan gidilebilen sayfalar.
nonisolated enum Route: Hashable {
    case game(GameKind)
    case collection
    case adventure
}

struct HomeView: View {
    @Environment(AppState.self) private var state
    var onParentTap: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                if !state.todayAdventureSteps.isEmpty {
                    NavigationLink(value: Route.adventure) {
                        AdventureCard()
                    }
                    .buttonStyle(ChunkyButtonStyle(tint: state.isAdventureComplete ? .white : state.todayTheme.tint,
                                                   foreground: state.isAdventureComplete ? Theme.ink : .white,
                                                   cornerRadius: 28, depth: 7))
                }

                if state.limitSeconds != nil {
                    TimeCard()
                }

                NavigationLink(value: Route.collection) {
                    CollectionCard()
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 24, depth: 5))

                Text("Oyunlar")
                    .font(.kid(22, .heavy))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 4)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 16)], spacing: 14) {
                    ForEach(state.visibleGames) { game in
                        NavigationLink(value: Route.game(game)) {
                            GameCardLabel(game: game, level: state.level(for: game))
                        }
                        .buttonStyle(ChunkyButtonStyle(tint: game.tint, cornerRadius: 28, depth: 7))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .statusBarBackdrop()
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Mascot(size: 64, accessories: state.equippedAccessories)
            VStack(alignment: .leading, spacing: 2) {
                Text("Merhaba \(state.child.displayName)!")
                    .font(.kid(28, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(state.data.profiles.count > 1 ? "Ne oynayalım?" : "Ben Gün. Ne oynayalım?")
                    .font(.kid(16, .semibold))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            if state.data.profiles.count > 1 {
                Button {
                    withAnimation { state.hasPickedProfile = false }
                } label: {
                    Text(state.child.avatar)
                        .font(.system(size: 26))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 24, depth: 4))
                .accessibilityLabel("Oyuncuyu değiştir")
            }
            Button(action: onParentTap) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 18, weight: .bold))
                    .frame(width: 48, height: 48)
            }
            .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.inkSoft, cornerRadius: 24, depth: 4))
            .accessibilityLabel("Ebeveyn")
        }
    }
}

private struct GameCardLabel: View {
    let game: GameKind
    let level: Int

    /// Sarı zeminde beyaz yazı okunmadığı için koyu yazı.
    private var textColor: Color { game.tint == .sun ? Theme.ink : .white }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: game.symbol)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(game.tint.color)
                .frame(width: 56, height: 56)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
            Spacer(minLength: 14)
            Text(game.title)
                .font(.kid(20, .heavy))
                .foregroundStyle(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(game.skill)
                .font(.kid(14, .semibold))
                .foregroundStyle(textColor.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if game.maxLevel > 1 {
                HStack(spacing: 4) {
                    ForEach(1...game.maxLevel, id: \.self) { i in
                        Capsule()
                            .fill(textColor.opacity(i <= level ? 1 : 0.3))
                            .frame(width: 14, height: 6)
                    }
                }
                .padding(.top, 6)
                .accessibilityLabel("Seviye \(level) / \(game.maxLevel)")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 164, alignment: .topLeading)
        .background(alignment: .topTrailing) {
            Circle()
                .fill(.white.opacity(0.16))
                .frame(width: 120, height: 120)
                .offset(x: 44, y: -44)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

/// Kalan oyun süresini çocuğa görsel olarak gösterir.
private struct TimeCard: View {
    @Environment(AppState.self) private var state

    var body: some View {
        if let remaining = state.remainingSeconds, let limit = state.limitSeconds {
            let tint: Tint = remaining <= 120 ? .orange : .grass
            HStack(spacing: 14) {
                Image(systemName: "hourglass")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(tint.color)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(tint.color.opacity(0.15)))
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Oyun süren")
                            .font(.kid(16, .bold))
                            .foregroundStyle(Theme.inkSoft)
                        Spacer()
                        Text(remaining >= 60 ? "\(remaining / 60) dk kaldı" : "\(remaining) sn kaldı")
                            .font(.kid(16, .heavy))
                            .foregroundStyle(Theme.ink)
                            .monospacedDigit()
                    }
                    ChunkyProgress(value: Double(remaining) / Double(max(limit, 1)), tint: tint)
                }
            }
            .kidCard(padding: 16, radius: 24)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Yıldızları ve bir sonraki hediyeyi gösteren kart.
private struct CollectionCard: View {
    @Environment(AppState.self) private var state

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "gift.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Tint.grape.color)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Tint.grape.color.opacity(0.14)))
                .overlay(alignment: .topTrailing) {
                    if !state.child.newItems.isEmpty {
                        Circle()
                            .fill(Tint.coral.color)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    }
                }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Koleksiyonum")
                        .font(.kid(16, .bold))
                        .foregroundStyle(Theme.inkSoft)
                    Spacer()
                    Label("\(state.child.totalStars)", systemImage: "star.fill")
                        .font(.kid(16, .heavy))
                        .foregroundStyle(Theme.ink)
                        .labelStyle(StarLabelStyle())
                }
                if let next = state.nextAccessory {
                    HStack(spacing: 8) {
                        ChunkyProgress(value: state.nextAccessoryProgress, tint: .sun)
                        Text(next.emoji)
                            .font(.system(size: 20))
                            .grayscale(1)
                            .opacity(0.5)
                    }
                } else {
                    Text("Hepsini topladın! 🎉")
                        .font(.kid(15, .heavy))
                        .foregroundStyle(Theme.ink)
                }
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.inkSoft)
        }
        .padding(16)
        .accessibilityElement(children: .combine)
    }
}

private struct StarLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.foregroundStyle(Tint.sun.color)
            configuration.title
        }
    }
}

/// Günün macerasını tanıtan büyük kart.
private struct AdventureCard: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let theme = state.todayTheme
        let done = state.isAdventureComplete
        HStack(spacing: 14) {
            Text(theme.emoji)
                .font(.system(size: 40))
                .frame(width: 68, height: 68)
                .background(Circle().fill(.white.opacity(done ? 1 : 0.25)))
                .overlay(alignment: .bottomTrailing) {
                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(.white, Tint.grass.color)
                    }
                }
            VStack(alignment: .leading, spacing: 6) {
                Text(done ? "Bugünün macerası bitti!" : "Günün macerası")
                    .font(.kid(14, .heavy))
                    .opacity(0.85)
                Text(theme.title)
                    .font(.kid(22, .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 6) {
                    ForEach(Array(state.todayAdventureSteps.enumerated()), id: \.offset) { i, game in
                        Image(systemName: i < state.adventureDone ? "checkmark" : game.symbol)
                            .font(.system(size: 13, weight: .heavy))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(done ? Theme.track : .white.opacity(i < state.adventureDone ? 0.5 : 0.25)))
                    }
                }
            }
            Spacer(minLength: 0)
            if !done {
                Image(systemName: "play.fill")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(theme.tint.color)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(.white))
            }
        }
        .padding(16)
        .accessibilityElement(children: .combine)
    }
}
