import AVFoundation
import Combine
import Foundation
import Speech

/// 跟读评测结果
struct PronunciationEvaluation: Equatable {
    let score: Int              // 0...100
    let stars: Int              // 1...3
    let passed: Bool
    let recognizedText: String
    let feedbackZh: String
}

/// 原生麦克风开口跟读与发音评测引擎（优先端侧离线识别，零数据上传）
@MainActor
final class SpeechRecognizerService: ObservableObject {
    static let shared = SpeechRecognizerService()

    @Published private(set) var isRecording: Bool = false
    @Published private(set) var transcript: String = ""
    @Published private(set) var audioLevel: Double = 0.0
    @Published private(set) var statusMessage: String = ""
    @Published private(set) var permissionDenied: Bool = false

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var autoStopWorkItem: DispatchWorkItem?

    private init() {}

    /// 请求麦克风与语音识别权限后开始聆听跟读
    func startListening(
        accent: AccentPreference,
        onAutoFinish: @escaping (String) -> Void
    ) {
        SpeechService.shared.stop()
        SoundManager.shared.pauseForRecording()
        stopListening()

        transcript = ""
        statusMessage = "正在准备麦克风…"
        permissionDenied = false

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard authStatus == .authorized else {
                    self.permissionDenied = true
                    self.statusMessage = "未开启语音识别权限，可在「设置」中开启或使用听读练习"
                    return
                }

                #if os(iOS)
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        guard granted else {
                            self.permissionDenied = true
                            self.statusMessage = "未开启麦克风权限，可在「设置」中开启或使用听读练习"
                            return
                        }
                        self.beginAudioSession(accent: accent, onAutoFinish: onAutoFinish)
                    }
                }
                #else
                self.beginAudioSession(accent: accent, onAutoFinish: onAutoFinish)
                #endif
            }
        }
    }

    private func beginAudioSession(
        accent: AccentPreference,
        onAutoFinish: @escaping (String) -> Void
    ) {
        let locale = Locale(identifier: accent.localeIdentifier)
        let activeRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        guard let activeRecognizer, activeRecognizer.isAvailable else {
            statusMessage = "当前设备暂不支持语音识别，可点击下方听读模式继续"
            return
        }
        self.recognizer = activeRecognizer

        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth, .duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            statusMessage = "无法启动麦克风，请重试"
            return
        }
        #endif

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if activeRecognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
            statusMessage = "未检测到可用麦克风输入，请切换下方听读模式"
            return
        }

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            request.append(buffer)
            let rms = Self.computeNormalizedRMS(buffer: buffer)
            Task { @MainActor [weak self] in
                self?.audioLevel = rms
            }
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            statusMessage = "麦克风启动失败，请重试"
            return
        }

        isRecording = true
        statusMessage = "正在认真听你读英语…"

        recognitionTask = activeRecognizer.recognitionTask(with: request) { [weak self] result, error in
            let formatted = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let hasError = error != nil
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let formatted {
                    self.transcript = formatted
                    if isFinal {
                        self.stopListening()
                        onAutoFinish(formatted)
                        return
                    }
                }
                if hasError, self.isRecording {
                    let captured = self.transcript
                    self.stopListening()
                    if !captured.isEmpty {
                        onAutoFinish(captured)
                    }
                }
            }
        }

        // 最长 5.5 秒自动结束，防止小学生忘记松手/停止
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.isRecording else { return }
            let captured = self.transcript
            self.stopListening()
            onAutoFinish(captured)
        }
        autoStopWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.5, execute: item)
    }

    func stopListening() {
        autoStopWorkItem?.cancel()
        autoStopWorkItem = nil

        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)

        recognitionRequest?.endAudio()
        recognitionRequest = nil

        recognitionTask?.cancel()
        recognitionTask = nil

        isRecording = false
        audioLevel = 0.0

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
    }

    private nonisolated static func computeNormalizedRMS(buffer: AVAudioPCMBuffer) -> Double {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return 0 }
        var sumSquares: Float = 0
        for i in 0..<frameLength {
            let sample = channelData[i]
            sumSquares += sample * sample
        }
        let rms = sqrt(sumSquares / Float(frameLength))
        return min(1.0, max(0.0, Double(rms) * 8.5))
    }

    // MARK: - 儿童友好发音准确度评分算法（含同音词容错与词级匹配）

    private static let homophoneGroups: [Set<String>] = [
        ["one", "won", "1"],
        ["two", "to", "too", "2"],
        ["three", "3"],
        ["four", "for", "4"],
        ["five", "5"],
        ["six", "6"],
        ["seven", "7"],
        ["eight", "ate", "8"],
        ["nine", "9"],
        ["ten", "10"],
        ["eleven", "11"],
        ["twelve", "12"],
        ["fifteen", "15"],
        ["eighteen", "18"],
        ["twenty", "20"],
        ["red", "read"],
        ["blue", "blew"],
        ["sun", "son"],
        ["sea", "see"],
        ["pear", "pair"],
        ["flower", "flour"],
        ["eye", "i"],
        ["hi", "high"],
        ["by", "buy", "bye"],
        ["no", "know"],
        ["write", "right"],
        ["meat", "meet"],
        ["here", "hear"],
        ["there", "their"],
        ["hour", "our"],
        ["in", "inn"],
        ["ant", "aunt"],
        ["bear", "bare"],
        ["plane", "plain"],
        ["wood", "would"],
        ["week", "weak"]
    ]

    static func evaluate(spoken: String, target: String) -> PronunciationEvaluation {
        let cleanSpoken = normalize(spoken)
        let cleanTarget = normalize(target)

        guard !cleanSpoken.isEmpty else {
            return PronunciationEvaluation(
                score: 0,
                stars: 0,
                passed: false,
                recognizedText: "",
                feedbackZh: "没有听清声音哦，靠近麦克风大声再读一次吧！"
            )
        }

        let targetWords = cleanTarget.split(separator: " ").map(String.init)
        let spokenWords = cleanSpoken.split(separator: " ").map(String.init)

        // 单词级或短句级最佳相似度
        let score: Int
        if targetWords.count == 1, let targetWord = targetWords.first {
            let bestTokenSim = spokenWords.map { wordSimilarity($0, targetWord) }.max() ?? 0.0
            let fullSim = wordSimilarity(cleanSpoken.replacingOccurrences(of: " ", with: ""), targetWord)
            score = Int((max(bestTokenSim, fullSim) * 100.0).rounded())
        } else {
            var matchedSum = 0.0
            for tWord in targetWords {
                let best = spokenWords.map { wordSimilarity($0, tWord) }.max() ?? 0.0
                matchedSum += best
            }
            let avg = targetWords.isEmpty ? 0.0 : matchedSum / Double(targetWords.count)
            score = Int((avg * 100.0).rounded())
        }

        let clamped = max(0, min(100, score))
        if clamped >= 88 {
            return PronunciationEvaluation(
                score: clamped,
                stars: 3,
                passed: true,
                recognizedText: spoken,
                feedbackZh: "发音超标准！像小播音员一样棒！🌟"
            )
        } else if clamped >= 65 {
            return PronunciationEvaluation(
                score: clamped,
                stars: 2,
                passed: true,
                recognizedText: spoken,
                feedbackZh: "读得很清楚！再多练一遍就能拿满分哦！👏"
            )
        } else if clamped >= 48 {
            return PronunciationEvaluation(
                score: clamped,
                stars: 1,
                passed: true,
                recognizedText: spoken,
                feedbackZh: "敢于开口真勇敢！听听示范把每个音节读饱满～ 💪"
            )
        } else {
            return PronunciationEvaluation(
                score: clamped,
                stars: 0,
                passed: false,
                recognizedText: spoken,
                feedbackZh: "有点不太像哦，先点「听示范」慢速跟读一次吧！"
            )
        }
    }

    private static func normalize(_ text: String) -> String {
        let lower = text.lowercased()
        let allowed = CharacterSet.alphanumerics.union(.whitespaces)
        let filtered = lower.unicodeScalars.map { allowed.contains($0) ? Character($0) : " " }
        return String(filtered)
            .split(separator: " ")
            .joined(separator: " ")
    }

    private static func wordSimilarity(_ a: String, _ b: String) -> Double {
        if a == b { return 1.0 }
        for group in homophoneGroups {
            if group.contains(a) && group.contains(b) {
                return 0.96
            }
        }
        let dist = levenshtein(a, b)
        let maxLen = max(a.count, b.count)
        guard maxLen > 0 else { return 1.0 }
        return max(0.0, 1.0 - Double(dist) / Double(maxLen))
    }

    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let s = Array(a)
        let t = Array(b)
        let m = s.count
        let n = t.count
        if m == 0 { return n }
        if n == 0 { return m }

        var prev = Array(0...n)
        var curr = Array(repeating: 0, count: n + 1)

        for i in 1...m {
            curr[0] = i
            for j in 1...n {
                let cost = s[i - 1] == t[j - 1] ? 0 : 1
                curr[j] = min(
                    prev[j] + 1,
                    curr[j - 1] + 1,
                    prev[j - 1] + cost
                )
            }
            prev = curr
        }
        return prev[n]
    }
}
