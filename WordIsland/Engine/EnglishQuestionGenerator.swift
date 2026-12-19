import Foundation

/// 多模态小学英语智能出题引擎（听说、自然拼读、积木拼词、开口跟读、情景对话、连词成句）
enum EnglishQuestionGenerator {

    // MARK: - 1. 岛屿闯关出题（72 关）

    static func generateStageQuestions(for stage: EnglishStage) -> [EnglishQuestion] {
        let unitWords = WordBankData.words(forUnit: stage.unitId).shuffled()
        let gradeWords = WordBankData.words(forGrade: stage.grade)
        let unitDialogues = WordBankData.dialogues(forUnit: stage.unitId)
        let gradeDialogues = WordBankData.dialogues(forGrade: stage.grade)
        let unitPuzzles = WordBankData.puzzles(forUnit: stage.unitId)
        let gradePuzzles = WordBankData.puzzles(forGrade: stage.grade)

        guard !unitWords.isEmpty else { return [] }

        var questions: [EnglishQuestion] = []
        var cursor = 0

        func nextWord() -> VocabWord {
            let item = unitWords[cursor % unitWords.count]
            cursor += 1
            return item
        }

        switch stage.difficulty {
        case .starter:
            // 6 题：听音辨词 x2 + 图词速配 x1 + 自然拼读 x2 + 开口跟读 x1
            questions.append(makeListenAndChoose(word: nextWord(), pool: gradeWords))
            questions.append(makePhonicsDecode(word: nextWord()))
            questions.append(makeMeaningToWord(word: nextWord(), pool: gradeWords))
            questions.append(makeListenAndChoose(word: nextWord(), pool: gradeWords))
            questions.append(makePhonicsDecode(word: nextWord()))
            questions.append(makeSpeakAloudWord(word: nextWord()))

        case .challenger:
            // 7 题：听音辨词 + 自然拼读 + 积木拼词 x2 + 情景对话 + 连词成句 + 开口跟读
            questions.append(makeListenAndChoose(word: nextWord(), pool: gradeWords))
            questions.append(makeWordBuilder(word: nextWord()))
            questions.append(makePhonicsDecode(word: nextWord()))
            if let dialogue = unitDialogues.first ?? gradeDialogues.randomElement() {
                questions.append(makeDialogueChoice(dialogue: dialogue))
            } else {
                questions.append(makeMeaningToWord(word: nextWord(), pool: gradeWords))
            }
            questions.append(makeWordBuilder(word: nextWord()))
            if let puzzle = unitPuzzles.first ?? gradePuzzles.randomElement() {
                questions.append(makeSentenceOrder(puzzle: puzzle))
            } else {
                questions.append(makeListenAndChoose(word: nextWord(), pool: gradeWords))
            }
            questions.append(makeSpeakAloudWord(word: nextWord()))

        case .boss:
            // 8 题：岛主试炼（全题型综合 + 例句跟读）
            questions.append(makeListenAndChoose(word: nextWord(), pool: gradeWords))
            questions.append(makePhonicsDecode(word: nextWord()))
            questions.append(makeWordBuilder(word: nextWord()))
            if let dialogue = unitDialogues.first ?? gradeDialogues.randomElement() {
                questions.append(makeDialogueChoice(dialogue: dialogue))
            } else {
                questions.append(makeMeaningToWord(word: nextWord(), pool: gradeWords))
            }
            questions.append(makeWordBuilder(word: nextWord()))
            if let puzzle = unitPuzzles.first ?? gradePuzzles.randomElement() {
                questions.append(makeSentenceOrder(puzzle: puzzle))
            } else {
                questions.append(makePhonicsDecode(word: nextWord()))
            }
            questions.append(makeMeaningToWord(word: nextWord(), pool: gradeWords))
            questions.append(makeSpeakAloudSentence(word: nextWord()))
        }

        return questions
    }

    // MARK: - 2. 艾宾浩斯智能复习出题

