import AVFoundation

/// Cihazdaki yerleşik Türkçe sesle konuşur; internet gerekmez.
///
/// Konuşma kendi kuyruğunda çalışır: `AVSpeechSynthesizer` ana iş parçacığından
/// çağrıldığında ana iş parçacığını bekleyip uygulamayı kilitleyebiliyor.
nonisolated final class Speaker: @unchecked Sendable {
    static let shared = Speaker()

    static let praises = ["Harika!", "Süpersin!", "Aferin!", "Çok güzel!", "Bravo!", "Muhteşem!"]

    private let queue = DispatchQueue(label: "kidsapp.speaker", qos: .userInitiated)
    private let lock = NSLock()
    private var _enabled = true
    private var synthesizer: AVSpeechSynthesizer?
    private var voice: AVSpeechSynthesisVoice?

    var enabled: Bool {
        get { lock.withLock { _enabled } }
        set {
            lock.withLock { _enabled = newValue }
            if !newValue { stop() }
        }
    }

    func say(_ text: String) {
        guard enabled else { return }
        queue.async { [self] in
            let synth = preparedSynthesizer()
            synth.stopSpeaking(at: .immediate)
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = voice
            utterance.rate = 0.45
            utterance.pitchMultiplier = 1.15
            synth.speak(utterance)
        }
    }

    func stop() {
        queue.async { [self] in
            synthesizer?.stopSpeaking(at: .immediate)
        }
    }

    /// Rastgele bir tebrik söyler ve ekranda gösterilmesi için döndürür.
    @discardableResult
    func praise() -> String {
        let text = Self.praises.randomElement() ?? "Harika!"
        say(text)
        return text
    }

    /// Sadece `queue` üzerinde çağrılır.
    private func preparedSynthesizer() -> AVSpeechSynthesizer {
        if let synthesizer { return synthesizer }
        let synth = AVSpeechSynthesizer()
        voice = AVSpeechSynthesisVoice(language: "tr-TR")
        synthesizer = synth
        return synth
    }
}
