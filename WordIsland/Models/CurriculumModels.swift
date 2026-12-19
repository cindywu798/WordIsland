import Foundation

/// 1–6 年级小学英语课程体系（对接 2022 中国新课标 / 人教版 PEP + 自然拼读 Phonics）
enum GradeLevel: Int, CaseIterable, Identifiable, Codable {
    case grade1 = 1
    case grade2 = 2
    case grade3 = 3
    case grade4 = 4
    case grade5 = 5
    case grade6 = 6

    var id: Int { rawValue }

    var shortTitle: String {
        switch self {
        case .grade1: return "一年级"
        case .grade2: return "二年级"
        case .grade3: return "三年级"
        case .grade4: return "四年级"
        case .grade5: return "五年级"
        case .grade6: return "六年级"
        }
    }

    var islandName: String {
        switch self {
        case .grade1: return "字母彩虹岛"
        case .grade2: return "拼读奇趣岛"
        case .grade3: return "校园对话岛"
        case .grade4: return "生活探险岛"
        case .grade5: return "奇境语法岛"
        case .grade6: return "环球演讲岛"
        }
    }

    var subtitle: String {
        switch self {
        case .grade1: return "26字母音 · 色彩数字 · 萌宠问候"
        case .grade2: return "CVC短元音 · 食物家庭 · 身体文具"
        case .grade3: return "魔法E/组合音 · 校园教室 · 玩具方位"
        case .grade4: return "四季天气 · 时间作息 · 农场衣橱"
        case .grade5: return "课程才艺 · 进行时态 · 节日自然"
        case .grade6: return "交通问路 · 过去/将来时 · 比较与梦想"
        }
    }

    var cefrLevel: String {
        switch self {
        case .grade1: return "Pre-A1 启蒙"
        case .grade2: return "Pre-A1 拼读"
        case .grade3: return "A1 入门"
        case .grade4: return "A1 进阶"
        case .grade5: return "A1+ 拓展"
        case .grade6: return "A2 小升初"
        }
    }

    var badgeEmoji: String {
        switch self {
        case .grade1: return "🌈"
        case .grade2: return "🧩"
        case .grade3: return "🎒"
        case .grade4: return "☀️"
        case .grade5: return "🧭"
        case .grade6: return "🌍"
        }
    }

    var accentHex: UInt {
        switch self {
        case .grade1: return 0x10B981 // Emerald Mint
        case .grade2: return 0xFF8A2B // Sunny Orange
        case .grade3: return 0x1CB0F6 // Sky Blue
        case .grade4: return 0xF59E0B // Amber Gold
        case .grade5: return 0x8B5CF6 // Violet
        case .grade6: return 0xEC4899 // Coral Rose
        }
    }

    var deepHex: UInt {
        switch self {
        case .grade1: return 0x059669
        case .grade2: return 0xD96B12
        case .grade3: return 0x0E8AC8
        case .grade4: return 0xC97D06
        case .grade5: return 0x6D3AD6
        case .grade6: return 0xC62A77
        }
    }
}

/// 自然拼读音素块分类（用于色彩高亮教学）
enum PhonicsChunkKind: String, Codable, Hashable {
    case consonant  // 辅音
    case vowel      // 短/单元音
    case digraph    // 双字母辅音组合 (sh, ch, th, ph, ng...)
    case magicE     // 魔法不发音 e / 长元音组合
    case blend      // 辅音连缀 / r控元音 / 元音组合
    case syllable   // 多音节拆分块
}

struct PhonicsChunk: Identifiable, Hashable, Codable {
    var id: String { "\(text)_\(kind.rawValue)_\(soundHint)" }
    let text: String
    let kind: PhonicsChunkKind
    let soundHint: String

    init(_ text: String, _ kind: PhonicsChunkKind, _ soundHint: String = "") {
        self.text = text
        self.kind = kind
        self.soundHint = soundHint
    }
}

/// 单词与自然拼读卡
struct VocabWord: Identifiable, Hashable, Codable {
    let id: String
    let unitId: String
    let grade: Int
    let word: String
    let phonetic: String
    let meaning: String
    let partOfSpeech: String
    let emoji: String
    let chunks: [PhonicsChunk]
    let exampleEn: String
    let exampleZh: String
}

/// 情景对话题目素材
struct DialogueItem: Identifiable, Hashable, Codable {
    let id: String
    let unitId: String
    let grade: Int
    let sceneTitle: String
    let sceneEmoji: String
    let speakerName: String
    let speakerEmoji: String
    let promptEn: String
    let promptZh: String
    let correctReplyEn: String
    let correctReplyZh: String
    let distractorsEn: [String]
    let tipZh: String
}

