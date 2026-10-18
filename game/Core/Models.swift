import SwiftUI

nonisolated enum AgeGroup: String, CaseIterable, Identifiable, Codable {
    case small, middle, big

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: "3–5 yaş"
        case .middle: "6–8 yaş"
        case .big: "9–12 yaş"
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .small: 3...5
        case .middle: 6...8
        case .big: 9...12
        }
    }
}

nonisolated enum GameKind: String, CaseIterable, Identifiable, Codable, Hashable {
    case colors, counting, memory, patterns, math, words, drawing, puzzle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .colors: "Renkler"
        case .counting: "Sayalım"
        case .memory: "Hafıza Kartları"
        case .patterns: "Sıradaki Ne?"
        case .math: "Matematik"
        case .words: "Kelime Kur"
        case .drawing: "Resim Yap"
        case .puzzle: "Kaydır Bul"
        }
    }

    var symbol: String {
        switch self {
        case .colors: "paintpalette.fill"
        case .counting: "textformat.123"
        case .memory: "square.grid.2x2.fill"
        case .patterns: "puzzlepiece.fill"
        case .math: "plus.forwardslash.minus"
        case .words: "textformat.abc"
        case .drawing: "paintbrush.pointed.fill"
        case .puzzle: "square.grid.3x3.fill"
        }
    }

    /// Ebeveyn panelinde gösterilen kazanım.
    var skill: String {
        switch self {
        case .colors: "Renk tanıma"
        case .counting: "Sayı sayma"
        case .memory: "Hafıza ve dikkat"
        case .patterns: "Örüntü ve mantık"
        case .math: "Dört işlem"
        case .words: "Okuma ve heceleme"
        case .drawing: "Yaratıcılık"
        case .puzzle: "Problem çözme"
        }
    }

    var ages: ClosedRange<Int> {
        switch self {
        case .colors: 3...5
        case .counting: 3...6
        case .memory: 3...12
        case .patterns: 4...12
        case .math: 6...12
        case .words: 6...10
        case .drawing: 3...12
        case .puzzle: 7...12
        }
    }

    var ageText: String { "\(ages.lowerBound)–\(ages.upperBound) yaş" }

    var tint: Tint {
        switch self {
        case .colors: .coral
        case .counting: .orange
        case .memory: .grape
        case .patterns: .mint
        case .math: .sky
        case .words: .pink
        case .drawing: .sun
        case .puzzle: .grass
        }
    }

    func isSuitable(for group: AgeGroup) -> Bool {
        ages.overlaps(group.range)
    }

    // MARK: Seviyeler

    var maxLevel: Int {
        switch self {
        case .colors: 3
        case .counting: 4
        case .memory: 5
        case .patterns: 4
        case .math: 6
        case .words: 3
        case .drawing: 1
        case .puzzle: 4
        }
    }

    /// Hiç oynanmamış bir oyunda yaş grubuna göre başlangıç seviyesi.
    func startLevel(for group: AgeGroup) -> Int {
        let level: Int = switch (self, group) {
        case (.memory, .small): 2
        case (.memory, .middle): 4
        case (.memory, .big): 5
        case (.counting, .middle), (.counting, .big): 3
        case (.patterns, .middle): 2
        case (.patterns, .big): 3
        case (.math, .middle): 2
        case (.math, .big): 4
        case (.words, .middle): 2
        case (.words, .big): 3
        case (.puzzle, .big): 3
        default: 1
        }
        return min(level, maxLevel)
    }

    /// Seviye atlamak için gereken art arda doğru sayısı.
    var levelUpStreak: Int {
        switch self {
        case .memory, .puzzle: 2
        default: 5
        }
    }
}

/// Bir oyundaki öğrenme ilerlemesi.
nonisolated struct GameProgress: Codable, Equatable {
    var level: Int
    var streak = 0
    var misses = 0
    var totalCorrect = 0
    var totalAttempts = 0
    /// Son 20 cevap (doğru/yanlış).
    var recent: [Bool] = []

    var accuracy: Double? {
        recent.isEmpty ? nil : Double(recent.filter { $0 }.count) / Double(recent.count)
    }

    /// Son 10 cevabı önceki 10 cevapla karşılaştırır.
    var trend: Int? {
        guard recent.count >= 12 else { return nil }
        let half = recent.count / 2
        let older = Double(recent.prefix(half).filter { $0 }.count) / Double(half)
        let newer = Double(recent.suffix(recent.count - half).filter { $0 }.count) / Double(recent.count - half)
        if newer - older > 0.1 { return 1 }
        // Yüksek başarıdaki küçük bir düşüş "zorlanıyor" sayılmaz.
        if older - newer > 0.1 && newer < 0.7 { return -1 }
        return 0
    }
}

