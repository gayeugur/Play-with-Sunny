import SwiftUI

struct TimeUpView: View {
    var isBedtime = false
    var onParentTap: () -> Void
    @State private var float = false

    private static let night = Color(hex: 0x1E2650)
    private static let moon = Color(hex: 0xFFE08A)

    /// Sabit yıldız konumları (her açılışta aynı).
    private static let stars: [(x: CGFloat, y: CGFloat, size: CGFloat)] = (0..<28).map { i in
        let a = Double(i) * 137.508
        return (CGFloat((sin(a) + 1) / 2), CGFloat((cos(a * 1.7) + 1) / 2 * 0.6), CGFloat(2 + i % 4))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Self.night, Color(hex: 0x3A3F8F)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            GeometryReader { geo in
                ForEach(Self.stars.indices, id: \.self) { i in
                    let star = Self.stars[i]
                    Circle()
                        .fill(.white.opacity(0.75))
                        .frame(width: star.size, height: star.size)
                        .position(x: star.x * geo.size.width, y: star.y * geo.size.height)
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                Circle()
                    .fill(Self.moon)
                    .frame(width: 140, height: 140)
                    .mask {
                        ZStack {
                            Circle()
                            Circle()
                                .frame(width: 118, height: 118)
                                .offset(x: 46, y: -34)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    }
                    .shadow(color: Self.moon.opacity(0.5), radius: 30)
                    .offset(y: float ? -8 : 8)
                    .animation(.easeInOut(duration: 2.4).repeatForever(), value: float)
                    .padding(.bottom, 12)

                Text(isBedtime ? "Uyku vakti!" : "Bugünlük oyun\nzamanı bitti!")
                    .font(.kid(34, .heavy))
                    .multilineTextAlignment(.center)

                Text(isBedtime
                     ? "Oyunlar da uyudu. Yarın yine birlikte oynarız. Tatlı rüyalar!"
                     : "Harika oynadın. Şimdi biraz dinlen, oyuncaklarınla oyna ya da bir kitap oku.")
                    .font(.kid(19, .semibold))
                    .multilineTextAlignment(.center)
                    .opacity(0.8)
                    .padding(.horizontal, 12)

                Spacer()

                Button(action: onParentTap) {
                    Label("Ebeveyn", systemImage: "lock.fill")
                        .font(.kid(15, .bold))
                        .padding(.horizontal, 18)
                        .frame(height: 40)
                        .background(Capsule().fill(.white.opacity(0.14)))
                }
                .buttonStyle(.plain)
                .padding(.bottom, 8)
            }
            .foregroundStyle(.white)
            .padding(32)
        }
        .onAppear {
            float = true
            Speaker.shared.say(isBedtime ? "Uyku vakti. Tatlı rüyalar!" : "Bugünlük oyun zamanı bitti. Harika oynadın!")
        }
    }
}