    static func generateEbbinghausQuestions(dueWordIds: [String], fallbackGrade: Int) -> [EnglishQuestion] {
        var words: [VocabWord] = dueWordIds.compactMap { WordBankData.wordsById[$0] }
        if words.count < 6 {
            let extra = WordBankData.words(forGrade: fallbackGrade).shuffled()
            for candidate in extra where !words.contains(candidate) {
                words.append(candidate)
                if words.count >= 6 { break }
            }
        }
        let targetWords = Array(words.prefix(8))
        var result: [EnglishQuestion] = []

        for (index, word) in targetWords.enumerated() {
            let pool = WordBankData.words(forGrade: word.grade)
            switch index % 4 {
            case 0:
                result.append(makeListenAndChoose(word: word, pool: pool))
            case 1:
                result.append(makePhonicsDecode(word: word))
            case 2:
                result.append(makeWordBuilder(word: word))
            default:
                result.append(makeSpeakAloudWord(word: word))
            }
        }
        return result
    }

    // MARK: - 3. 60 秒闪电词王挑战

    static func generateBlitzQuestion(for grade: GradeLevel) -> EnglishQuestion {
        let pool = WordBankData.words(forGrade: grade.rawValue)
        let word = pool.randomElement() ?? WordBankData.allWords[0]
        if Bool.random() {
            return makeListenAndChoose(word: word, pool: pool)
        } else {
            return makeMeaningToWord(word: word, pool: pool)
        }
    }

    // MARK: - 4. 自然拼读特训

    static func generatePhonicsDrillQuestions(category: String) -> [EnglishQuestion] {
        let rules = WordBankData.phonicsRules.filter { $0.category == category }
        let exampleWords = Set(rules.flatMap { $0.examples.map { $0.word.lowercased() } })
        var matched = WordBankData.allWords.filter { exampleWords.contains($0.word.lowercased()) }.shuffled()

        if matched.count < 6 {
            let extra = WordBankData.allWords.filter { $0.chunks.count >= 2 }.shuffled()
            for w in extra where !matched.contains(w) {
                matched.append(w)
                if matched.count >= 6 { break }
            }
        }

        return matched.prefix(6).enumerated().map { idx, word in
            if idx == 5 {
                return makeSpeakAloudWord(word: word)
            } else if idx % 3 == 2 {
                return makeWordBuilder(word: word)
            } else {
                return makePhonicsDecode(word: word)
            }
        }
    }

    // MARK: - 5. 错词消除营出题

    static func generateMistakeCampQuestions(from mistakes: [MistakeRecord]) -> [EnglishQuestion] {
        let targets = Array(mistakes.prefix(6))
        var questions: [EnglishQuestion] = []

        for mistake in targets {
            if let wordId = mistake.wordId, let word = WordBankData.wordsById[wordId] {
                let pool = WordBankData.words(forGrade: word.grade)
                switch mistake.questionKind {
                case .wordBuilder:
                    questions.append(makeWordBuilder(word: word))
                case .phonicsDecode:
                    questions.append(makePhonicsDecode(word: word))
                case .speakAloud:
                    questions.append(makeSpeakAloudWord(word: word))
                default:
                    questions.append(makeListenAndChoose(word: word, pool: pool))
                }
            } else {
                let pool = WordBankData.words(forGrade: mistake.grade)
                if let fallback = pool.first(where: { $0.word.caseInsensitiveCompare(mistake.word) == .orderedSame }) ?? pool.randomElement() {
                    questions.append(makeListenAndChoose(word: fallback, pool: pool))
                }
            }
        }
        return questions
    }

    // MARK: - 单题工厂方法