// MARK: - Çocuk profilleri

nonisolated enum Avatars {
    static let all: [(emoji: String, name: String)] = [
        ("🦁", "Aslan"), ("🐼", "Panda"), ("🐰", "Tavşan"), ("🦊", "Tilki"),
        ("🐸", "Kurbağa"), ("🐧", "Penguen"), ("🐨", "Koala"), ("🦄", "Unicorn"),
        ("🐯", "Kaplan"), ("🐶", "Köpek"), ("🐱", "Kedi"), ("🐻", "Ayı"),
    ]

    static func name(for emoji: String) -> String {
        all.first { $0.emoji == emoji }?.name ?? "Çocuk"
    }
}

/// Bir çocuğa ait her şey: ilerleme, yıldızlar, süre. Sadece bu cihazda saklanır.
nonisolated struct ChildProfile: Codable, Identifiable, Equatable {
    var id = UUID()
    var nickname = ""
    var avatar = "🦁"
    var ageGroup: AgeGroup = .middle

    var secondsToday = 0
    var bonusMinutesToday = 0
    var gameSecondsToday: [String: Int] = [:]
    var totalPlays: [String: Int] = [:]
    var history: [String: Int] = [:] // gün -> saniye
    var correctByDay: [String: Int] = [:] // gün -> doğru cevap
    var progress: [String: GameProgress] = [:]

    var totalStars = 0
    var equipped: [String: String] = [:] // bölge -> aksesuar
    var newItems: Set<String> = [] // henüz koleksiyonda görülmemiş

    var adventureDay = ""
    var adventureDone = 0 // bugünkü maceranın tamamlanan adım sayısı

    init() {}

    /// Sonraki sürümlerde alan eklense bile eski profiller açılabilsin.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ChildProfile()
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? d.id
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname) ?? d.nickname
        avatar = try c.decodeIfPresent(String.self, forKey: .avatar) ?? d.avatar
        ageGroup = (try? c.decodeIfPresent(AgeGroup.self, forKey: .ageGroup)) ?? d.ageGroup
        secondsToday = try c.decodeIfPresent(Int.self, forKey: .secondsToday) ?? 0
        bonusMinutesToday = try c.decodeIfPresent(Int.self, forKey: .bonusMinutesToday) ?? 0
        gameSecondsToday = try c.decodeIfPresent([String: Int].self, forKey: .gameSecondsToday) ?? [:]
        totalPlays = try c.decodeIfPresent([String: Int].self, forKey: .totalPlays) ?? [:]
        history = try c.decodeIfPresent([String: Int].self, forKey: .history) ?? [:]
        correctByDay = try c.decodeIfPresent([String: Int].self, forKey: .correctByDay) ?? [:]
        progress = (try? c.decodeIfPresent([String: GameProgress].self, forKey: .progress)) ?? [:]
        totalStars = try c.decodeIfPresent(Int.self, forKey: .totalStars) ?? 0
        equipped = try c.decodeIfPresent([String: String].self, forKey: .equipped) ?? [:]
        newItems = try c.decodeIfPresent(Set<String>.self, forKey: .newItems) ?? []
        adventureDay = try c.decodeIfPresent(String.self, forKey: .adventureDay) ?? ""
        adventureDone = try c.decodeIfPresent(Int.self, forKey: .adventureDone) ?? 0
    }

    /// Takma ad yoksa avatarın adı kullanılır.
    var displayName: String {
        let trimmed = nickname.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? Avatars.name(for: avatar) : trimmed
    }
}

