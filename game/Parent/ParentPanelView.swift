import SwiftUI
import Charts

struct ParentPanelView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false
    @State private var editing: ChildFormTarget?

    var body: some View {
        @Bindable var state = state

        NavigationStack {
            Form {
                childrenSection

                if let suggestion = state.weeklySuggestion {
                    suggestionSection(suggestion)
                }

                todaySection

                learningSection

                Section("Son 7 gün") {
                    Chart(state.lastSevenDays) { day in
                        BarMark(x: .value("Gün", day.label), y: .value("Dakika", day.minutes))
                            .foregroundStyle(Tint.sky.color)
                            .cornerRadius(6)
                    }
                    .chartYAxisLabel("dakika")
                    .frame(height: 160)
                    .padding(.vertical, 6)
                }

                Section {
                    DailyLimitPicker(selection: $state.data.dailyLimitMinutes)
                    if state.data.dailyLimitMinutes > 0 {
                        Button("Bugün için +15 dakika ekle", systemImage: "plus.circle") {
                            state.addBonusMinutes(15)
                        }
                        if state.child.bonusMinutesToday > 0 {
                            LabeledContent("Bugün eklenen", value: "\(state.child.bonusMinutesToday) dk")
                        }
                    }
                } header: {
                    Text("Süre sınırı")
                } footer: {
                    Text("Süre sadece çocuğunuz bir oyunun içindeyken azalır; ana ekranda ya da ebeveyn panelindeyken işlemez. Sınır her gece sıfırlanır.")
                }

                Section {
                    Picker("Yaş grubu", selection: $state.child.ageGroup) {
                        ForEach(AgeGroup.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Yaş grubu · \(state.child.displayName)")
                } footer: {
                    Text("Görünen oyunlar ve zorluk seviyesi yaş grubuna göre değişir.")
                }

                Section("Oyunlar") {
                    ForEach(GameKind.allCases) { game in
                        gameToggle(game)
                    }
                }

                Section {
                    Toggle("Uyku saati", isOn: $state.data.bedtimeEnabled)
                        .tint(Tint.grass.color)
                    if state.data.bedtimeEnabled {
                        DatePicker("Başlangıç", selection: timeBinding(\.bedtimeStart), displayedComponents: .hourAndMinute)
                        DatePicker("Bitiş", selection: timeBinding(\.bedtimeEnd), displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Uyku saati")
                } footer: {
                    Text("Bu saatler arasında oyunlar kapalıdır ve çocuğunuz \"Uyku vakti\" ekranını görür.")
                }

                Section("Ses") {
                    Toggle("Sesli yönergeler ve tebrikler", isOn: $state.data.soundEnabled)
                }

                Section {
                    PrivacyPromises()
                } header: {
                    Text("Gizlilik sözümüz")
                } footer: {
                    Text("Bu uygulamada ağ bağlantısı yapan hiçbir kod veya üçüncü taraf kütüphane bulunmaz.")
                }

                Section {
                    Button("Kullanım ve ilerleme verilerini sıfırla", role: .destructive) { confirmReset = true }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Tint.sky.color)
            .navigationTitle("Ebeveyn Paneli")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
                }
            }
            .sheet(item: $editing) { target in
                ChildFormSheet(target: target)
            }
            .confirmationDialog("Bu cihazdaki tüm kullanım geçmişi silinsin mi?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Sıfırla", role: .destructive) { state.resetAllData() }
            }
        }
    }

    private var todaySection: some View {
        Section("Bugün · \(state.child.displayName)") {
            LabeledContent("Oynanan süre", value: formatDuration(state.child.secondsToday))
            if let limit = state.limitSeconds, let remaining = state.remainingSeconds {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: Double(min(state.child.secondsToday, limit)), total: Double(max(limit, 1)))
                        .tint(remaining == 0 ? Tint.coral.color : Tint.sky.color)
                    Text(remaining == 0 ? "Günlük süre doldu" : "Kalan: \(formatDuration(remaining))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            let played = GameKind.allCases.filter { (state.child.gameSecondsToday[$0.rawValue] ?? 0) > 0 }
            if played.isEmpty {
                Text("Bugün henüz oyun oynanmadı.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(played) { game in
                    LabeledContent {
                        Text(formatDuration(state.child.gameSecondsToday[game.rawValue] ?? 0))
                    } label: {
                        HStack(spacing: 10) {
                            GameIcon(game: game, size: 28)
                            Text(game.title)
                        }
                    }
                }
            }
        }
    }

    private var childrenSection: some View {
        Section {
            ForEach(state.data.profiles) { profile in
                HStack(spacing: 12) {
                    Button {
                        state.selectProfile(profile.id)
                    } label: {
                        HStack(spacing: 12) {
                            Text(profile.avatar)
                                .font(.system(size: 30))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(profile.displayName)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Theme.ink)
                                Text("\(profile.ageGroup.title) · \(profile.totalStars) yıldız")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if profile.id == state.child.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(Tint.sky.color)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        editing = .edit(profile.id)
                    } label: {
                        Image(systemName: "pencil.circle")
                            .font(.title3)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("\(profile.displayName) düzenle")
                }
            }
            if state.data.profiles.count < 4 {
                Button("Çocuk ekle", systemImage: "plus.circle.fill") {
                    editing = .new
                }
            }
        } header: {
            Text("Çocuklar")
        } footer: {
            Text("Aşağıdaki rapor, süre ve yaş ayarları seçili çocuk içindir. Her çocuğun günlük süresi ayrı işler.")
        }
    }

    private func suggestionSection(_ suggestion: ActivitySuggestion) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "figure.and.child.holdinghands")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Tint.grass.color))
                    Text("Bu haftanın ekransız önerisi")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                }
                Text(suggestion.reason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(suggestion.tips, id: \.self) { tip in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(suggestion.game.tint.color)
                            .frame(width: 8, height: 8)
                            .padding(.top, 6)
                        Text(tip)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.vertical, 6)
        } footer: {
            Text("Öneriler çocuğunuzun cevaplarına göre her hafta değişir.")
        }
    }

    private var learningSection: some View {
        Section {
            HStack(spacing: 12) {
                statTile(value: state.correctToday, label: "Bugün doğru")
                statTile(value: state.correctThisWeek, label: "Bu hafta doğru")
            }
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))

            let played = GameKind.allCases.filter { (state.progress(for: $0)?.totalAttempts ?? 0) > 0 }
            if played.isEmpty {
                Text("Çocuğunuz oynadıkça hangi becerilerde ilerlediğini burada göreceksiniz.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(played) { game in
                    if let progress = state.progress(for: game) {
                        NavigationLink {
                            SkillDetailView(game: game, progress: progress, childName: state.child.displayName)
                        } label: {
                            SkillRow(game: game, progress: progress)
                        }
                    }
                }
            }
        } header: {
            Text("Öğrenme durumu")
        } footer: {
            Text("Kazanımlar MEB okul öncesi ve ilkokul programlarındaki hedeflere göre hazırlanmıştır; resmî bir değerlendirme değildir. Zorluk cevaplara göre kendiliğinden ayarlanır; seviye düşüşü çocuğa gösterilmez.")
        }
    }

    private func statTile(value: Int, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.kid(28, .heavy))
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
            Text(label)
                .font(.kid(13, .semibold))
                .foregroundStyle(Theme.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.background))
    }

    /// Gece yarısından itibaren dakika olarak saklanan saati DatePicker'a bağlar.
    private func timeBinding(_ keyPath: WritableKeyPath<StoredData, Int>) -> Binding<Date> {
        Binding(
            get: {
                let minutes = state.data[keyPath: keyPath]
                return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                state.data[keyPath: keyPath] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }

    private func gameToggle(_ game: GameKind) -> some View {
        let suitable = game.isSuitable(for: state.child.ageGroup)
        let binding = Binding(
            get: { !state.data.disabledGames.contains(game) },
            set: { isOn in
                if isOn { state.data.disabledGames.remove(game) } else { state.data.disabledGames.insert(game) }
            }
        )
        return Toggle(isOn: binding) {
            HStack(spacing: 12) {
                GameIcon(game: game, size: 36)
                    .opacity(suitable ? 1 : 0.4)
                VStack(alignment: .leading, spacing: 2) {
                Text(game.title)
                Text(suitable ? "\(game.skill) · \(game.ageText)" : "\(game.ageText) · bu yaş grubunda gizli")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .tint(Tint.grass.color)
        .disabled(!suitable)
    }
}

/// Bir oyundaki beceri durumu: seviye, son cevaplardaki başarı ve gidişat.
private struct SkillRow: View {
    let game: GameKind
    let progress: GameProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                GameIcon(game: game, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.skill)
                        .font(.body.weight(.semibold))
                        .lineLimit(1)
                    Text("\(game.title) · Seviye \(progress.level)/\(game.maxLevel) · \(progress.totalCorrect) doğru")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 8)
                if let accuracy = progress.accuracy {
                    Text("%\(Int((accuracy * 100).rounded()))")
                        .font(.kid(20, .heavy))
                        .foregroundStyle(Theme.ink)
                }
            }
            HStack(spacing: 10) {
                if let accuracy = progress.accuracy {
                    ChunkyProgress(value: accuracy, tint: accuracy >= 0.7 ? .grass : (accuracy >= 0.4 ? .orange : .coral))
                }
                trendLabel
            }
            .padding(.leading, 48)
            let outcome = game.outcome(level: progress.level)
            VStack(alignment: .leading, spacing: 2) {
                Text("Şu an: \(outcome.text)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(outcome.stage)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(game.tint.shade)
            }
            .padding(.leading, 48)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var trendLabel: some View {
        switch progress.trend {
        case 1:
            Label("Gelişiyor", systemImage: "arrow.up.right")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Tint.grass.shade)
        case -1:
            Label("Zorlanıyor", systemImage: "arrow.down.right")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Tint.orange.shade)
        case 0:
            Label("Dengeli", systemImage: "arrow.right")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(.secondary)
        default:
            EmptyView()
        }
    }
}

enum ChildFormTarget: Identifiable {
    case new
    case edit(UUID)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let id): id.uuidString
        }
    }
}

