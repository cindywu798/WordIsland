import Foundation

/// 美式 / 英式发音偏好
enum AccentPreference: String, Codable, CaseIterable, Identifiable {
    case us
    case uk

    var id: String { rawValue }

    var label: String {
        switch self {
        case .us: return "美式发音 🇺🇸"
        case .uk: return "英式发音 🇬🇧"
        }
    }

    var shortLabel: String {
        switch self {
        case .us: return "美音 US"
        case .uk: return "英音 UK"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .us: return "en-US"
        case .uk: return "en-GB"
        }
    }
}

/// 艾宾浩斯遗忘曲线单词复习卡片
struct WordReviewCard: Codable, Identifiable, Hashable {
    var id: String { wordId }
    let wordId: String
    var stage: Int              // 0...7 阶段对应艾宾浩斯间隔
    var correctCount: Int
    var wrongCount: Int
    var lastReviewedAt: Date
    var nextReviewAt: Date

    /// 艾宾浩斯科学复习间隔（秒）:
    /// Stage 0: 立即复习, 1: 10分钟, 2: 1天, 3: 2天, 4: 4天, 5: 7天, 6: 15天, 7: 30天(已牢记)
    static let intervalSeconds: [TimeInterval] = [
        0,
        600,
        86_400,
        86_400 * 2,
        86_400 * 4,
        86_400 * 7,
        86_400 * 15,
        86_400 * 30
    ]

    var isDue: Bool {
        Date() >= nextReviewAt
    }

    var isMastered: Bool {
        stage >= 5
    }

    /// 实时记忆保留率估计（0...100%，遵循艾宾浩斯指数衰减 R = e^(-t/S)）
    var retentionPercent: Int {
        let stabilityDays: Double = [0.15, 0.5, 2.0, 4.5, 9.0, 18.0, 35.0, 65.0][min(max(stage, 0), 7)]
        let elapsedDays = max(0, Date().timeIntervalSince(lastReviewedAt) / 86_400.0)
        let retention = exp(-elapsedDays / stabilityDays)
        return max(12, min(100, Int((retention * 100.0).rounded())))
    }

    var stageLabel: String {
        switch stage {
        case 0: return "初识"
        case 1: return "10分巩固"
        case 2: return "1日复习"
        case 3: return "2日强化"
        case 4: return "4日稳固"
        case 5: return "7日长时"
        case 6: return "15日精通"
        default: return "永久牢记"
        }
    }

    mutating func recordResult(isCorrect: Bool, now: Date = Date()) {
        lastReviewedAt = now
        if isCorrect {
            correctCount += 1
            stage = min(stage + 1, Self.intervalSeconds.count - 1)
        } else {
            wrongCount += 1
            stage = max(0, stage - 2)
        }
        nextReviewAt = now.addingTimeInterval(Self.intervalSeconds[stage])
    }
}

/// 错词本记录
struct MistakeRecord: Codable, Identifiable, Hashable {
    let id: String
    let wordId: String?
    let word: String
    let meaning: String
    let phonetic: String
    let emoji: String
    let grade: Int
    let unitId: String
    let questionKind: QuestionKind
    let hintZh: String
    let createdAt: Date
    var retryCount: Int
}

/// 每日学习档案（用于家长端 7 天柱状图与打卡统计）
struct DailyActivityRecord: Codable, Hashable {
    let dateKey: String
    var questionsAnswered: Int
    var correctCount: Int
    var studySeconds: Int
    var spokenCount: Int

    var studyMinutes: Int {
        max(0, studySeconds / 60)
    }
}

/// 四大能力维度掌握度统计
struct SkillStatEntry: Codable, Equatable {
    var attempted: Int = 0
    var correct: Int = 0

    var accuracy: Double {
        guard attempted > 0 else { return 0 }
        return Double(correct) / Double(attempted)
    }
}

/// 护眼与学习时长守护配置
struct EyeCareSettings: Codable, Equatable {
    var eyeCareEnabled: Bool = true
    var reminderIntervalMinutes: Int = 20   // 15 / 20 / 30 分钟触发 20-20-20 远眺休息
    var dailyLimitMinutes: Int = 45         // 0 = 不限制；20 / 30 / 45 / 60 分钟
    var warmTintEnabled: Bool = false       // 护眼暖纸背景色
}

