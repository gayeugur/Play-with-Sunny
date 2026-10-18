import SwiftUI
import Observation

@Observable
final class AppState {
    var data: StoredData {
        didSet { persist() }
    }

    /// Ebeveyn paneli açıkken süre işlemez.
    var isParentMode = false
    var currentGame: GameKind?
    /// Her saniye güncellenir; uyku saati kontrolü için.
    private(set) var now = Date()
    /// Süre oyun ortasında dolarsa çocuk mevcut turu bitirebilsin diye verilen ek süre.
    private(set) var lastRoundEnds: Date?

    /// Bu oturumda "Kim oynuyor?" seçimi yapıldı mı (birden fazla çocuk varsa).
    var hasPickedProfile = false

    private static let storageKey = "kidsapp.data.v1"

    // MARK: Çocuk profilleri

    /// Şu an oynayan çocuk. Tüm ilerleme, yıldız ve süre bu profile yazılır.
    var child: ChildProfile {
        get {
            data.profiles.first { $0.id == data.activeProfileID } ?? data.profiles.first ?? ChildProfile()
        }
        set {
            if let index = data.profiles.firstIndex(where: { $0.id == newValue.id }) {
                data.profiles[index] = newValue
            } else {
                data.profiles.append(newValue)
                data.activeProfileID = newValue.id
            }
        }
    }

    var needsProfilePicker: Bool { data.profiles.count > 1 && !hasPickedProfile }

    func selectProfile(_ id: UUID) {
        currentGame = nil
        lastRoundEnds = nil
        data.activeProfileID = id
        hasPickedProfile = true
    }

    @discardableResult
    func addProfile(nickname: String, avatar: String, ageGroup: AgeGroup) -> ChildProfile {
        var profile = ChildProfile()
        profile.nickname = nickname
        profile.avatar = avatar
        profile.ageGroup = ageGroup
        profile.adventureDay = data.dayKey
        data.profiles.append(profile)
        if data.activeProfileID == nil { data.activeProfileID = profile.id }
        return profile
    }

    func updateProfile(_ id: UUID, nickname: String, avatar: String, ageGroup: AgeGroup) {
        guard let index = data.profiles.firstIndex(where: { $0.id == id }) else { return }
        data.profiles[index].nickname = nickname
        data.profiles[index].avatar = avatar
        data.profiles[index].ageGroup = ageGroup
    }

    func deleteProfile(_ id: UUID) {
        guard data.profiles.count > 1 else { return }
        data.profiles.removeAll { $0.id == id }
        if data.activeProfileID == id { data.activeProfileID = data.profiles.first?.id }
    }

    init() {
        let raw = UserDefaults.standard.data(forKey: Self.storageKey)
        if let raw, let decoded = try? JSONDecoder().decode(StoredData.self, from: raw) {
            data = decoded
        } else {
            if let raw {
                // Okunamayan veriyi silmek yerine sakla; bir sonraki sürümde kurtarılabilir.
                UserDefaults.standard.set(raw, forKey: Self.storageKey + ".backup")
            }
            data = StoredData()
        }
        Speaker.shared.enabled = data.soundEnabled
        rollDayIfNeeded()
    }

    // MARK: Süre

    var limitSeconds: Int? {
        data.dailyLimitMinutes > 0 ? (data.dailyLimitMinutes + child.bonusMinutesToday) * 60 : nil
    }

    var remainingSeconds: Int? {
        limitSeconds.map { max(0, $0 - child.secondsToday) }
    }

    var isTimeUp: Bool { remainingSeconds == 0 }

    var isBedtime: Bool {
        guard data.bedtimeEnabled else { return false }
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let minute = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        let start = data.bedtimeStart, end = data.bedtimeEnd
        return start <= end ? (minute >= start && minute < end) : (minute >= start || minute < end)
    }

    /// Süre doldu ama çocuk oyunun içindeki son turu bitiriyor.
    var isLastRound: Bool {
        guard let end = lastRoundEnds, currentGame != nil else { return false }
        return now < end
    }

    /// Süre doldu (ve son tur bitti) ya da uyku saati: oyunlar kapalı.
    var isLocked: Bool { isBedtime || (isTimeUp && !isLastRound) }

    var visibleGames: [GameKind] {
        GameKind.allCases.filter { $0.isSuitable(for: child.ageGroup) && !data.disabledGames.contains($0) }
    }

