import Combine
import Foundation
import SwiftUI

/// 积木拼词 / 连词成句的唯一标识瓦片（支持同字母多次出现如 apple）
struct BuilderTile: Identifiable, Hashable {
    let id: Int
    let text: String
}

/// 闯关/练习/闪电词王/开口跟读全能答题控制器
@MainActor
final class QuizSessionViewModel: ObservableObject {
    let mode: QuizMode

    @Published private(set) var questions: [EnglishQuestion] = []
    @Published private(set) var currentIndex: Int = 0

    // 选择题状态
    @Published var selectedOptionText: String? = nil

    // 积木拼词 / 连词成句状态
    @Published var availableTiles: [BuilderTile] = []
    @Published var placedTiles: [BuilderTile] = []

    // 开口跟读状态
    @Published var lastPronunciation: PronunciationEvaluation? = nil

    // 通用反馈状态
    @Published var isSubmitted: Bool = false
    @Published var isCurrentCorrect: Bool = false
    @Published var showHint: Bool = false

    // 统计与结束态
    @Published var correctCount: Int = 0
    @Published var answeredCount: Int = 0
    @Published var currentCombo: Int = 0
    @Published var maxCombo: Int = 0
    @Published var isFinished: Bool = false
    @Published var isOutOfHearts: Bool = false

    // 60 秒闪电词王倒计时
    @Published var blitzSecondsRemaining: Int = 60
    private var blitzTimer: Timer?

    // 结算奖励
    @Published var earnedCoins: Int = 0
    @Published var earnedXP: Int = 0
    @Published var earnedStars: Int = 0
    @Published var heartsRestored: Int = 0

    private unowned let store: AppStore

    init(mode: QuizMode, store: AppStore) {
        self.mode = mode
        self.store = store
        setupSession()
    }

    deinit {
        blitzTimer?.invalidate()
    }

    var currentQuestion: EnglishQuestion? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    var progressFraction: Double {
        if mode.isTimedBlitz {
            return Double(60 - blitzSecondsRemaining) / 60.0
        }
        guard !questions.isEmpty else { return 0 }
        return Double(min(currentIndex + (isSubmitted ? 1 : 0), questions.count)) / Double(questions.count)
    }

    var canSubmitBuilder: Bool {
        guard let q = currentQuestion else { return false }
        return placedTiles.count == q.expectedTiles.count && !isSubmitted
    }

    // MARK: - 初始化

    private func setupSession() {
        switch mode {
        case .stage(let stage):
            questions = EnglishQuestionGenerator.generateStageQuestions(for: stage)
        case .ebbinghausReview:
            let dueIds = store.dueReviewCards.map { $0.wordId }
            questions = EnglishQuestionGenerator.generateEbbinghausQuestions(
                dueWordIds: dueIds,
                fallbackGrade: store.selectedGrade.rawValue
            )
        case .wordBlitz(let grade):
            questions = [EnglishQuestionGenerator.generateBlitzQuestion(for: grade)]
            startBlitzTimer()
        case .phonicsDrill(let category):
            questions = EnglishQuestionGenerator.generatePhonicsDrillQuestions(category: category)
        case .mistakeCamp:
            questions = EnglishQuestionGenerator.generateMistakeCampQuestions(from: store.profile.mistakes)
        }

        prepareCurrentQuestion()
    }

