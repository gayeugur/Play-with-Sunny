import SwiftUI

/// İlk açılışta ebeveyne gösterilen kurulum ekranı.
struct WelcomeView: View {
    @Environment(AppState.self) private var state

    private static let limits = [15, 30, 45, 60, 90, 0]

    @State private var nickname = ""
    @State private var avatar = "🦁"
    @State private var ageGroup: AgeGroup = .middle

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(spacing: 10) {
                    Mascot(size: 96)
                    Text("Gün ile Oyna'ya\nhoş geldiniz!")
                        .multilineTextAlignment(.center)
                        .font(.kid(32, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text("Çocuğunuza teslim etmeden önce birkaç ayarı birlikte yapalım. Bunları daha sonra ebeveyn panelinden değiştirebilirsiniz.")
                        .font(.kid(16, .medium))
                        .foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                section("Sözümüz") {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(PrivacyPromise.all) { promise in
                            HStack(spacing: 14) {
                                Image(systemName: promise.symbol)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Tint.mint.color)
                                    .frame(width: 36, height: 36)
                                    .background(Circle().fill(Tint.mint.color.opacity(0.14)))
                                Text(promise.text)
                                    .font(.kid(16, .semibold))
                                    .foregroundStyle(Theme.ink)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                    .kidCard(padding: 18, radius: 24)
                }

                section("Çocuğunuz") {
                    VStack(alignment: .leading, spacing: 10) {
                        ChildEditor(nickname: $nickname, avatar: $avatar, ageGroup: $ageGroup)
                        Text("Takma ad sadece bu cihazda kalır. Kardeşleri daha sonra ebeveyn panelinden ekleyebilirsiniz.")
                            .font(.kid(14, .medium))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }

                section("Günlük oyun süresi") {
                    VStack(alignment: .leading, spacing: 10) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                            ForEach(Self.limits, id: \.self) { minutes in
                                ChoiceChip(title: minutes == 0 ? "Sınırsız" : "\(minutes) dk",
                                           isSelected: state.data.dailyLimitMinutes == minutes) {
                                    state.data.dailyLimitMinutes = minutes
                                }
                            }
                        }
                        Text("Süre sadece oyun oynanırken azalır. Süre dolunca çocuğunuz nazik bir \"bugünlük bu kadar\" ekranı görür. Süre eklemek sadece ebeveyn kapısıyla mümkündür.")
                            .font(.kid(14, .medium))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }

                Button {
                    state.data.dayKey = AppState.dayKey(for: .now)
                    state.addProfile(nickname: nickname, avatar: avatar, ageGroup: ageGroup)
                    state.hasPickedProfile = true
                    state.data.hasCompletedSetup = true
                } label: {
                    Text("Başlayalım")
                        .font(.kid(22, .heavy))
                        .frame(maxWidth: .infinity)
                        .frame(height: 62)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .grass))
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .statusBarBackdrop()
        .background(Theme.background.ignoresSafeArea())
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.kid(20, .heavy))
                .foregroundStyle(Theme.ink)
            content()
        }
    }
}

struct ChoiceChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.kid(17, .heavy))
                .frame(maxWidth: .infinity)
                .frame(height: 52)
        }
        .buttonStyle(ChunkyButtonStyle(tint: isSelected ? .sky : .white,
                                       foreground: isSelected ? .white : Theme.ink,
                                       cornerRadius: 18, depth: 4))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct DailyLimitPicker: View {
    @Binding var selection: Int

    var body: some View {
        Picker("Günlük sınır", selection: $selection) {
            ForEach([15, 30, 45, 60, 90, 120], id: \.self) { Text("\($0) dakika").tag($0) }
            Text("Sınırsız").tag(0)
        }
    }
}

struct PrivacyPromise: Identifiable {
    let symbol: String
    let text: String
    var id: String { text }

    static let all: [PrivacyPromise] = [
        .init(symbol: "wifi.slash", text: "İnternet kullanmaz, tamamen çevrimdışı"),
        .init(symbol: "eye.slash.fill", text: "Veri toplamaz, takip etmez"),
        .init(symbol: "nosign", text: "Reklam yok"),
        .init(symbol: "cart.badge.minus", text: "Uygulama içi satın alma yok"),
        .init(symbol: "person.crop.circle.badge.xmark", text: "Hesap veya e-posta istemez, takma ad cihazda kalır"),
        .init(symbol: "iphone", text: "İlerleme sadece bu cihazda kalır"),
        .init(symbol: "link", text: "Dış bağlantı, sohbet, paylaşım yok"),
    ]
}

/// Ebeveyn panelindeki form için gizlilik satırları.
struct PrivacyPromises: View {
    var body: some View {
        ForEach(PrivacyPromise.all) { promise in
            Label {
                Text(promise.text)
            } icon: {
                Image(systemName: promise.symbol).foregroundStyle(Tint.mint.color)
            }
        }
    }
}