    func tick() {
        now = .now
        rollDayIfNeeded()
        if !isTimeUp { lastRoundEnds = nil }
        // Süre sadece bir oyunun içindeyken işler; ana ekranda beklemek süreden yemez.
        guard data.hasCompletedSetup, !isParentMode, !isLocked, let game = currentGame else { return }
        child.secondsToday += 1
        child.history[data.dayKey] = child.secondsToday
        child.gameSecondsToday[game.rawValue, default: 0] += 1
        if remainingSeconds == 120 {
            Speaker.shared.say("İki dakikan kaldı. Oyununu bitirmeye hazırlan.")
        }
        // Oyun ortasında aniden kesmek yerine en fazla 90 saniyelik bir son tur.
        if remainingSeconds == 0, lastRoundEnds == nil {
            lastRoundEnds = now.addingTimeInterval(90)
            Speaker.shared.say("Süren doldu. Bu son tur, bitirince dinlenme zamanı!")
        }
    }

    func recordPlay(_ game: GameKind) {
        child.totalPlays[game.rawValue, default: 0] += 1
    }

    func addBonusMinutes(_ minutes: Int) {
        child.bonusMinutesToday += minutes
    }

    // MARK: Yıldızlar ve koleksiyon

    var nextAccessory: Accessory? {
        Accessory.all.first { $0.stars > child.totalStars }
    }

    /// Bir sonraki hediyeye ilerleme (0...1).
    var nextAccessoryProgress: Double {
        guard let next = nextAccessory else { return 1 }
        let previous = Accessory.all.last { $0.stars <= child.totalStars }?.stars ?? 0
        return Double(child.totalStars - previous) / Double(max(next.stars - previous, 1))
    }

    var equippedAccessories: [Accessory] {
        child.equipped.values.compactMap(Accessory.with(id:))
    }

    func isUnlocked(_ accessory: Accessory) -> Bool {
        accessory.stars <= child.totalStars
    }

    func isEquipped(_ accessory: Accessory) -> Bool {
        child.equipped[accessory.slot.rawValue] == accessory.id
    }

    /// Yıldız ekler; bu sayede yeni açılan aksesuarları döndürür.
    @discardableResult
    func addStars(_ count: Int) -> [Accessory] {
        let old = child.totalStars
        child.totalStars += count
        let unlocked = Accessory.all.filter { $0.stars > old && $0.stars <= child.totalStars }
        child.newItems.formUnion(unlocked.map(\.id))
        return unlocked
    }

    func toggleEquip(_ accessory: Accessory) {
        guard isUnlocked(accessory) else { return }
        let slot = accessory.slot.rawValue
        if child.equipped[slot] == accessory.id {
            child.equipped[slot] = nil
        } else {
            child.equipped[slot] = accessory.id
        }
    }

    func markCollectionSeen() {
        if !child.newItems.isEmpty { child.newItems = [] }
    }

    // MARK: Günün macerası

    var todayTheme: AdventureTheme { AdventureTheme.forDay(now) }

    /// Bugünün 3 oyunu: her çocuk için her gün farklı ama gün içinde sabit.
    var todayAdventureSteps: [GameKind] {
        var rng = SeededRandom(seed: data.dayKey + child.id.uuidString)
        let pool = visibleGames.filter { $0 != .drawing }
        return Array(pool.shuffled(using: &rng).prefix(3))
    }

    var adventureDone: Int {
        child.adventureDay == data.dayKey ? child.adventureDone : 0
    }

    var isAdventureComplete: Bool {
        let steps = todayAdventureSteps
        return !steps.isEmpty && adventureDone >= steps.count
    }

    /// Bir adımı tamamlar. Macera bittiyse 5 bonus yıldız verir ve açılan hediyeleri döndürür.
    @discardableResult
    func completeAdventureStep() -> [Accessory] {
        var profile = child
        if profile.adventureDay != data.dayKey {
            profile.adventureDay = data.dayKey
            profile.adventureDone = 0
        }
        profile.adventureDone += 1
        child = profile
        return isAdventureComplete ? addStars(5) : []
    }

    // MARK: Ekransız öneriler