    private func prepareCurrentQuestion() {
        selectedOptionText = nil
        lastPronunciation = nil
        isSubmitted = false
        isCurrentCorrect = false
        showHint = false
        SpeechRecognizerService.shared.stopListening()

        guard let q = currentQuestion else { return }

        if q.kind == .wordBuilder || q.kind == .sentenceOrder {
            availableTiles = q.tilePool.enumerated().map { BuilderTile(id: $0.offset, text: $0.element) }
            placedTiles = []
        } else {
            availableTiles = []
            placedTiles = []
        }

        // 听力、拼读、对话与开口题自动轻柔播报英文发音
        if q.kind == .listenAndChoose || q.kind == .phonicsDecode || q.kind == .dialogueChoice || q.kind == .speakAloud {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
                guard let self, !self.isFinished else { return }
                self.speakPrompt(slow: self.store.profile.slowSpeechForKids)
            }
        }
    }

    func speakPrompt(slow: Bool = false) {
        guard let q = currentQuestion else { return }
        SpeechService.shared.speak(q.speakText, accent: store.profile.accent, slow: slow)
    }

    func speakText(_ text: String, slow: Bool = false) {
        SpeechService.shared.speak(text, accent: store.profile.accent, slow: slow)
    }

    // MARK: - 选择类题提交

    func selectChoice(_ option: QuizOption) {
        guard !isSubmitted, let q = currentQuestion else { return }
        selectedOptionText = option.title
        let correct = option.title.caseInsensitiveCompare(q.correctAnswer) == .orderedSame
        finalizeAnswer(isCorrect: correct, isSpoken: false)
    }

    // MARK: - 积木拼词 / 连词成句操作

    func tapAvailableTile(_ tile: BuilderTile) {
        guard !isSubmitted else { return }
        guard let idx = availableTiles.firstIndex(of: tile) else { return }
        availableTiles.remove(at: idx)
        placedTiles.append(tile)
        SoundManager.shared.playTap()
        HapticsManager.shared.lightTap()
    }

    func tapPlacedTile(_ tile: BuilderTile) {
        guard !isSubmitted else { return }
        guard let idx = placedTiles.firstIndex(of: tile) else { return }
        placedTiles.remove(at: idx)
        availableTiles.append(tile)
        SoundManager.shared.playTap()
        HapticsManager.shared.lightTap()
    }

    func clearPlacedTiles() {
        guard !isSubmitted else { return }
        availableTiles.append(contentsOf: placedTiles)
        placedTiles.removeAll()
        SoundManager.shared.playTap()
    }

    func submitBuilderAnswer() {
        guard !isSubmitted, let q = currentQuestion else { return }
        let userTokens = placedTiles.map { $0.text }
        let correct: Bool
        if q.kind == .wordBuilder {
            correct = userTokens.joined().caseInsensitiveCompare(q.correctAnswer) == .orderedSame
        } else {
            correct = userTokens.map { $0.lowercased() } == q.expectedTiles.map { $0.lowercased() }
        }
        finalizeAnswer(isCorrect: correct, isSpoken: false)
    }

    // MARK: - 开口跟读评测

    func toggleRecording() {
        guard !isSubmitted, let q = currentQuestion else { return }
        let recognizer = SpeechRecognizerService.shared
        if recognizer.isRecording {
            let captured = recognizer.transcript
            recognizer.stopListening()
            evaluateSpokenText(captured, target: q.correctAnswer)
        } else {
            SoundManager.shared.playTap()
            HapticsManager.shared.mediumTap()
            recognizer.startListening(accent: store.profile.accent) { [weak self] finalText in
                guard let self, !self.isSubmitted else { return }
                self.evaluateSpokenText(finalText, target: q.correctAnswer)
            }
        }
    }

    func evaluateSpokenText(_ spoken: String, target: String) {
        let evaluation = SpeechRecognizerService.evaluate(spoken: spoken, target: target)
        lastPronunciation = evaluation
        if evaluation.passed {
            finalizeAnswer(isCorrect: true, isSpoken: true)
        } else {
            SoundManager.shared.playWrong()
            HapticsManager.shared.error()
        }
    }

    /// 静音环境/无麦克风时，允许小学生听示范后点击「我已跟读完成」安全过关
    func completeSpeakingByListenPractice() {
        guard !isSubmitted, let q = currentQuestion else { return }
        SpeechRecognizerService.shared.stopListening()
        lastPronunciation = PronunciationEvaluation(
            score: 85,
            stars: 2,
            passed: true,
            recognizedText: q.correctAnswer,
            feedbackZh: "听读打卡完成！回家方便时记得大声开口读出来哦～ 🎧"
        )
        finalizeAnswer(isCorrect: true, isSpoken: true)
    }

    // MARK: - 通用判分与跳转

    private func finalizeAnswer(isCorrect: Bool, isSpoken: Bool) {
        guard let q = currentQuestion else { return }
        isSubmitted = true
        isCurrentCorrect = isCorrect
        answeredCount += 1

        if isCorrect {
            correctCount += 1
            currentCombo += 1
            maxCombo = max(maxCombo, currentCombo)
            SoundManager.shared.playCorrect(combo: currentCombo)
            HapticsManager.shared.success()
        } else {
            currentCombo = 0
            SoundManager.shared.playWrong()
            HapticsManager.shared.error()
            if mode.usesHearts {
                store.consumeHeart()
            }
        }

        store.recordQuestionResult(question: q, isCorrect: isCorrect, isSpoken: isSpoken)

        // 闪电词王自动快速切下一题
        if case .wordBlitz(let grade) = mode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) { [weak self] in
                guard let self, !self.isFinished else { return }
                self.questions.append(EnglishQuestionGenerator.generateBlitzQuestion(for: grade))
                self.currentIndex += 1
                self.prepareCurrentQuestion()
            }
        } else if isCorrect && (q.kind == .wordBuilder || q.kind == .sentenceOrder || q.kind == .phonicsDecode) {
            // 拼写/拼读答对后朗读完整单词或句子强化声音记忆
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.speakPrompt(slow: false)
            }
        }
    }

    func nextStep() {
        SpeechService.shared.stop()
        SpeechRecognizerService.shared.stopListening()

        if mode.usesHearts && store.profile.hearts <= 0 {
            isOutOfHearts = true
            finishSession()
            return
        }

        if currentIndex + 1 < questions.count {
            currentIndex += 1
            prepareCurrentQuestion()
        } else {
            finishSession()
        }
    }

    private func startBlitzTimer() {
        blitzSecondsRemaining = 60
        blitzTimer?.invalidate()
        blitzTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.blitzSecondsRemaining > 1 {
                    self.blitzSecondsRemaining -= 1
                } else {
                    self.blitzSecondsRemaining = 0
                    self.blitzTimer?.invalidate()
                    self.finishSession()
                }
            }
        }
    }

    func finishSession() {
        guard !isFinished else { return }
        blitzTimer?.invalidate()
        SpeechService.shared.stop()
        SpeechRecognizerService.shared.stopListening()

        let result = store.completeSession(
            mode: mode,
            correctCount: correctCount,
            totalCount: max(answeredCount, 1),
            maxCombo: maxCombo
        )
        earnedCoins = result.coinsEarned
        earnedXP = result.xpEarned
        earnedStars = result.starsEarned
        heartsRestored = result.heartsRestored
        isFinished = true

        if !isOutOfHearts {
            SoundManager.shared.playVictory()
            HapticsManager.shared.success()
        }
    }

    func stopTimers() {
        blitzTimer?.invalidate()
        blitzTimer = nil
        SpeechService.shared.stop()
        SpeechRecognizerService.shared.stopListening()
    }
}
