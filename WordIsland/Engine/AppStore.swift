import Combine
import Foundation
import SwiftUI

/// 全局学习进度、艾宾浩斯遗忘曲线、小鹦鹉养成与护眼时长守护状态中心
@MainActor
final class AppStore: ObservableObject {
    @Published var profile: PlayerProfile
    @Published var continuousStudySeconds: Int = 0
    @Published var showEyeRestAlert: Bool = false
    @Published var showDailyLimitAlert: Bool = false

    private let storageKey = "WordIsland.playerProfile.v1"
    private var studyTimer: Timer?
    private var isEyeRestPaused: Bool = false

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(PlayerProfile.self, from: data) {
            self.profile = saved
        } else {
            var initial = PlayerProfile()
            // 首次启动预置 4 个入门启蒙词卡，便于体验艾宾浩斯复习曲线
            let now = Date()
            let seedIds = ["g1_apple", "g1_cat", "g1_dog", "g1_fish"]
            for (idx, wordId) in seedIds.enumerated() {
                initial.reviewCards[wordId] = WordReviewCard(
                    wordId: wordId,
                    stage: idx % 2,
                    correctCount: 1,
                    wrongCount: 0,
                    lastReviewedAt: now.addingTimeInterval(-3600 * Double(idx + 2)),
                    nextReviewAt: now.addingTimeInterval(-60) // 立即可体验复习
                )
            }
            self.profile = initial
        }

