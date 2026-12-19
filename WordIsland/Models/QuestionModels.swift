import Foundation

/// 英语多模态题型
enum QuestionKind: String, Codable, Hashable {
    case listenAndChoose  // 听音选词
    case meaningToWord    // 看图/看义选词
    case phonicsDecode    // 自然拼读拆音补全
    case wordBuilder      // 积木字母拼词
    case speakAloud       // 麦克风开口跟读评测
    case dialogueChoice   // 情景对话气泡应答
    case sentenceOrder    // 连词成句/句型积木

    var badgeTitle: String {
        switch self {
        case .listenAndChoose: return "听音辨词"
        case .meaningToWord: return "图词速配"
        case .phonicsDecode: return "自然拼读"
        case .wordBuilder: return "积木拼词"
        case .speakAloud: return "开口跟读"
        case .dialogueChoice: return "情景对话"
        case .sentenceOrder: return "连词成句"
        }
    }

    var badgeIcon: String {
        switch self {
        case .listenAndChoose: return "speaker.wave.2.fill"
        case .meaningToWord: return "sparkles"
        case .phonicsDecode: return "waveform.path.ecg"
        case .wordBuilder: return "square.grid.3x2.fill"
        case .speakAloud: return "mic.fill"
        case .dialogueChoice: return "bubble.left.and.bubble.right.fill"
        case .sentenceOrder: return "text.insert"
        }
    }
}

/// 英语听说拼读四大能力维度（用于家长成长报告）
enum SkillDimension: String, Codable, CaseIterable, Identifiable {
    case listening
    case speaking
    case phonics
    case spelling

    var id: String { rawValue }

    var title: String {
        switch self {
        case .listening: return "听力辨音"
        case .speaking: return "口语跟读"
        case .phonics: return "自然拼读"
        case .spelling: return "拼写句型"
        }
    }

    var icon: String {
        switch self {
        case .listening: return "headphones"
        case .speaking: return "mic.fill"
        case .phonics: return "wand.and.stars"
        case .spelling: return "pencil.and.outline"
        }
    }
}

struct QuizOption: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let subtitle: String
    let emoji: String

    init(id: String = UUID().uuidString, title: String, subtitle: String = "", emoji: String = "") {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.emoji = emoji
    }
}

struct EnglishQuestion: Identifiable, Codable {
    let id: String
    let kind: QuestionKind
    let dimension: SkillDimension
    let grade: Int
    let unitId: String
    let wordId: String?

    let promptTitle: String
    let promptSubtitle: String
    let speakText: String
    let phonetic: String?
    let emoji: String

    let options: [QuizOption]
    let correctAnswer: String

    // 自然拼读题专用
    let phonicsChunks: [PhonicsChunk]
    let hiddenChunkIndex: Int?

    // 积木拼词 / 连词成句专用
    let tilePool: [String]
    let expectedTiles: [String]

    // 情景对话专用
    let dialogueScene: String?
    let dialogueSpeaker: String?
    let dialogueSpeakerEmoji: String?
    let dialoguePromptZh: String?

    let hintZh: String
    let explanationZh: String
}

enum QuizMode: Equatable {
    case stage(EnglishStage)
    case ebbinghausReview
    case wordBlitz(GradeLevel)
    case phonicsDrill(category: String)
    case mistakeCamp

    var navigationTitle: String {
        switch self {
        case .stage(let stage):
            return stage.title
        case .ebbinghausReview:
            return "艾宾浩斯智能复习"
        case .wordBlitz(let grade):
            return "\(grade.shortTitle) · 60秒词王"
        case .phonicsDrill(let category):
            return "拼读特训 · \(category)"
        case .mistakeCamp:
            return "错词消除营"
        }
    }

    var usesHearts: Bool {
        switch self {
        case .stage: return true
        default: return false
        }
    }

    var isTimedBlitz: Bool {
        if case .wordBlitz = self { return true }
        return false
    }
}
