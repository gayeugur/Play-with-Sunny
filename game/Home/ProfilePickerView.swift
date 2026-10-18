import SwiftUI

/// Birden fazla çocuk varsa açılışta "Kim oynuyor?" ekranı.
struct ProfilePickerView: View {
    @Environment(AppState.self) private var state
    var onParentTap: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Mascot(size: 120, accessories: [])
                        .padding(.top, 24)
                    Text("Kim oynuyor?")
                        .font(.kid(34, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text("Ben Gün! Seninle oynamak için sabırsızlanıyorum.")
                        .font(.kid(17, .semibold))
                        .foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                    ForEach(state.data.profiles) { profile in
                        Button {
                            Speaker.shared.say("Merhaba \(profile.displayName)!")
                            withAnimation(.spring) { state.selectProfile(profile.id) }
                        } label: {
                            VStack(spacing: 8) {
                                Text(profile.avatar)
                                    .font(.system(size: 64))
                                Text(profile.displayName)
                                    .font(.kid(20, .heavy))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Label("\(profile.totalStars)", systemImage: "star.fill")
                                    .font(.kid(15, .bold))
                                    .foregroundStyle(Theme.inkSoft)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 176)
                        }
                        .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 28, depth: 6))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top) {
            HStack {
                Spacer()
                Button(action: onParentTap) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.inkSoft, cornerRadius: 24, depth: 4))
                .accessibilityLabel("Ebeveyn")
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear { Speaker.shared.say("Kim oynuyor?") }
    }
}
