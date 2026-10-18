import Foundation

/// Bir seviyenin çalıştırdığı kazanım ve denk geldiği okul dönemi.
/// MEB okul öncesi ve ilkokul programlarındaki hedeflere göre hazırlanmıştır; resmî kazanım kodu değildir.
nonisolated struct Outcome: Hashable {
    let text: String
    let stage: String
}

extension GameKind {
    /// Seviye sırasına göre kazanımlar (ilk öğe = seviye 1).
    nonisolated var outcomes: [Outcome] {
        switch self {
        case .colors: [
            .init(text: "3 rengi ayırt eder", stage: "Okul öncesi"),
            .init(text: "4 temel rengi adıyla eşleştirir", stage: "Okul öncesi"),
            .init(text: "Ara renkleri (turuncu, mor, pembe, kahverengi) tanır", stage: "Okul öncesi"),
        ]
        case .counting: [
            .init(text: "3'e kadar nesne sayar", stage: "Okul öncesi"),
            .init(text: "5'e kadar nesne sayar", stage: "Okul öncesi"),
            .init(text: "10'a kadar sayar, sayıyı miktarla eşleştirir", stage: "Okul öncesi – 1. sınıf"),
            .init(text: "15'e kadar nesne sayar", stage: "1. sınıf"),
        ]
        case .memory: [
            .init(text: "2 eşi hatırlayarak bulur", stage: "Okul öncesi"),
            .init(text: "3 eşi hatırlayarak bulur", stage: "Okul öncesi"),
            .init(text: "4 eşi hatırlayarak bulur", stage: "Okul öncesi – 1. sınıf"),
            .init(text: "6 eşi hatırlayarak bulur", stage: "1. – 2. sınıf"),
            .init(text: "8 eşi hatırlayarak bulur", stage: "2. sınıf ve üstü"),
        ]
        case .patterns: [
            .init(text: "İki öğeli (AB) örüntüyü sürdürür", stage: "Okul öncesi"),
            .init(text: "AAB ve ABB örüntülerini sürdürür", stage: "Okul öncesi"),
            .init(text: "Üç öğeli örüntüleri sürdürür", stage: "1. sınıf"),
            .init(text: "Dört öğeli ve karmaşık örüntüleri çözer", stage: "2. sınıf"),
        ]
        case .math: [
            .init(text: "10'a kadar toplama yapar", stage: "1. sınıf"),
            .init(text: "10'a kadar toplama ve çıkarma yapar", stage: "1. sınıf"),
            .init(text: "20'ye kadar toplama ve çıkarma yapar", stage: "1. sınıf"),
            .init(text: "50'ye kadar işlem yapar, çarpmaya başlar", stage: "2. sınıf"),
            .init(text: "100'e kadar işlem yapar, çarpım tablosunu kullanır", stage: "2. – 3. sınıf"),
            .init(text: "Dört işlemi kullanır, bölmeye başlar", stage: "3. sınıf"),
        ]
        case .words: [
            .init(text: "2–3 harfli kelimeleri harflerinden kurar", stage: "1. sınıf (ilk okuma yazma)"),
            .init(text: "4–5 harfli kelimeleri harflerinden kurar", stage: "1. sınıf"),
            .init(text: "6 ve daha uzun kelimeleri harflerinden kurar", stage: "2. sınıf"),
        ]
        case .drawing: [
            .init(text: "İnce motor becerilerini ve yaratıcılığını kullanır", stage: "Okul öncesi"),
        ]
        case .puzzle: [
            .init(text: "Kısa sıralama problemlerini çözer", stage: "1. sınıf"),
            .init(text: "Birkaç adım ilerisini düşünerek çözer", stage: "2. sınıf"),
            .init(text: "Plan yaparak orta zorlukta bulmaca çözer", stage: "3. sınıf"),
            .init(text: "Uzun planlama gerektiren bulmacaları çözer", stage: "4. sınıf ve üstü"),
        ]
        }
    }

    nonisolated func outcome(level: Int) -> Outcome {
        let list = outcomes
        return list[min(max(level, 1), list.count) - 1]
    }

    /// Bu beceriyi ekran dışında, günlük hayatta çalıştıran etkinlikler.
    nonisolated var activityTips: [String] {
        switch self {
        case .colors: [
            "Evde renk avı yapın: \"Bana kırmızı bir şey getir!\"",
            "Çamaşırları birlikte renklerine göre ayırın.",
            "Yürüyüşte gördüğünüz arabaların renklerini sayın.",
        ]
        case .counting: [
            "Sofrayı kurarken çatal ve kaşıkları birlikte sayın.",
            "Merdiven çıkarken basamakları yüksek sesle sayın.",
            "Market poşetinden çıkan meyveleri birlikte sayın.",
        ]
        case .memory: [
            "Masaya 4–5 eşya koyun, birini saklayın ve \"Hangisi kayboldu?\" diye sorun.",
            "Akşam yemeğinde \"Bugün neler yaptık?\" diye sırayla anlatın.",
            "Temiz çorapları birlikte eşleştirin.",
        ]
        case .patterns: [
            "Boncuk ya da makarnayla dizi yapın: kırmızı, mavi, kırmızı… sırada ne var?",
            "Alkış ve dizine vurma ritmi yapın, devamını onun getirmesini isteyin.",
            "Legolarla desenli kuleler kurun.",
        ]
        case .math: [
            "Alışverişte sorun: \"İki elma daha alırsak kaç olur?\"",
            "Kurabiyeleri tabaklara eşit paylaştırın.",
            "İki zar atın, toplamını kimin önce bulacağını yarışın.",
        ]
        case .words: [
            "Arabada \"A ile başlayan kelimeler\" oyunu oynayın.",
            "Buzdolabı mıknatısı harflerle isimleri birlikte yazın.",
            "Kitap okurken kısa kelimeleri parmağıyla takip etmesini isteyin.",
        ]
        case .drawing: [
            "Kâğıt ve boyayla gününü resmetmesini isteyin.",
            "Oyun hamuruyla hayvan figürleri yapın.",
            "Yaprak toplayıp birlikte kolaj yapın.",
        ]
        case .puzzle: [
            "Gerçek bir yapboz yapın; önce kenar parçalarından başlamayı gösterin.",
            "Odayı toplarken birlikte \"önce ne, sonra ne\" planı yapın.",
            "Oyuncakları büyükten küçüğe sıralama oyunu oynayın.",
        ]
        }
    }
}

/// Ebeveyne gösterilen haftalık ekransız öneri.
nonisolated struct ActivitySuggestion {
    let game: GameKind
    let reason: String
    let tips: [String]
}