/// 句型积木/语法连词成句素材
struct SentencePuzzle: Identifiable, Hashable, Codable {
    let id: String
    let unitId: String
    let grade: Int
    let meaningZh: String
    let tokens: [String]
    let grammarTipZh: String
    let emoji: String

    var fullSentence: String {
        var result = ""
        for token in tokens {
            if token == "?" || token == "." || token == "!" || token == "," {
                result += token
            } else if result.isEmpty {
                result = token
            } else {
                result += " " + token
            }
        }
        return result
    }
}

/// 自然拼读实验室规则卡
struct PhonicsExample: Identifiable, Hashable, Codable {
    var id: String { word }
    let word: String
    let meaning: String
    let emoji: String
    let highlight: String
}

struct PhonicsRule: Identifiable, Hashable, Codable {
    let id: String
    let category: String
    let pattern: String
    let ipa: String
    let ruleTitle: String
    let tipZh: String
    let examples: [PhonicsExample]
}

enum StageDifficulty: Int, CaseIterable, Codable {
    case starter = 1
    case challenger = 2
    case boss = 3

    var label: String {
        switch self {
        case .starter: return "听说启蒙"
        case .challenger: return "拼读进阶"
        case .boss: return "岛主试炼"
        }
    }

    var badgeSymbol: String {
        switch self {
        case .starter: return "ear.fill"
        case .challenger: return "puzzlepiece.fill"
        case .boss: return "crown.fill"
        }
    }
}

struct EnglishStage: Identifiable, Hashable {
    let id: String
    let unitId: String
    let grade: Int
    let stageIndex: Int
    let title: String
    let subtitle: String
    let difficulty: StageDifficulty
    let questionCount: Int
    let rewardCoins: Int
    let rewardXP: Int
}

struct EnglishUnit: Identifiable, Hashable {
    let id: String
    let grade: Int
    let orderInGrade: Int
    let title: String
    let subtitle: String
    let topicTag: String
    let emoji: String
    let stages: [EnglishStage]
}

enum CurriculumCatalog {
    static let allUnits: [EnglishUnit] = [
        // MARK: - 一年级 · 字母彩虹岛
        makeUnit(id: "g1_u1", grade: 1, order: 1, title: "字母拼读 A–M", subtitle: "认识前半字母与核心自然拼读音", topicTag: "字母启蒙", emoji: "🍎"),
        makeUnit(id: "g1_u2", grade: 1, order: 2, title: "字母拼读 N–Z", subtitle: "掌握后半字母发音与首音联想", topicTag: "字母启蒙", emoji: "🐯"),
        makeUnit(id: "g1_u3", grade: 1, order: 3, title: "数字与彩虹颜色", subtitle: "1–10 英文数数与缤纷色彩词", topicTag: "色彩数字", emoji: "🌈"),
        makeUnit(id: "g1_u4", grade: 1, order: 4, title: "你好与萌宠动物", subtitle: "礼貌打招呼与可爱小动物", topicTag: "日常交际", emoji: "🐼"),

        // MARK: - 二年级 · 拼读奇趣岛
        makeUnit(id: "g2_u1", grade: 2, order: 1, title: "CVC 短元音拼读", subtitle: "a/e/i/o/u 短元音见词能读", topicTag: "核心拼读", emoji: "🐱"),
        makeUnit(id: "g2_u2", grade: 2, order: 2, title: "美味水果与食物", subtitle: "超市与餐桌高频饮食英语", topicTag: "饮食健康", emoji: "🍓"),
        makeUnit(id: "g2_u3", grade: 2, order: 3, title: "我的温暖家庭", subtitle: "介绍爸爸妈妈与亲爱的家人", topicTag: "温馨家庭", emoji: "👨‍👩‍👧‍👦"),
        makeUnit(id: "g2_u4", grade: 2, order: 4, title: "书包与身体部位", subtitle: "常用学习文具与五官身体", topicTag: "校园生活", emoji: "🎒"),

        // MARK: - 三年级 · 校园对话岛
        makeUnit(id: "g3_u1", grade: 3, order: 1, title: "双字母与魔法 E", subtitle: "sh/ch/th 与 a_e/i_e/o_e 长元音", topicTag: "进阶拼读", emoji: "✨"),
        makeUnit(id: "g3_u2", grade: 3, order: 2, title: "校园与多彩教室", subtitle: "教室设施、人物与校园场所", topicTag: "PEP三上", emoji: "🏫"),
        makeUnit(id: "g3_u3", grade: 3, order: 3, title: "可爱玩具与方位", subtitle: "in / on / under 空间方位表达", topicTag: "PEP三下", emoji: "🤖"),
        makeUnit(id: "g3_u4", grade: 3, order: 4, title: "数字 11–20 与问答", subtitle: "数量询问 How many 与日常对话", topicTag: "情景口语", emoji: "🎈"),

        // MARK: - 四年级 · 生活探险岛
        makeUnit(id: "g4_u1", grade: 4, order: 1, title: "天气与四季变化", subtitle: "播报天气与春夏秋冬特征", topicTag: "PEP四下", emoji: "⛅️"),
        makeUnit(id: "g4_u2", grade: 4, order: 2, title: "时间与作息日常", subtitle: "几点了？一日三餐与校园作息", topicTag: "时间管理", emoji: "⏰"),
        makeUnit(id: "g4_u3", grade: 4, order: 3, title: "快乐农场与蔬果", subtitle: "农场动物、新鲜蔬菜与单复数", topicTag: "自然探索", emoji: "🚜"),
        makeUnit(id: "g4_u4", grade: 4, order: 4, title: "时尚衣橱与购物", subtitle: "服饰搭配与询价购物对话", topicTag: "生活实战", emoji: "👕"),

        // MARK: - 五年级 · 奇境语法岛
        makeUnit(id: "g5_u1", grade: 5, order: 1, title: "星期、课程与才艺", subtitle: "一周课表与个人兴趣特长表达", topicTag: "PEP五上", emoji: "🎨"),
        makeUnit(id: "g5_u2", grade: 5, order: 2, title: "现在进行时大闯关", subtitle: "动词 -ing 变形与正在发生的动作", topicTag: "核心时态", emoji: "🏃"),
        makeUnit(id: "g5_u3", grade: 5, order: 3, title: "十二个月与节日", subtitle: "月份拼写、生日与中外传统节日", topicTag: "文化视野", emoji: "🎂"),
        makeUnit(id: "g5_u4", grade: 5, order: 4, title: "自然公园与生态", subtitle: "山水风景与 There be 句型运用", topicTag: "自然生态", emoji: "🏞️"),

        // MARK: - 六年级 · 环球演讲岛
        makeUnit(id: "g6_u1", grade: 6, order: 1, title: "交通出行与问路", subtitle: "出行方式、城市地标与指路表达", topicTag: "PEP六上", emoji: "🚇"),
        makeUnit(id: "g6_u2", grade: 6, order: 2, title: "一般过去时探秘", subtitle: "规则/不规则动词过去式讲述假期", topicTag: "核心时态", emoji: "📸"),
        makeUnit(id: "g6_u3", grade: 6, order: 3, title: "比较级与职业梦想", subtitle: "形容词比较级与未来理想职业", topicTag: "小升初重点", emoji: "🚀"),
        makeUnit(id: "g6_u4", grade: 6, order: 4, title: "将来时与环保未来", subtitle: "be going to 计划与地球守护演说", topicTag: "毕业冲刺", emoji: "🌍")
    ]