/// 小鹦鹉波比的可穿戴装扮
struct PetAccessory: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let costCoins: Int
    let description: String

    static let catalog: [PetAccessory] = [
        PetAccessory(id: "glasses", name: "侦探圆眼镜", emoji: "👓", costCoins: 60, description: "查词拆音最拿手"),
        PetAccessory(id: "bowtie", name: "绅士领结", emoji: "🎀", costCoins: 80, description: "英伦演讲小达人"),
        PetAccessory(id: "headset", name: "主播耳机麦", emoji: "🎧", costCoins: 110, description: "纯正听力与跟读标配"),
        PetAccessory(id: "grad_cap", name: "魔法博士帽", emoji: "🎓", costCoins: 150, description: "自然拼读学院认证"),
        PetAccessory(id: "star_cape", name: "星辰探险披风", emoji: "🦸", costCoins: 200, description: "环球语趣岛飞行装备"),
        PetAccessory(id: "gold_crown", name: "词王金皇冠", emoji: "👑", costCoins: 280, description: "小学 1–6 年级单词之王")
    ]
}

/// 波比 5 阶成长进化
enum PetEvolutionStage: Int, CaseIterable {
    case hatchling = 1
    case abcChick = 2
    case phonicsFlier = 3
    case storySpeaker = 4
    case globalExplorer = 5

    var title: String {
        switch self {
        case .hatchling: return "蛋壳雏鹦"
        case .abcChick: return "字母小鹦"
        case .phonicsFlier: return "拼读飞行家"
        case .storySpeaker: return "故事演讲家"
        case .globalExplorer: return "环球语趣王"
        }
    }

    var minXP: Int {
        switch self {
        case .hatchling: return 0
        case .abcChick: return 150
        case .phonicsFlier: return 420
        case .storySpeaker: return 850
        case .globalExplorer: return 1500
        }
    }

    var nextXP: Int? {
        switch self {
        case .hatchling: return 150
        case .abcChick: return 420
        case .phonicsFlier: return 850
        case .storySpeaker: return 1500
        case .globalExplorer: return nil
        }
    }

    static func stage(for xp: Int) -> PetEvolutionStage {
        for stage in Self.allCases.reversed() {
            if xp >= stage.minXP {
                return stage
            }
        }
        return .hatchling
    }
}

/// 12 枚荣誉成就勋章
struct AchievementBadge: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let emoji: String
    let isUnlocked: Bool
}

/// 完整用户持久化档案
struct PlayerProfile: Codable {
    var selectedGradeRaw: Int = 1
    var coins: Int = 90
    var xp: Int = 0
    var hearts: Int = 5
    var maxHearts: Int = 5
    var lastHeartRefillDate: Date = Date()

    var streakDays: Int = 1
    var lastStudyDateKey: String = ""
    var dailyGoalQuestions: Int = 15

    var totalQuestionsAnswered: Int = 0
    var totalCorrectAnswers: Int = 0
    var totalSpokenCompleted: Int = 0
    var bestBlitzScore: Int = 0
    var bestCombo: Int = 0

    // 关卡星级（stageId -> 1...3）
    var stageStars: [String: Int] = [:]

    // 艾宾浩斯词汇卡片（wordId -> WordReviewCard）
    var reviewCards: [String: WordReviewCard] = [:]

    // 错词本
    var mistakes: [MistakeRecord] = []

    // 每日学习记录（yyyy-MM-dd -> DailyActivityRecord）
    var dailyActivity: [String: DailyActivityRecord] = [:]

    // 四维能力统计（SkillDimension.rawValue -> SkillStatEntry）
    var skillStats: [String: SkillStatEntry] = [:]

    // 小鹦鹉波比成长与装扮
    var petName: String = "波比"
    var petXP: Int = 30
    var petFeedCount: Int = 0
    var unlockedAccessories: [String] = ["headset"]
    var equippedAccessories: [String] = ["headset"]

    // 语音、音效与护眼设置
    var accent: AccentPreference = .us
    var slowSpeechForKids: Bool = false
    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var eyeCare: EyeCareSettings = EyeCareSettings()
}