/// Çocuk ekleme / düzenleme sayfası.
private struct ChildFormSheet: View {
    let target: ChildFormTarget
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @State private var nickname = ""
    @State private var avatar = "🐼"
    @State private var ageGroup: AgeGroup = .middle
    @State private var confirmDelete = false

    private var editingID: UUID? {
        if case .edit(let id) = target { return id }
        return nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ChildEditor(nickname: $nickname, avatar: $avatar, ageGroup: $ageGroup)
                    if editingID != nil && state.data.profiles.count > 1 {
                        Button("Bu çocuğu sil", role: .destructive) { confirmDelete = true }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                    }
                }
                .padding(20)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(editingID == nil ? "Çocuk ekle" : "Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        if let id = editingID {
                            state.updateProfile(id, nickname: nickname, avatar: avatar, ageGroup: ageGroup)
                        } else {
                            let profile = state.addProfile(nickname: nickname, avatar: avatar, ageGroup: ageGroup)
                            state.selectProfile(profile.id)
                        }
                        dismiss()
                    }
                }
            }
            .confirmationDialog("Bu çocuğun tüm ilerlemesi ve yıldızları silinsin mi?", isPresented: $confirmDelete,
                                titleVisibility: .visible) {
                Button("Sil", role: .destructive) {
                    if let id = editingID { state.deleteProfile(id) }
                    dismiss()
                }
            }
        }
        .onAppear {
            if let id = editingID, let profile = state.data.profiles.first(where: { $0.id == id }) {
                nickname = profile.nickname
                avatar = profile.avatar
                ageGroup = profile.ageGroup
            } else {
                let used = Set(state.data.profiles.map(\.avatar))
                avatar = Avatars.all.first { !used.contains($0.emoji) }?.emoji ?? "🐼"
            }
        }
    }
}