    static func units(for grade: GradeLevel) -> [EnglishUnit] {
        allUnits.filter { $0.grade == grade.rawValue }
    }

    static func unit(by id: String) -> EnglishUnit? {
        allUnits.first { $0.id == id }
    }

    static var allStages: [EnglishStage] {
        allUnits.flatMap { $0.stages }
    }

    static func stage(by id: String) -> EnglishStage? {
        allStages.first { $0.id == id }
    }

    private static func makeUnit(
        id: String,
        grade: Int,
        order: Int,
        title: String,
        subtitle: String,
        topicTag: String,
        emoji: String
    ) -> EnglishUnit {
        let stages: [EnglishStage] = [
            EnglishStage(
                id: "\(id)_s1",
                unitId: id,
                grade: grade,
                stageIndex: 1,
                title: "第 1 关 · 听说启蒙",
                subtitle: "听音辨词 + 自然拼读 + 开口跟读",
                difficulty: .starter,
                questionCount: 6,
                rewardCoins: 25,
                rewardXP: 35
            ),
            EnglishStage(
                id: "\(id)_s2",
                unitId: id,
                grade: grade,
                stageIndex: 2,
                title: "第 2 关 · 拼词句型",
                subtitle: "积木拼词 + 情景对话 + 拼读拆音",
                difficulty: .challenger,
                questionCount: 7,
                rewardCoins: 35,
                rewardXP: 50
            ),
            EnglishStage(
                id: "\(id)_s3",
                unitId: id,
                grade: grade,
                stageIndex: 3,
                title: "第 3 关 · 岛主试炼",
                subtitle: "全能听说读写 Boss 挑战",
                difficulty: .boss,
                questionCount: 8,
                rewardCoins: 55,
                rewardXP: 75
            )
        ]
        return EnglishUnit(
            id: id,
            grade: grade,
            orderInGrade: order,
            title: title,
            subtitle: subtitle,
            topicTag: topicTag,
            emoji: emoji,
            stages: stages
        )
    }
}