    /// Haftanın odak becerisi: en çok zorlandığı (en az 5 cevap), yoksa en çok oynadığı oyun.
    var weeklySuggestion: ActivitySuggestion? {
        let name = child.displayName
        let measured = GameKind.allCases.compactMap { game -> (GameKind, Double)? in
            guard let p = child.progress[game.rawValue], p.recent.count >= 5, let acc = p.accuracy else { return nil }
            return (game, acc)
        }
        let focus: GameKind
        let reason: String
        if let weakest = measured.min(by: { $0.1 < $1.1 }), weakest.1 < 0.6 {
            focus = weakest.0
            reason = "\(name) bu aralar \(focus.skill.lowercased(with: Locale(identifier: "tr_TR"))) konusunda biraz zorlanıyor. Ekran dışında da şunları deneyebilirsiniz:"
        } else if let favorite = GameKind.allCases.max(by: {
            (child.totalPlays[$0.rawValue] ?? 0) < (child.totalPlays[$1.rawValue] ?? 0)
        }), (child.totalPlays[favorite.rawValue] ?? 0) > 0 {
            focus = favorite
            reason = "\(name) en çok \(focus.title) oynuyor. Bu ilgiyi ekran dışına taşımak için:"
        } else {
            return nil
        }
        // Her hafta farklı iki öneri.
        let week = Calendar.current.component(.weekOfYear, from: now)
        let tips = focus.activityTips
        let picked = (0..<min(2, tips.count)).map { tips[(week + $0) % tips.count] }
        return ActivitySuggestion(game: focus, reason: reason, tips: picked)
    }

    // MARK: Seviyeler

    enum LevelChange {
        case up(Int)
        case down(Int)
    }

    func level(for game: GameKind) -> Int {
        child.progress[game.rawValue]?.level ?? game.startLevel(for: child.ageGroup)
    }

    func progress(for game: GameKind) -> GameProgress? {
        child.progress[game.rawValue]
    }

    /// Cevabı kaydeder. Art arda doğrular seviye atlatır, art arda üç hata seviyeyi düşürür.
    @discardableResult
    func recordAnswer(_ game: GameKind, correct: Bool) -> LevelChange? {
        var p = child.progress[game.rawValue] ?? GameProgress(level: game.startLevel(for: child.ageGroup))
        p.totalAttempts += 1
        p.recent.append(correct)
        if p.recent.count > 20 { p.recent.removeFirst(p.recent.count - 20) }

        var change: LevelChange?
        if correct {
            // Son turdaysa tur bitti: kutlamaya fırsat verip kapat.
            if let end = lastRoundEnds, now < end {
                lastRoundEnds = now.addingTimeInterval(2.5)
            }
            p.totalCorrect += 1
            p.streak += 1
            p.misses = 0
            child.correctByDay[data.dayKey, default: 0] += 1
            if p.streak >= game.levelUpStreak, p.level < game.maxLevel {
                p.level += 1
                p.streak = 0
                change = .up(p.level)
            }
        } else {
            p.streak = 0
            p.misses += 1
            if p.misses >= 3, p.level > 1 {
                p.level -= 1
                p.misses = 0
                change = .down(p.level)
            }
        }
        child.progress[game.rawValue] = p
        return change
    }

    var correctToday: Int { child.correctByDay[data.dayKey] ?? 0 }

    var correctThisWeek: Int {
        (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) }
            .map { child.correctByDay[Self.dayKey(for: $0)] ?? 0 }
            .reduce(0, +)
    }

    /// Seçili çocuğun kullanım ve ilerleme verilerini sıfırlar; adı, avatarı ve yaşı kalır.
    func resetAllData() {
        var fresh = ChildProfile()
        fresh.id = child.id
        fresh.nickname = child.nickname
        fresh.avatar = child.avatar
        fresh.ageGroup = child.ageGroup
        child = fresh
    }

    var lastSevenDays: [DayUsage] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "EEE"
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: .now) else { return nil }
            let key = Self.dayKey(for: date)
            return DayUsage(id: key, label: formatter.string(from: date), minutes: Double(child.history[key] ?? 0) / 60)
        }
    }

    // MARK: Yardımcılar

    static func dayKey(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private func rollDayIfNeeded() {
        let today = Self.dayKey(for: .now)
        guard data.dayKey != today else { return }
        // Sadece son 14 günü tut.
        let keep = Set((0..<14).compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) }.map { Self.dayKey(for: $0) })
        var updated = data
        updated.dayKey = today
        for i in updated.profiles.indices {
            updated.profiles[i].secondsToday = 0
            updated.profiles[i].bonusMinutesToday = 0
            updated.profiles[i].gameSecondsToday = [:]
            updated.profiles[i].history = updated.profiles[i].history.filter { keep.contains($0.key) }
            updated.profiles[i].correctByDay = updated.profiles[i].correctByDay.filter { keep.contains($0.key) }
        }
        data = updated
        lastRoundEnds = nil
    }

    private func persist() {
        Speaker.shared.enabled = data.soundEnabled
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: Self.storageKey)
        }
    }
}

func formatDuration(_ seconds: Int) -> String {
    if seconds < 60 { return "\(seconds) sn" }
    let minutes = seconds / 60
    if minutes < 60 { return "\(minutes) dk" }
    return "\(minutes / 60) sa \(minutes % 60) dk"
}