    static func makeListenAndChoose(word: VocabWord, pool: [VocabWord]) -> EnglishQuestion {
        let distractors = pickDistractors(excluding: word, from: pool, count: 3)
        let options = ([word] + distractors).shuffled().map { item in
            QuizOption(
                id: item.id,
                title: item.word,
                subtitle: item.meaning,
                emoji: item.emoji
            )
        }
        return EnglishQuestion(
            id: "q_listen_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .listenAndChoose,
            dimension: .listening,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: "听一听，波比读的是哪个单词？",
            promptSubtitle: "点击大喇叭可重复听，点慢速按钮听清每个音节",
            speakText: word.word,
            phonetic: word.phonetic,
            emoji: "🎧",
            options: options,
            correctAnswer: word.word,
            phonicsChunks: word.chunks,
            hiddenChunkIndex: nil,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: nil,
            hintZh: "中文意思是「\(word.meaning)」，音标 \(word.phonetic)，再听一次首音哦！",
            explanationZh: "\(word.emoji) \(word.word) \(word.phonetic) — \(word.meaning)\n例句：\(word.exampleEn)（\(word.exampleZh)）"
        )
    }

    static func makeMeaningToWord(word: VocabWord, pool: [VocabWord]) -> EnglishQuestion {
        let distractors = pickDistractors(excluding: word, from: pool, count: 3)
        let options = ([word] + distractors).shuffled().map { item in
            QuizOption(
                id: item.id,
                title: item.word,
                subtitle: item.phonetic,
                emoji: ""
            )
        }
        return EnglishQuestion(
            id: "q_meaning_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .meaningToWord,
            dimension: .spelling,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: "\(word.meaning)",
            promptSubtitle: "请选出对应这个含义的英文单词（\(word.partOfSpeech)）",
            speakText: word.word,
            phonetic: word.phonetic,
            emoji: word.emoji,
            options: options,
            correctAnswer: word.word,
            phonicsChunks: word.chunks,
            hiddenChunkIndex: nil,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: nil,
            hintZh: "这个单词以字母「\(word.word.prefix(1))」开头，一共有 \(word.word.count) 个字母。",
            explanationZh: "\(word.emoji) \(word.word) \(word.phonetic) = \(word.meaning)\n例句：\(word.exampleEn)"
        )
    }

    static func makePhonicsDecode(word: VocabWord) -> EnglishQuestion {
        let chunks = word.chunks
        // 优先隐藏元音/双字母/组合音块，否则隐藏中间块
        let hiddenIndex: Int = {
            if let idx = chunks.firstIndex(where: { $0.kind == .digraph || $0.kind == .blend || $0.kind == .vowel }) {
                return idx
            }
            return chunks.count > 1 ? 1 : 0
        }()

        let targetChunk = chunks.indices.contains(hiddenIndex) ? chunks[hiddenIndex] : PhonicsChunk(word.word, .syllable, "")
        let correctText = targetChunk.text

        let distractorPool: [String] = {
            switch targetChunk.kind {
            case .vowel:
                return ["a", "e", "i", "o", "u"]
            case .digraph:
                return ["sh", "ch", "th", "ck", "ng", "qu", "ph", "wh"]
            case .blend:
                return ["ai", "ee", "ea", "oa", "oo", "ar", "ir", "er", "or", "ow", "bl", "gr", "tr", "cl", "dr", "sw"]
            case .consonant:
                return ["b", "c", "d", "f", "g", "h", "k", "l", "m", "n", "p", "r", "s", "t"]
            case .magicE:
                return ["e", "a", "y", "s"]
            case .syllable:
                return ["er", "en", "ing", "tion", "day", "ter", "ry", "ly", "on", "al", "et", "in", "ar", "ow"]
            }
        }()

        var wrongChoices = distractorPool
            .filter { $0.caseInsensitiveCompare(correctText) != .orderedSame }
            .shuffled()
            .prefix(3)
            .map { $0 }

        // 兜底保证总有 3 个干扰项
        let fallbackExtras = ["a", "e", "i", "o", "sh", "ch", "ee", "ar"]
        for extra in fallbackExtras where wrongChoices.count < 3 {
            if extra.caseInsensitiveCompare(correctText) != .orderedSame && !wrongChoices.contains(extra) {
                wrongChoices.append(extra)
            }
        }

        let options = ([correctText] + wrongChoices).shuffled().map { chunkText in
            QuizOption(id: chunkText, title: chunkText, subtitle: "", emoji: "")
        }

        let chunkGuide = chunks.map { "\($0.text)(\($0.soundHint))" }.joined(separator: " + ")

        return EnglishQuestion(
            id: "q_phonics_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .phonicsDecode,
            dimension: .phonics,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: "自然拼读补全：\(word.meaning)",
            promptSubtitle: "听发音，补全发光空格处的拼读音块！",
            speakText: word.word,
            phonetic: word.phonetic,
            emoji: word.emoji,
            options: options,
            correctAnswer: correctText,
            phonicsChunks: chunks,
            hiddenChunkIndex: hiddenIndex,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: nil,
            hintZh: "缺掉的音块发音提示是 \(targetChunk.soundHint.isEmpty ? word.phonetic : targetChunk.soundHint)，听听整个词的拼读节奏！",
            explanationZh: "拼读拆解：\(chunkGuide)\n完整单词：\(word.word)（\(word.meaning)）"
        )
    }