/// Bir becerideki tüm kazanımlar: tamamlanan, çalışılan ve sıradakiler.
private struct SkillDetailView: View {
    let game: GameKind
    let progress: GameProgress
    let childName: String

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    GameIcon(game: game, size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(game.skill)
                            .font(.title3.weight(.bold))
                        Text("\(childName) · Seviye \(progress.level)/\(game.maxLevel)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                if let accuracy = progress.accuracy {
                    LabeledContent("Son cevaplarda başarı", value: "%\(Int((accuracy * 100).rounded()))")
                }
                LabeledContent("Toplam doğru", value: "\(progress.totalCorrect)")
            }

            Section("Kazanımlar") {
                ForEach(Array(game.outcomes.enumerated()), id: \.offset) { index, outcome in
                    let level = index + 1
                    HStack(alignment: .top, spacing: 12) {
                        statusIcon(level: level)
                            .font(.title3)
                            .frame(width: 26)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(outcome.text)
                                .font(.body.weight(level == progress.level ? .semibold : .regular))
                                .foregroundStyle(level > progress.level ? .secondary : .primary)
                            Text("\(outcome.stage) · \(statusText(level: level))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            Section {
                ForEach(game.activityTips, id: \.self) { tip in
                    Label {
                        Text(tip)
                    } icon: {
                        Image(systemName: "figure.and.child.holdinghands")
                            .foregroundStyle(game.tint.color)
                    }
                }
            } header: {
                Text("Ekransız etkinlikler")
            } footer: {
                Text("Günlük hayatta birkaç dakikalık bu oyunlar, uygulamadaki öğrenmeyi pekiştirir.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func statusIcon(level: Int) -> some View {
        if level < progress.level {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Tint.grass.color)
        } else if level == progress.level {
            Image(systemName: "circle.lefthalf.filled").foregroundStyle(Tint.sky.color)
        } else {
            Image(systemName: "circle").foregroundStyle(.tertiary)
        }
    }

    private func statusText(level: Int) -> String {
        if level < progress.level { return "Tamamlandı" }
        if level == progress.level { return "Şu an çalışıyor" }
        return "Sırada"
    }
}
