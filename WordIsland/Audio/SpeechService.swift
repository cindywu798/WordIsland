import AVFoundation
import Combine
import Foundation

/// 原生英语语音朗读引擎（支持美音 US / 英音 UK 与儿童慢速模式，忽略静音开关确保孩子听清发音）
@MainActor
final class SpeechService: NSObject, ObservableObject {
    static let shared = SpeechService()

    @Published private(set) var isSpeaking: Bool = false
    @Published private(set) var currentText: String = ""

    private let synthesizer = AVSpeechSynthesizer()

    override private init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(
        _ text: String,
        accent: AccentPreference = .us,
        slow: Bool = false
    ) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers, .mixWithOthers])
        try? session.setActive(true)
        #endif

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = bestVoice(for: accent)
        // 小学生友好语速：正常略清晰 0.45，慢速拼读 0.34
        utterance.rate = slow ? 0.34 : 0.45
        utterance.pitchMultiplier = 1.05
        utterance.preUtteranceDelay = 0.04
        utterance.postUtteranceDelay = 0.05

        currentText = trimmed
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
        currentText = ""
    }

    private func bestVoice(for accent: AccentPreference) -> AVSpeechSynthesisVoice? {
        let locale = accent.localeIdentifier
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == locale }
        if let enhanced = voices.first(where: { $0.quality == .enhanced }) {
            return enhanced
        }
        if let firstMatch = voices.first {
            return firstMatch
        }
        return AVSpeechSynthesisVoice(language: locale)
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            self?.isSpeaking = false
            self?.currentText = ""
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            self?.isSpeaking = false
            self?.currentText = ""
        }
    }
}