    static func makeWordBuilder(word: VocabWord) -> EnglishQuestion {
        let letters = word.word.map { String($0) }
        // 高年级或较短单词额外加入 2 个干扰字母，1–2 年级不加过多干扰保持成就感
        let extraCount = word.grade <= 2 ? 1 : 2
        let alphabet = ["a", "e", "i", "o", "u", "r", "s", "t", "n", "l", "c", "p"]
        let distractors = alphabet
            .filter { !word.word.lowercased().contains($0) }
            .shuffled()
            .prefix(extraCount)

        let pool = (letters + distractors).shuffled()

        return EnglishQuestion(
            id: "q_build_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .wordBuilder,
            dimension: .spelling,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: "积木拼单词：\(word.meaning)",
            promptSubtitle: "按顺序点击字母积木，拼出正确的英文单词",
            speakText: word.word,
            phonetic: word.phonetic,
            emoji: word.emoji,
            options: [],
            correctAnswer: word.word,
            phonicsChunks: word.chunks,
            hiddenChunkIndex: nil,
            tilePool: pool,
            expectedTiles: letters,
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: nil,
            hintZh: "首字母是「\(letters.first ?? "")」，末字母是「\(letters.last ?? "")」，试试跟着音节拼读：\(word.chunks.map { $0.text }.joined(separator: "-"))",
            explanationZh: "太棒啦！\(word.word) \(word.phonetic) = \(word.meaning)\n例句：\(word.exampleEn)"
        )
    }

    static func makeSpeakAloudWord(word: VocabWord) -> EnglishQuestion {
        return EnglishQuestion(
            id: "q_speak_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .speakAloud,
            dimension: .speaking,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: word.word,
            promptSubtitle: "先听波比示范，再点珊瑚色麦克风大声读出来！",
            speakText: word.word,
            phonetic: word.phonetic,
            emoji: word.emoji,
            options: [],
            correctAnswer: word.word,
            phonicsChunks: word.chunks,
            hiddenChunkIndex: nil,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: word.meaning,
            hintZh: "跟着音节一块一块读：\(word.chunks.map { "\($0.text)" }.joined(separator: " · "))（\(word.phonetic)）",
            explanationZh: "口语打卡成功！\(word.word) — \(word.meaning)\n地道例句：\(word.exampleEn)"
        )
    }

