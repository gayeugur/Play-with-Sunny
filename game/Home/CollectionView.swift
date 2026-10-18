import SwiftUI

/// Yıldızlarla açılan aksesuarlar. Çocuk dokunarak maskotu giydirir.
struct CollectionView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    /// Ekran açıldığında "yeni" olanlar; açılınca görüldü sayılır ama rozetler bu ekranda kalır.
    @State private var newAtOpen: Set<String> = []

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                stage
                nextReward
                ForEach(AccessorySlot.allCases) { slot in
                    section(slot)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Theme.background)
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            newAtOpen = state.child.newItems
            state.markCollectionSeen()
            Speaker.shared.say("Koleksiyonun! Dokunarak giydir.")
        }
        .onDisappear { Speaker.shared.stop() }
    }

    private var topBar: some View {
        ZStack {
            Text("Koleksiyonum")
                .font(.kid(20, .heavy))
                .foregroundStyle(Theme.ink)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .heavy))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 24, depth: 4))
                .accessibilityLabel("Geri")
                Spacer()
                StarPill(stars: state.child.totalStars)
            }
        }
    }

    private var stage: some View {
        VStack(spacing: 6) {
            Mascot(size: 150, accessories: state.equippedAccessories)
                .padding(.top, 34)
                .animation(.spring(response: 0.35, dampingFraction: 0.6), value: state.child.equipped)
            Text("Dokunarak giydir!")
                .font(.kid(16, .bold))
                .foregroundStyle(Theme.inkSoft)
        }
        .kidCard(padding: 16)
        .background(alignment: .top) {
            LinearGradient(colors: [Tint.sky.color.opacity(0.18), .clear], startPoint: .top, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .padding(.bottom, 5)
        }
    }

    @ViewBuilder
    private var nextReward: some View {
        if let next = state.nextAccessory {
            HStack(spacing: 14) {
                Text(next.emoji)
                    .font(.system(size: 34))
                    .grayscale(1)
                    .opacity(0.5)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(Theme.track))
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Sonraki hediye")
                            .font(.kid(16, .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(Theme.inkSoft)
                        Spacer()
                        Label("\(next.stars - state.child.totalStars) yıldız kaldı", systemImage: "star.fill")
                            .font(.kid(15, .heavy))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    ChunkyProgress(value: state.nextAccessoryProgress, tint: .sun)
                }
            }
            .kidCard(padding: 16, radius: 24)
        } else {
            Text("Hepsini topladın! 🎉")
                .font(.kid(20, .heavy))
                .foregroundStyle(Theme.ink)
                .kidCard(padding: 18, radius: 24)
        }
    }

    private func section(_ slot: AccessorySlot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(slot.title)
                .font(.kid(20, .heavy))
                .foregroundStyle(Theme.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(Accessory.all.filter { $0.slot == slot }) { accessory in
                    ItemTile(accessory: accessory,
                             isUnlocked: state.isUnlocked(accessory),
                             isEquipped: state.isEquipped(accessory),
                             isNew: newAtOpen.contains(accessory.id)) {
                        tap(accessory)
                    }
                }
            }
        }
    }

    private func tap(_ accessory: Accessory) {
        guard state.isUnlocked(accessory) else {
            Speaker.shared.say("\(accessory.stars) yıldızda açılacak. Oynamaya devam!")
            return
        }
        let wasEquipped = state.isEquipped(accessory)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            state.toggleEquip(accessory)
        }
        if !wasEquipped { Speaker.shared.say("Çok yakıştı!") }
    }
}

private struct ItemTile: View {
    let accessory: Accessory
    let isUnlocked: Bool
    let isEquipped: Bool
    let isNew: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(accessory.emoji)
                    .font(.system(size: 42))
                    .grayscale(isUnlocked ? 0 : 1)
                    .opacity(isUnlocked ? 1 : 0.3)
                if isUnlocked {
                    Text(accessory.name)
                        .font(.kid(13, .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else {
                    Label("\(accessory.stars)", systemImage: "star.fill")
                        .font(.kid(13, .heavy))
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 100)
            .overlay(alignment: .topTrailing) {
                if !isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.inkSoft)
                        .padding(10)
                } else if isNew {
                    Text("YENİ")
                        .font(.kid(11, .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Tint.coral.color))
                        .padding(6)
                }
            }
        }
        .buttonStyle(ChunkyButtonStyle(tint: isEquipped ? .sky : .white,
                                       foreground: isEquipped ? .white : Theme.ink,
                                       cornerRadius: 22, depth: 5))
        .accessibilityLabel(isUnlocked ? accessory.name : "\(accessory.name), \(accessory.stars) yıldızda açılır")
        .accessibilityAddTraits(isEquipped ? .isSelected : [])
    }
}