/// Cihazda saklanan tüm veriler. Hiçbir şey cihaz dışına çıkmaz.
nonisolated struct StoredData: Codable {
    var hasCompletedSetup = false
    var dailyLimitMinutes = 30 // 0 = sınırsız, her çocuk için ayrı işler
    var soundEnabled = true
    var disabledGames: Set<GameKind> = []

    var bedtimeEnabled = false
    var bedtimeStart = 20 * 60 // gece yarısından itibaren dakika
    var bedtimeEnd = 7 * 60

    var dayKey = ""
    var profiles: [ChildProfile] = []
    var activeProfileID: UUID?

    init() {}

    /// Profillerden önceki sürümde çocuğa ait veriler en üst seviyede duruyordu.
    private enum LegacyKeys: String, CodingKey {
        case ageGroup, secondsToday, bonusMinutesToday, gameSecondsToday, totalPlays, history
        case correctByDay, progress, totalStars, equipped, newItems
    }

    /// Eski sürümlerde kaydedilmiş veriler de açılabilsin.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = StoredData()
        hasCompletedSetup = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedSetup) ?? d.hasCompletedSetup
        dailyLimitMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyLimitMinutes) ?? d.dailyLimitMinutes
        soundEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? d.soundEnabled
        disabledGames = (try? c.decodeIfPresent(Set<GameKind>.self, forKey: .disabledGames)) ?? d.disabledGames
        bedtimeEnabled = try c.decodeIfPresent(Bool.self, forKey: .bedtimeEnabled) ?? d.bedtimeEnabled
        bedtimeStart = try c.decodeIfPresent(Int.self, forKey: .bedtimeStart) ?? d.bedtimeStart
        bedtimeEnd = try c.decodeIfPresent(Int.self, forKey: .bedtimeEnd) ?? d.bedtimeEnd
        dayKey = try c.decodeIfPresent(String.self, forKey: .dayKey) ?? d.dayKey
        activeProfileID = try c.decodeIfPresent(UUID.self, forKey: .activeProfileID)

        if let profiles = try c.decodeIfPresent([ChildProfile].self, forKey: .profiles) {
            self.profiles = profiles
        } else if hasCompletedSetup {
            // Eski veriyi ilk çocuğun profiline taşı.
            let l = try decoder.container(keyedBy: LegacyKeys.self)
            var p = ChildProfile()
            p.ageGroup = try l.decodeIfPresent(AgeGroup.self, forKey: .ageGroup) ?? p.ageGroup
            p.secondsToday = try l.decodeIfPresent(Int.self, forKey: .secondsToday) ?? 0
            p.bonusMinutesToday = try l.decodeIfPresent(Int.self, forKey: .bonusMinutesToday) ?? 0
            p.gameSecondsToday = try l.decodeIfPresent([String: Int].self, forKey: .gameSecondsToday) ?? [:]
            p.totalPlays = try l.decodeIfPresent([String: Int].self, forKey: .totalPlays) ?? [:]
            p.history = try l.decodeIfPresent([String: Int].self, forKey: .history) ?? [:]
            p.correctByDay = try l.decodeIfPresent([String: Int].self, forKey: .correctByDay) ?? [:]
            p.progress = try l.decodeIfPresent([String: GameProgress].self, forKey: .progress) ?? [:]
            p.totalStars = try l.decodeIfPresent(Int.self, forKey: .totalStars) ?? 0
            p.equipped = try l.decodeIfPresent([String: String].self, forKey: .equipped) ?? [:]
            p.newItems = try l.decodeIfPresent(Set<String>.self, forKey: .newItems) ?? []
            profiles = [p]
            activeProfileID = p.id
        }
    }
}

// MARK: - Koleksiyon

nonisolated enum AccessorySlot: String, Codable, CaseIterable, Identifiable {
    case head, eyes, side

    var id: String { rawValue }

    var title: String {
        switch self {
        case .head: "Şapkalar"
        case .eyes: "Gözlükler"
        case .side: "Süsler"
        }
    }
}