    static func makeSpeakAloudSentence(word: VocabWord) -> EnglishQuestion {
        return EnglishQuestion(
            id: "q_speaksent_\(word.id)_\(UUID().uuidString.prefix(5))",
            kind: .speakAloud,
            dimension: .speaking,
            grade: word.grade,
            unitId: word.unitId,
            wordId: word.id,
            promptTitle: word.exampleEn,
            promptSubtitle: "岛主口语秀！跟着示范朗读完整英语句子",
            speakText: word.exampleEn,
            phonetic: word.phonetic,
            emoji: word.emoji,
            options: [],
            correctAnswer: word.exampleEn,
            phonicsChunks: [],
            hiddenChunkIndex: nil,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: word.exampleZh,
            hintZh: "不用着急，先点「慢速示范」跟读两遍再开口！",
            explanationZh: "超赞的整句表达！\n\(word.exampleEn)\n（\(word.exampleZh)）"
        )
    }

    static func makeDialogueChoice(dialogue: DialogueItem) -> EnglishQuestion {
        let options = ([dialogue.correctReplyEn] + dialogue.distractorsEn).shuffled().map { reply in
            QuizOption(id: reply, title: reply, subtitle: "", emoji: "")
        }

        return EnglishQuestion(
            id: "q_dlg_\(dialogue.id)_\(UUID().uuidString.prefix(5))",
            kind: .dialogueChoice,
            dimension: .listening,
            grade: dialogue.grade,
            unitId: dialogue.unitId,
            wordId: nil,
            promptTitle: dialogue.promptEn,
            promptSubtitle: "选择最自然地道的英语回复",
            speakText: dialogue.promptEn,
            phonetic: nil,
            emoji: dialogue.sceneEmoji,
            options: options,
            correctAnswer: dialogue.correctReplyEn,
            phonicsChunks: [],
            hiddenChunkIndex: nil,
            tilePool: [],
            expectedTiles: [],
            dialogueScene: dialogue.sceneTitle,
            dialogueSpeaker: dialogue.speakerName,
            dialogueSpeakerEmoji: dialogue.speakerEmoji,
            dialoguePromptZh: dialogue.promptZh,
            hintZh: dialogue.tipZh,
            explanationZh: "地道回复：\(dialogue.correctReplyEn)\n中文意思：\(dialogue.correctReplyZh)\n小贴士：\(dialogue.tipZh)"
        )
    }

    static func makeSentenceOrder(puzzle: SentencePuzzle) -> EnglishQuestion {
        var shuffledTokens = puzzle.tokens.shuffled()
        if shuffledTokens == puzzle.tokens && puzzle.tokens.count > 1 {
            shuffledTokens.swapAt(0, puzzle.tokens.count - 1)
        }
        return EnglishQuestion(
            id: "q_sent_\(puzzle.id)_\(UUID().uuidString.prefix(5))",
            kind: .sentenceOrder,
            dimension: .spelling,
            grade: puzzle.grade,
            unitId: puzzle.unitId,
            wordId: nil,
            promptTitle: puzzle.meaningZh,
            promptSubtitle: "按正确语序点击词语积木，拼出完整英语句子",
            speakText: puzzle.fullSentence,
            phonetic: nil,
            emoji: puzzle.emoji,
            options: [],
            correctAnswer: puzzle.fullSentence,
            phonicsChunks: [],
            hiddenChunkIndex: nil,
            tilePool: shuffledTokens,
            expectedTiles: puzzle.tokens,
            dialogueScene: nil,
            dialogueSpeaker: nil,
            dialogueSpeakerEmoji: nil,
            dialoguePromptZh: nil,
            hintZh: "开头第一个词是「\(puzzle.tokens.first ?? "")」。\(puzzle.grammarTipZh)",
            explanationZh: "完整句子：\(puzzle.fullSentence)\n语法要点：\(puzzle.grammarTipZh)"
        )
    }

    private static func pickDistractors(excluding target: VocabWord, from pool: [VocabWord], count: Int) -> [VocabWord] {
        var candidates = pool.filter { $0.id != target.id && $0.word.caseInsensitiveCompare(target.word) != .orderedSame }.shuffled()
        if candidates.count < count {
            let extra = WordBankData.allWords.filter { $0.id != target.id }.shuffled()
            candidates.append(contentsOf: extra)
        }
        return Array(candidates.prefix(count))
    }
}