        syncAudioSettings()
        refillHeartsIfNeeded()
        updateStreakOnLaunch()
        startEyeCareTimer()
        save()
    }

    deinit {
        studyTimer?.invalidate()
    }

    // MARK: - 计算属性

    var selectedGrade: GradeLevel {
        get { GradeLevel(rawValue: profile.selectedGradeRaw) ?? .grade1 }
        set {
            profile.selectedGradeRaw = newValue.rawValue
            save()
        }
    }

    var todayKey: String {
        Self.dayFormatter.string(from: Date())
    }

    var todayRecord: DailyActivityRecord {
        profile.dailyActivity[todayKey] ?? DailyActivityRecord(
            dateKey: todayKey,
            questionsAnswered: 0,
            correctCount: 0,
            studySeconds: 0,
            spokenCount: 0
        )
    }

    var todayQuestions: Int {
        todayRecord.questionsAnswered
    }

    var todayStudyMinutes: Int {
        todayRecord.studyMinutes
    }

    var overallAccuracyPercent: Int {
        guard profile.totalQuestionsAnswered > 0 else { return 100 }
        return Int((Double(profile.totalCorrectAnswers) / Double(profile.totalQuestionsAnswered) * 100.0).rounded())
    }

    var petStage: PetEvolutionStage {
        PetEvolutionStage.stage(for: profile.petXP)
    }

    var dueReviewCards: [WordReviewCard] {
        profile.reviewCards.values
            .filter { $0.isDue }
            .sorted { $0.nextReviewAt < $1.nextReviewAt }
    }

    var masteredWordCount: Int {
        profile.reviewCards.values.filter { $0.isMastered }.count
    }

    var learningWordCount: Int {
        profile.reviewCards.values.filter { !$0.isMastered }.count
    }

    var averageRetentionPercent: Int {
        let cards = Array(profile.reviewCards.values)
        guard !cards.isEmpty else { return 100 }
        let sum = cards.reduce(0) { $0 + $1.retentionPercent }
        return sum / cards.count
    }

    var achievements: [AchievementBadge] {
        let clearedStages = profile.stageStars.count
        let threeStarStages = profile.stageStars.values.filter { $0 >= 3 }.count
        return [
            AchievementBadge(id: "first_stage", title: "登岛新秀", subtitle: "完成首个英语冒险关卡", emoji: "🏝️", isUnlocked: clearedStages >= 1),
            AchievementBadge(id: "five_stages", title: "海岛探险家", subtitle: "累计通关 5 个关卡", emoji: "🧭", isUnlocked: clearedStages >= 5),
            AchievementBadge(id: "fifteen_stages", title: "语趣小领航", subtitle: "累计通关 15 个关卡", emoji: "⛵", isUnlocked: clearedStages >= 15),
            AchievementBadge(id: "perfect_star", title: "三星学霸", subtitle: "在 3 个关卡斩获满星", emoji: "🌟", isUnlocked: threeStarStages >= 3),
            AchievementBadge(id: "first_speak", title: "勇敢开口", subtitle: "完成 1 次英语开口跟读", emoji: "🎙️", isUnlocked: profile.totalSpokenCompleted >= 1),
            AchievementBadge(id: "speaker_pro", title: "小小演说家", subtitle: "累计开口跟读 15 次", emoji: "🗣️", isUnlocked: profile.totalSpokenCompleted >= 15),
            AchievementBadge(id: "vocab_20", title: "词汇小达人", subtitle: "艾宾浩斯词库收录 20 词", emoji: "📚", isUnlocked: profile.reviewCards.count >= 20),
            AchievementBadge(id: "vocab_master", title: "记忆超人", subtitle: "深度牢记 10 个核心单词", emoji: "🧠", isUnlocked: masteredWordCount >= 10),
            AchievementBadge(id: "blitz_10", title: "闪电词王", subtitle: "60 秒词王单局答对 10 题", emoji: "⚡️", isUnlocked: profile.bestBlitzScore >= 10),
            AchievementBadge(id: "combo_8", title: "连击火凤凰", subtitle: "达成 8 题连续全对", emoji: "🔥", isUnlocked: profile.bestCombo >= 8),
            AchievementBadge(id: "pet_friend", title: "波比好搭档", subtitle: "给小鹦鹉喂食 5 次", emoji: "🦜", isUnlocked: profile.petFeedCount >= 5),
            AchievementBadge(id: "streak_7", title: "七日坚持王", subtitle: "连续打卡学习 7 天", emoji: "🏆", isUnlocked: profile.streakDays >= 7)
        ]
    }

    // MARK: - 关卡解锁与进度查询

    func stars(for stageId: String) -> Int {
        profile.stageStars[stageId] ?? 0
    }

    func isStageUnlocked(_ stage: EnglishStage) -> Bool {
        // 每个年级第 1 单元第 1 关默认解锁，方便任意年级小学生即刻上手
        if let unit = CurriculumCatalog.unit(by: stage.unitId),
           unit.orderInGrade == 1 && stage.stageIndex == 1 {
            return true
        }
        let gradeStages = CurriculumCatalog.units(for: GradeLevel(rawValue: stage.grade) ?? .grade1)
            .flatMap { $0.stages }
        guard let idx = gradeStages.firstIndex(where: { $0.id == stage.id }), idx > 0 else {
            return true
        }
        let prevStage = gradeStages[idx - 1]
        return stars(for: prevStage.id) > 0
    }

    func gradeProgress(for grade: GradeLevel) -> (cleared: Int, total: Int) {
        let stages = CurriculumCatalog.units(for: grade).flatMap { $0.stages }
        let cleared = stages.filter { stars(for: $0.id) > 0 }.count
        return (cleared, stages.count)
    }

    func skillStat(for dimension: SkillDimension) -> SkillStatEntry {
        profile.skillStats[dimension.rawValue] ?? SkillStatEntry()
    }

    /// 近 7 天学习记录（按日期升序，用于家长柱状图）
    func last7DaysActivity() -> [(label: String, questions: Int, minutes: Int)] {
        let calendar = Calendar.current
        let weekdayFormatter = DateFormatter()
        weekdayFormatter.locale = Locale(identifier: "zh_CN")
        weekdayFormatter.dateFormat = "E"

        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let key = Self.dayFormatter.string(from: date)
            let record = profile.dailyActivity[key]
            let label = offset == 0 ? "今天" : weekdayFormatter.string(from: date).replacingOccurrences(of: "周", with: "")
            return (label, record?.questionsAnswered ?? 0, record?.studyMinutes ?? 0)
        }
    }

    // MARK: - 答题与艾宾浩斯更新

    func recordQuestionResult(question: EnglishQuestion, isCorrect: Bool, isSpoken: Bool = false) {
        profile.totalQuestionsAnswered += 1
        if isCorrect {
            profile.totalCorrectAnswers += 1
        }
        if isSpoken && isCorrect {
            profile.totalSpokenCompleted += 1
        }

        // 更新四维能力统计
        var stat = profile.skillStats[question.dimension.rawValue] ?? SkillStatEntry()
        stat.attempted += 1
        if isCorrect { stat.correct += 1 }
        profile.skillStats[question.dimension.rawValue] = stat

        // 更新今日活动
        var day = todayRecord
        day.questionsAnswered += 1
        if isCorrect { day.correctCount += 1 }
        if isSpoken && isCorrect { day.spokenCount += 1 }
        profile.dailyActivity[todayKey] = day

        // 更新连续打卡
        markStudiedToday()

        // 更新艾宾浩斯复习卡
        if let wordId = question.wordId {
            if var existing = profile.reviewCards[wordId] {
                existing.recordResult(isCorrect: isCorrect)
                profile.reviewCards[wordId] = existing
            } else {
                var card = WordReviewCard(
                    wordId: wordId,
                    stage: 0,
                    correctCount: 0,
                    wrongCount: 0,
                    lastReviewedAt: Date(),
                    nextReviewAt: Date()
                )
                card.recordResult(isCorrect: isCorrect)
                profile.reviewCards[wordId] = card
            }
        }

        // 记录错词 / 答对消除错词
        if !isCorrect {
            addMistakeIfNeeded(from: question)
        } else {
            removeMistakeIfMatched(question: question)
        }

        save()
    }

    private func addMistakeIfNeeded(from question: EnglishQuestion) {
        let word = question.wordId.flatMap { WordBankData.wordsById[$0] }
        let wordText = word?.word ?? question.correctAnswer
        if let idx = profile.mistakes.firstIndex(where: { $0.word.caseInsensitiveCompare(wordText) == .orderedSame }) {
            profile.mistakes[idx].retryCount += 1
            return
        }
        let record = MistakeRecord(
            id: UUID().uuidString,
            wordId: question.wordId,
            word: wordText,
            meaning: word?.meaning ?? question.promptTitle,
            phonetic: word?.phonetic ?? (question.phonetic ?? ""),
            emoji: word?.emoji ?? question.emoji,
            grade: question.grade,
            unitId: question.unitId,
            questionKind: question.kind,
            hintZh: question.hintZh,
            createdAt: Date(),
            retryCount: 1
        )
        profile.mistakes.insert(record, at: 0)
        if profile.mistakes.count > 60 {
            profile.mistakes = Array(profile.mistakes.prefix(60))
        }
    }

    private func removeMistakeIfMatched(question: EnglishQuestion) {
        let targetWord = question.wordId.flatMap { WordBankData.wordsById[$0]?.word } ?? question.correctAnswer
        profile.mistakes.removeAll {
            ($0.wordId != nil && $0.wordId == question.wordId) ||
            $0.word.caseInsensitiveCompare(targetWord) == .orderedSame
        }
    }

    func consumeHeart() {
        profile.hearts = max(0, profile.hearts - 1)
        profile.lastHeartRefillDate = Date()
        save()
    }

    func restoreHearts(_ amount: Int) {
        profile.hearts = min(profile.maxHearts, profile.hearts + amount)
        save()
    }

    func completeSession(
        mode: QuizMode,
        correctCount: Int,
        totalCount: Int,
        maxCombo: Int
    ) -> (coinsEarned: Int, xpEarned: Int, starsEarned: Int, heartsRestored: Int) {
        profile.bestCombo = max(profile.bestCombo, maxCombo)
        let accuracy = totalCount > 0 ? Double(correctCount) / Double(totalCount) : 0.0

        var coins = 0
        var xp = 0
        var stars = 0
        var heartsRestored = 0

        switch mode {
        case .stage(let stage):
            if accuracy >= 0.90 {
                stars = 3
            } else if accuracy >= 0.70 {
                stars = 2
            } else if accuracy >= 0.45 {
                stars = 1
            } else {
                stars = 0
            }
            if stars > 0 {
                let prev = profile.stageStars[stage.id] ?? 0
                profile.stageStars[stage.id] = max(prev, stars)
                coins = stage.rewardCoins + (stars == 3 ? 10 : 0)
                xp = stage.rewardXP + correctCount * 4
            } else {
                coins = max(5, correctCount * 3)
                xp = max(10, correctCount * 5)
            }

        case .ebbinghausReview:
            coins = 20 + correctCount * 5
            xp = 25 + correctCount * 6

        case .wordBlitz:
            profile.bestBlitzScore = max(profile.bestBlitzScore, correctCount)
            coins = correctCount * 4 + (correctCount >= 10 ? 20 : 0)
            xp = correctCount * 6

        case .phonicsDrill:
            coins = 18 + correctCount * 4
            xp = 22 + correctCount * 5

        case .mistakeCamp:
            coins = 15 + correctCount * 4
            xp = 20 + correctCount * 5
            if correctCount >= 2 {
                heartsRestored = min(2, profile.maxHearts - profile.hearts)
                restoreHearts(heartsRestored)
            }
        }

        profile.coins += coins
        profile.xp += xp
        profile.petXP += xp / 2
        save()
        return (coins, xp, stars, heartsRestored)
    }

    // MARK: - 小鹦鹉波比养成与装扮

    @discardableResult
    func feedPet() -> Bool {
        let cost = 20
        guard profile.coins >= cost else { return false }
        profile.coins -= cost
        profile.petXP += 45
        profile.petFeedCount += 1
        save()
        SoundManager.shared.playParrotChirp()
        HapticsManager.shared.success()
        return true
    }

    @discardableResult
    func buyOrToggleAccessory(_ item: PetAccessory) -> Bool {
        if profile.unlockedAccessories.contains(item.id) {
            if let idx = profile.equippedAccessories.firstIndex(of: item.id) {
                profile.equippedAccessories.remove(at: idx)
            } else {
                profile.equippedAccessories.append(item.id)
            }
            save()
            SoundManager.shared.playTap()
            HapticsManager.shared.lightTap()
            return true
        } else {
            guard profile.coins >= item.costCoins else { return false }
            profile.coins -= item.costCoins
            profile.unlockedAccessories.append(item.id)
            profile.equippedAccessories.append(item.id)
            save()
            SoundManager.shared.playCoin()
            HapticsManager.shared.success()
            return true
        }
    }

    // MARK: - 护眼守护与时长计时器

    private func startEyeCareTimer() {
        studyTimer?.invalidate()
        studyTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tickOneSecond()
            }
        }
    }

    private func tickOneSecond() {
        guard !isEyeRestPaused && !showEyeRestAlert else { return }

        continuousStudySeconds += 1
        var day = todayRecord
        day.studySeconds += 1
        profile.dailyActivity[todayKey] = day

        // 每 30 秒静默落盘一次学习时长
        if continuousStudySeconds % 30 == 0 {
            save()
        }

        if profile.eyeCare.eyeCareEnabled {
            let reminderThreshold = max(60, profile.eyeCare.reminderIntervalMinutes * 60)
            if continuousStudySeconds >= reminderThreshold {
                showEyeRestAlert = true
                SoundManager.shared.playGentleBell()
                HapticsManager.shared.warning()
            }

            if profile.eyeCare.dailyLimitMinutes > 0 &&
                day.studySeconds >= profile.eyeCare.dailyLimitMinutes * 60 &&
                !showDailyLimitAlert {
                showDailyLimitAlert = true
                SoundManager.shared.playGentleBell()
            }
        }
    }

    func completeEyeRest() {
        continuousStudySeconds = 0
        showEyeRestAlert = false
        isEyeRestPaused = false
        save()
    }

    func triggerEyeRestPreview() {
        showEyeRestAlert = true
        SoundManager.shared.playGentleBell()
    }

    func dismissDailyLimitForToday() {
        showDailyLimitAlert = false
        // 家长允许延时后额外宽限 15 分钟
        if profile.eyeCare.dailyLimitMinutes > 0 {
            profile.eyeCare.dailyLimitMinutes += 15
            save()
        }
    }

    // MARK: - 设置与持久化

    func setAccent(_ accent: AccentPreference) {
        profile.accent = accent
        save()
    }

    func setSlowSpeech(_ slow: Bool) {
        profile.slowSpeechForKids = slow
        save()
    }

    func setSoundEnabled(_ enabled: Bool) {
        profile.soundEnabled = enabled
        SoundManager.shared.isMuted = !enabled
        save()
    }

    func setHapticsEnabled(_ enabled: Bool) {
        profile.hapticsEnabled = enabled
        HapticsManager.shared.isEnabled = enabled
        save()
    }

    func updateEyeCare(_ settings: EyeCareSettings) {
        profile.eyeCare = settings
        save()
    }

    func setDailyGoal(_ goal: Int) {
        profile.dailyGoalQuestions = goal
        save()
    }

    func resetAllProgress() {
        profile = PlayerProfile()
        continuousStudySeconds = 0
        syncAudioSettings()
        save()
    }

    private func syncAudioSettings() {
        SoundManager.shared.isMuted = !profile.soundEnabled
        HapticsManager.shared.isEnabled = profile.hapticsEnabled
    }

    private func refillHeartsIfNeeded() {
        guard profile.hearts < profile.maxHearts else { return }
        let elapsed = Date().timeIntervalSince(profile.lastHeartRefillDate)
        let recovered = Int(elapsed / 900.0) // 每 15 分钟恢复 1 颗红心
        if recovered > 0 {
            profile.hearts = min(profile.maxHearts, profile.hearts + recovered)
            profile.lastHeartRefillDate = Date()
        }
    }

    private func updateStreakOnLaunch() {
        guard !profile.lastStudyDateKey.isEmpty else { return }
        guard let lastDate = Self.dayFormatter.date(from: profile.lastStudyDateKey) else { return }
        let days = Calendar.current.dateComponents([.day], from: lastDate, to: Date()).day ?? 0
        if days > 1 {
            profile.streakDays = 0
        }
    }

    private func markStudiedToday() {
        let today = todayKey
        if profile.lastStudyDateKey != today {
            if let lastDate = Self.dayFormatter.date(from: profile.lastStudyDateKey),
               let days = Calendar.current.dateComponents([.day], from: lastDate, to: Date()).day,
               days == 1 {
                profile.streakDays += 1
            } else if profile.streakDays == 0 {
                profile.streakDays = 1
            }
            profile.lastStudyDateKey = today
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
}
