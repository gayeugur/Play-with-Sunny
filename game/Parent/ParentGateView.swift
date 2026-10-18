import SwiftUI
import LocalAuthentication

/// Ebeveyn kapısı + panel tek bir sayfada.
struct ParentFlowView: View {
    @Environment(AppState.self) private var state
    @State private var unlocked = false

    var body: some View {
        Group {
            if unlocked {
                ParentPanelView()
            } else {
                ParentGateView { withAnimation { unlocked = true } }
            }
        }
        .onChange(of: unlocked) { _, isUnlocked in
            state.isParentMode = isUnlocked
        }
        .onDisappear { state.isParentMode = false }
    }
}

/// Önce cihaz sahibinin kimliğini (Face ID, Touch ID ya da cihaz şifresi) ister.
/// Cihazda şifre yoksa yedek olarak yazıyla sorulmuş bir çarpma sorusu gösterir.
/// Soru bilerek sesli okunmaz.
struct ParentGateView: View {
    var onSuccess: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var canUseDeviceAuth = false
    @State private var biometry: LABiometryType = .none
    @State private var authFailed = false

    @State private var a = 0
    @State private var b = 0
    @State private var input = ""
    @State private var shakes: CGFloat = 0
    @State private var wrongAttempts = 0
    @State private var isLocked = false

    private static let tens = [12: "on iki", 13: "on üç", 14: "on dört", 15: "on beş", 16: "on altı",
                               17: "on yedi", 18: "on sekiz", 19: "on dokuz"]
    private static let ones = [3: "üç", 4: "dört", 5: "beş", 6: "altı", 7: "yedi", 8: "sekiz", 9: "dokuz"]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(ChunkyButtonStyle(tint: .white, foreground: Theme.ink, cornerRadius: 22, depth: 4))
                .accessibilityLabel("Vazgeç")
                Spacer()
            }
            .padding(.bottom, 8)

            Image(systemName: "lock.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 68, height: 68)
                .background(Circle().fill(Tint.sky.color))
                .background(Circle().fill(Tint.sky.shade).offset(y: 4))
                .padding(.bottom, 16)

            Text("Ebeveyn Kontrolü")
                .font(.kid(26, .heavy))
                .foregroundStyle(Theme.ink)

            if canUseDeviceAuth {
                deviceAuth
            } else if isLocked {
                Text("Çok fazla hatalı deneme.\nLütfen 30 saniye sonra tekrar deneyin.")
                    .font(.kid(17, .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.inkSoft)
                    .frame(maxHeight: .infinity)
            } else {
                mathFallback
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            newQuestion()
            let context = LAContext()
            var error: NSError?
            canUseDeviceAuth = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
            // Donanım olsa bile kayıtlı yüz/parmak izi yoksa sadece cihaz şifresi kullanılır.
            biometry = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
                ? context.biometryType : .none
            if canUseDeviceAuth { authenticate() }
        }
    }

    // MARK: Cihaz kimliği

    private var biometryName: String {
        switch biometry {
        case .faceID: "Face ID"
        case .touchID: "Touch ID"
        case .opticID: "Optic ID"
        default: "cihaz şifresi"
        }
    }

    private var biometrySymbol: String {
        switch biometry {
        case .faceID: "faceid"
        case .touchID: "touchid"
        case .opticID: "opticid"
        default: "key.fill"
        }
    }

    private var deviceAuth: some View {
        VStack(spacing: 20) {
            Text("Devam etmek için \(biometryName) ile kimliğinizi doğrulayın.")
                .font(.kid(17, .semibold))
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
                .padding(.top, 10)

            if authFailed {
                Text("Doğrulama yapılamadı. Tekrar deneyin.")
                    .font(.kid(15, .bold))
                    .foregroundStyle(Tint.coral.color)
            }

            Button(action: authenticate) {
                Label("\(biometryName) ile aç", systemImage: biometrySymbol)
                    .font(.kid(20, .heavy))
                    .padding(.horizontal, 28)
                    .frame(height: 62)
            }
            .buttonStyle(ChunkyButtonStyle(tint: .sky))
            .padding(.top, 12)
        }
    }

    private func authenticate() {
        let context = LAContext()
        context.localizedCancelTitle = "Vazgeç"
        Task {
            do {
                if try await context.evaluatePolicy(.deviceOwnerAuthentication,
                                                    localizedReason: "Ebeveyn paneline girmek için") {
                    onSuccess()
                }
            } catch {
                authFailed = true
            }
        }
    }

    // MARK: Yedek: çarpma sorusu

    private var mathFallback: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("Devam etmek için cevaplayın")
                    .font(.kid(16, .semibold))
                    .foregroundStyle(Theme.inkSoft)
                Text("\(Self.tens[a] ?? "") ile \(Self.ones[b] ?? "") çarpımı kaçtır?")
                    .font(.kid(20, .heavy))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 10)

            Text(input.isEmpty ? " " : input)
                .font(.kid(40, .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .frame(width: 170, height: 68)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.cardShade, lineWidth: 2))
                .modifier(Shake(shakes: shakes))
                .padding(.vertical, 18)

            keypad

            Label("Daha güvenli giriş için cihazınıza bir şifre koyun.", systemImage: "info.circle")
                .font(.kid(13, .semibold))
                .foregroundStyle(Theme.inkSoft)
                .padding(.top, 14)
        }
    }

    private var keypad: some View {
        let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "✓"]
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(88), spacing: 14), count: 3), spacing: 10) {
            ForEach(keys, id: \.self) { key in
                Button { press(key) } label: {
                    Group {
                        switch key {
                        case "⌫": Image(systemName: "delete.left.fill").font(.system(size: 22, weight: .bold))
                        case "✓": Image(systemName: "checkmark").font(.system(size: 24, weight: .heavy))
                        default: Text(key).font(.kid(28, .heavy))
                        }
                    }
                    .frame(width: 88, height: 56)
                }
                .buttonStyle(ChunkyButtonStyle(tint: key == "✓" ? .grass : .white,
                                               foreground: key == "✓" ? .white : Theme.ink,
                                               cornerRadius: 18, depth: 4))
            }
        }
    }

    private func press(_ key: String) {
        switch key {
        case "⌫":
            if !input.isEmpty { input.removeLast() }
        case "✓":
            submit()
        default:
            if input.count < 3 { input.append(key) }
        }
    }

    private func submit() {
        if Int(input) == a * b {
            onSuccess()
            return
        }
        withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        wrongAttempts += 1
        newQuestion()
        if wrongAttempts >= 3 {
            isLocked = true
            Task {
                try? await Task.sleep(for: .seconds(30))
                wrongAttempts = 0
                isLocked = false
            }
        }
    }

    private func newQuestion() {
        a = Int.random(in: 12...19)
        b = Int.random(in: 3...9)
        input = ""
    }
}