/// Yıldız biriktikçe sırayla açılan maskot aksesuarları. Satın alma ya da şans yok.
nonisolated struct Accessory: Identifiable, Hashable {
    let id: String
    let emoji: String
    let name: String
    let slot: AccessorySlot
    let stars: Int

    static let all: [Accessory] = [
        .init(id: "bow", emoji: "🎀", name: "Fiyonk", slot: .side, stars: 3),
        .init(id: "sunglasses", emoji: "🕶️", name: "Güneş gözlüğü", slot: .eyes, stars: 8),
        .init(id: "cap", emoji: "🧢", name: "Kep", slot: .head, stars: 15),
        .init(id: "flower", emoji: "🌸", name: "Çiçek", slot: .side, stars: 25),
        .init(id: "tophat", emoji: "🎩", name: "Silindir şapka", slot: .head, stars: 40),
        .init(id: "butterfly", emoji: "🦋", name: "Kelebek", slot: .side, stars: 60),
        .init(id: "glasses", emoji: "👓", name: "Gözlük", slot: .eyes, stars: 80),
        .init(id: "gradcap", emoji: "🎓", name: "Mezuniyet kepi", slot: .head, stars: 100),
        .init(id: "star", emoji: "⭐️", name: "Yıldız", slot: .side, stars: 130),
        .init(id: "crown", emoji: "👑", name: "Taç", slot: .head, stars: 160),
        .init(id: "goggles", emoji: "🥽", name: "Dalış gözlüğü", slot: .eyes, stars: 200),
        .init(id: "rainbow", emoji: "🌈", name: "Gökkuşağı", slot: .side, stars: 250),
    ]

    static func with(id: String) -> Accessory? {
        all.first { $0.id == id }
    }
}

nonisolated struct DayUsage: Identifiable {
    let id: String
    let label: String
    let minutes: Double
}

// MARK: - Günün macerası

/// Maskot Gün'ün her gün değişen hikâyesi.
nonisolated struct AdventureTheme {
    let title: String
    let emoji: String
    let intro: String
    let finale: String
    let tint: Tint

    static let all: [AdventureTheme] = [
        .init(title: "Gün'ün Pikniği", emoji: "🧺",
              intro: "Bugün Gün pikniğe gidiyor! Hazırlıklara yardım eder misin?",
              finale: "Piknik sepeti hazır! Teşekkürler, sen harikasın!", tint: .orange),
        .init(title: "Uzay Yolculuğu", emoji: "🚀",
              intro: "Gün bugün uzaya gidiyor! Roketi birlikte hazırlayalım.",
              finale: "Roket fırlatıldı! Yıldızlara ulaştık!", tint: .grape),
        .init(title: "Deniz Macerası", emoji: "🐠",
              intro: "Gün denizin altını keşfetmek istiyor. Ona eşlik et!",
              finale: "Denizin bütün sırlarını çözdük!", tint: .sky),
        .init(title: "Orman Gezisi", emoji: "🌲",
              intro: "Gün ormanda yürüyüşe çıkıyor. Yolu birlikte bulalım!",
              finale: "Ormanın en cesur kâşifi sensin!", tint: .grass),
        .init(title: "Hayvanat Bahçesi", emoji: "🦒",
              intro: "Gün bugün hayvanlara yardım edecek. Hadi başlayalım!",
              finale: "Bütün hayvanlar çok mutlu!", tint: .mint),
        .init(title: "Doğum Günü Partisi", emoji: "🎂",
              intro: "Bugün Gün'ün doğum günü! Partiyi birlikte hazırlayalım.",
              finale: "Parti başlasın! İyi ki varsın!", tint: .pink),
        .init(title: "Bahçe Günü", emoji: "🌻",
              intro: "Gün bahçesine çiçek ekiyor. Yardım eder misin?",
              finale: "Bahçe rengârenk oldu!", tint: .coral),
    ]

    /// Aynı gün herkese aynı tema.
    static func forDay(_ date: Date) -> AdventureTheme {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        return all[day % all.count]
    }
}

extension GameKind {
    /// Macera sırasında Gün'ün söylediği cümle.
    nonisolated var adventureLine: String {
        switch self {
        case .colors: "Gün renkleri karıştırdı. Doğrusunu bul!"
        case .counting: "Gün'ün sepetindekileri say!"
        case .memory: "Gün'ün kartları karıştı. Eşlerini bul!"
        case .patterns: "Gün bir dizi yaptı. Sıradakini bul!"
        case .math: "Gün'ün hesaplarına yardım et!"
        case .words: "Harfler dağıldı. Gün için kelimeyi kur!"
        case .drawing: "Gün için bir resim çiz!"
        case .puzzle: "Gün'ün bulmacasını tamamla!"
        }
    }

    /// Bir macera adımını tamamlamak için gereken doğru sayısı.
    nonisolated var adventureGoal: Int {
        switch self {
        case .memory, .puzzle: 1
        default: 3
        }
    }
}

/// Her gün ve her çocuk için aynı sonucu veren basit rastgele sayı üreteci.
nonisolated struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: String) {
        // FNV-1a: Swift'in hashValue'su her açılışta değiştiği için kullanılmaz.
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in seed.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        state = hash
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
