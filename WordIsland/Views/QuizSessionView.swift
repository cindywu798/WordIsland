import SwiftUI

/// 全功能英语学习答题页（听音辨词 / 图词速配 / 自然拼读 / 积木拼词 / 开口跟读 / 情景对话 / 连词成句 / 60s词王）
struct QuizSessionView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var vm: QuizSessionViewModel
    @ObservedObject private var speech = SpeechService.shared
    @ObservedObject private var recognizer = SpeechRecognizerService.shared

    init(mode: QuizMode, store: AppStore) {
        _vm = StateObject(wrappedValue: QuizSessionViewModel(mode: mode, store: store))
    }

    private var warmTint: Bool { store.profile.eyeCare.warmTintEnabled }

    var body: some View {
        ZStack {
            AppTheme.canvas(warmTint: warmTint).ignoresSafeArea()

            if vm.isFinished {
                sessionSummaryView
            } else if let question = vm.currentQuestion {
                VStack(spacing: 0) {
                    topHeader

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            questionKindBadge(question)
                            questionContent(for: question)

                            if vm.showHint && !vm.isSubmitted {
                                hintBubble(question.hintZh)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }

                    bottomActionArea(for: question)
                }
            }
        }
        .onDisappear {
            vm.stopTimers()
        }
    }

    // MARK: - 顶部进度条与体力/计时器

    private var topHeader: some View {
        HStack(spacing: 10) {
            Button {
                SpeechService.shared.stop()
                SpeechRecognizerService.shared.stopListening()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(AppTheme.card(warmTint: warmTint)))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xDCEAF0))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.teal, AppTheme.sky],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(max(0.05, vm.progressFraction)))
                        .animation(.spring(response: 0.35), value: vm.progressFraction)
                }
            }
            .frame(height: 12)

            if vm.currentCombo >= 2 {
                HStack(spacing: 3) {
                    Text("🔥")
                    Text("x\(vm.currentCombo)")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(AppTheme.orangeDeep)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(hex: 0xFFF2DE)))
            }

            if vm.mode.isTimedBlitz {
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .foregroundColor(vm.blitzSecondsRemaining <= 10 ? AppTheme.coral : AppTheme.skyDeep)
                    Text("\(vm.blitzSecondsRemaining)s")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(vm.blitzSecondsRemaining <= 10 ? AppTheme.coral : AppTheme.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(AppTheme.card(warmTint: warmTint)))
            } else if vm.mode.usesHearts {
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .foregroundColor(AppTheme.coral)
                    Text("\(store.profile.hearts)")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(AppTheme.card(warmTint: warmTint)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func questionKindBadge(_ q: EnglishQuestion) -> some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: q.kind.badgeIcon)
                    .font(.system(size: 12, weight: .bold))
                Text(q.kind.badgeTitle)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
            }
            .foregroundColor(AppTheme.tealDeep)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(AppTheme.teal.opacity(0.14)))

            Spacer()

            if !vm.mode.isTimedBlitz && !vm.isSubmitted {
                Button {
                    withAnimation(.spring()) {
                        vm.showHint.toggle()
                    }
                    SoundManager.shared.playTap()
                } label: {
                    HStack(spacing: 4) {
                        Text("🦜")
                        Text("波比提示")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(AppTheme.orangeDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppTheme.orange.opacity(0.14)))
                }
            }
        }
    }

    // MARK: - 7 大题型路由

    @ViewBuilder
    private func questionContent(for q: EnglishQuestion) -> some View {
        switch q.kind {
        case .listenAndChoose:
            listenAndChooseView(q)
        case .meaningToWord:
            meaningToWordView(q)
        case .phonicsDecode:
            phonicsDecodeView(q)
        case .wordBuilder:
            tileBuilderView(q, isSentence: false)
        case .speakAloud:
            speakAloudView(q)
        case .dialogueChoice:
            dialogueChoiceView(q)
        case .sentenceOrder:
            tileBuilderView(q, isSentence: true)
        }
    }

    // MARK: - 1. 听音辨词

    private func listenAndChooseView(_ q: EnglishQuestion) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 14) {
                Text(q.promptTitle)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 14) {
                    Button {
                        vm.speakPrompt(slow: false)
                        HapticsManager.shared.lightTap()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "speaker.wave.3.fill")
                                .font(.system(size: 24, weight: .bold))
                            AudioWaveBars(isActive: speech.isSpeaking, color: .white)
                        }
                        .frame(width: 170)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: AppTheme.sky, shadow: AppTheme.skyDeep, cornerRadius: 22))

                    Button {
                        vm.speakPrompt(slow: true)
                        HapticsManager.shared.lightTap()
                    } label: {
                        VStack(spacing: 2) {
                            Text("🐢").font(.system(size: 20))
                            Text("慢速").font(.system(size: 11, weight: .heavy, design: .rounded))
                        }
                        .frame(width: 56)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: Color(hex: 0xE0F2FE), shadow: Color(hex: 0xBAE6FD), foreground: AppTheme.skyDeep, cornerRadius: 18))
                }

                Text(q.promptSubtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .islandCard(warmTint: warmTint)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(q.options) { option in
                    choiceCard(option: option, question: q, showSubtitle: true)
                }
            }
        }
    }

    // MARK: - 2. 图词速配

    private func meaningToWordView(_ q: EnglishQuestion) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Text(q.emoji)
                    .font(.system(size: 62))
                Text(q.promptTitle)
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Text(q.promptSubtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .islandCard(padding: 20, warmTint: warmTint)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(q.options) { option in
                    choiceCard(option: option, question: q, showSubtitle: true)
                }
            }
        }
    }

    // MARK: - 3. 自然拼读拆音补全

    private func phonicsDecodeView(_ q: EnglishQuestion) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Text(q.emoji).font(.system(size: 38))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(q.promptTitle)
                            .font(.system(size: 19, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        if let phonetic = q.phonetic {
                            Text(phonetic)
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .foregroundColor(AppTheme.tealDeep)
                        }
                    }
                    Spacer()
                    Button {
                        vm.speakPrompt(slow: false)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(AppTheme.teal))
                    }
                }

                // 自然拼读彩色音块拆分栏
                HStack(spacing: 8) {
                    ForEach(Array(q.phonicsChunks.enumerated()), id: \.offset) { idx, chunk in
                        let isHidden = idx == q.hiddenChunkIndex
                        let revealed = vm.isSubmitted ? q.correctAnswer : vm.selectedOptionText
                        PhonicsChunkPill(
                            chunk: chunk,
                            isHidden: isHidden,
                            revealedAnswer: isHidden ? revealed : nil
                        )
                    }
                }
                .padding(.vertical, 8)

                Text(q.promptSubtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .islandCard(warmTint: warmTint)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(q.options) { option in
                    choiceCard(option: option, question: q, showSubtitle: false)
                }
            }
        }
    }

    // MARK: - 4 & 7. 积木拼词 & 连词成句

    private func tileBuilderView(_ q: EnglishQuestion, isSentence: Bool) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Text(q.emoji).font(.system(size: 38))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(q.promptTitle)
                            .font(.system(size: isSentence ? 18 : 22, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        Text(q.promptSubtitle)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                    Button {
                        vm.speakPrompt(slow: false)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(AppTheme.sky))
                    }
                }
            }
            .islandCard(warmTint: warmTint)

            // 拼装槽位区
            VStack(spacing: 10) {
                HStack {
                    Text(isSentence ? "点击下方词语积木组成句子" : "已拼出的字母（点已放字母可撤回）")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    if !vm.placedTiles.isEmpty && !vm.isSubmitted {
                        Button("清空重拼") {
                            vm.clearPlacedTiles()
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.coral)
                    }
                }

                if vm.placedTiles.isEmpty {
                    Text(isSentence ? "这里会显示你拼出的完整英语句子…" : String(repeating: "_ ", count: q.expectedTiles.count))
                        .font(.system(size: isSentence ? 15 : 24, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        .frame(maxWidth: .infinity, minHeight: 58)
                } else {
                    FlowWrapLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(vm.placedTiles) { tile in
                            Button {
                                vm.tapPlacedTile(tile)
                            } label: {
                                Text(tile.text)
                                    .font(.system(size: isSentence ? 16 : 22, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, isSentence ? 14 : 13)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(vm.isSubmitted ? (vm.isCurrentCorrect ? AppTheme.green : AppTheme.coral) : AppTheme.teal)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                }
            }
            .islandCard(cornerRadius: 20, padding: 14, warmTint: warmTint)

            // 候选积木池
            FlowWrapLayout(spacing: 9, lineSpacing: 10) {
                ForEach(vm.availableTiles) { tile in
                    Button {
                        vm.tapAvailableTile(tile)
                    } label: {
                        Text(tile.text)
                            .font(.system(size: isSentence ? 16 : 22, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(minWidth: isSentence ? 44 : 44)
                            .padding(.horizontal, isSentence ? 14 : 10)
                            .padding(.vertical, 11)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color(hex: 0xCBDCE4))
                                        .offset(y: 4)
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color.white)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(AppTheme.border, lineWidth: 1.5)
                                        )
                                }
                            )
                            .padding(.bottom, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
        }
    }

    // MARK: - 5. 麦克风开口跟读评测

    private func speakAloudView(_ q: EnglishQuestion) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                Text(q.emoji).font(.system(size: 46))

                Text(q.promptTitle)
                    .font(.system(size: q.promptTitle.count > 16 ? 22 : 30, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                if let phonetic = q.phonetic, q.promptTitle.count <= 16 {
                    Text(phonetic)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .foregroundColor(AppTheme.tealDeep)
                }

                if let zh = q.dialoguePromptZh {
                    Text(zh)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }

                // 音块参考条
                if !q.phonicsChunks.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(Array(q.phonicsChunks.enumerated()), id: \.offset) { _, chunk in
                            Text(chunk.text)
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppTheme.phonicsColor(for: chunk.kind)))
                        }
                    }
                }

                // 示范发音按钮组
                HStack(spacing: 12) {
                    Button {
                        vm.speakPrompt(slow: false)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "speaker.wave.2.fill")
                            Text("先听示范")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.skyDeep)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.sky.opacity(0.14)))
                    }

                    Button {
                        vm.speakPrompt(slow: true)
                    } label: {
                        HStack(spacing: 6) {
                            Text("🐢")
                            Text("慢速跟读")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.tealDeep)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(AppTheme.teal.opacity(0.14)))
                    }
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .islandCard(padding: 20, warmTint: warmTint)

            // 麦克风收音评测卡片
            VStack(spacing: 14) {
                if recognizer.isRecording {
                    AudioWaveBars(isActive: true, level: max(0.35, recognizer.audioLevel), color: AppTheme.coral)
                    Text(recognizer.transcript.isEmpty ? "正在聆听你的英语声音…" : "听到你说：\"\(recognizer.transcript)\"")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.coralDeep)
                        .multilineTextAlignment(.center)
                } else if let eval = vm.lastPronunciation {
                    HStack(spacing: 6) {
                        ForEach(1...3, id: \.self) { starIdx in
                            Image(systemName: starIdx <= eval.stars ? "star.fill" : "star")
                                .font(.system(size: 24))
                                .foregroundColor(starIdx <= eval.stars ? AppTheme.gold : Color(hex: 0xCBD5E1))
                        }
                    }
                    Text("发音得分 \(eval.score) 分")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(eval.passed ? AppTheme.greenDeep : AppTheme.orangeDeep)
                    if !eval.recognizedText.isEmpty {
                        Text("识别结果：\"\(eval.recognizedText)\"")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Text(eval.feedbackZh)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                        .multilineTextAlignment(.center)
                } else {
                    Text(recognizer.statusMessage.isEmpty ? "点击下方麦克风，大声朗读上面的英语！" : recognizer.statusMessage)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                if !vm.isSubmitted {
                    Button {
                        vm.toggleRecording()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: recognizer.isRecording ? "stop.circle.fill" : "mic.fill")
                                .font(.system(size: 22, weight: .bold))
                            Text(recognizer.isRecording ? "读完啦，点此评分" : "点击开始开口跟读")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        ChunkyButtonStyle(
                            fill: recognizer.isRecording ? AppTheme.orange : AppTheme.coral,
                            shadow: recognizer.isRecording ? AppTheme.orangeDeep : AppTheme.coralDeep,
                            cornerRadius: 22
                        )
                    )

                    Button {
                        vm.speakPrompt(slow: false)
                        vm.completeSpeakingByListenPractice()
                    } label: {
                        Text("现在不方便出声？点击切换「静音听读打卡」")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(.vertical, 4)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .islandCard(warmTint: warmTint)
        }
    }

    // MARK: - 6. 情景对话气泡

    private func dialogueChoiceView(_ q: EnglishQuestion) -> some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(q.emoji) 情景：\(q.dialogueScene ?? "英语小剧场")")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.violetDeep)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(AppTheme.violet.opacity(0.14)))
                    Spacer()
                    Button {
                        vm.speakPrompt(slow: false)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "speaker.wave.2.fill")
                            Text("重听对话")
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.skyDeep)
                    }
                }

                // 对方气泡
                HStack(alignment: .top, spacing: 10) {
                    Text(q.dialogueSpeakerEmoji ?? "🦜")
                        .font(.system(size: 32))
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(AppTheme.sky.opacity(0.15)))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(q.dialogueSpeaker ?? "Bobi")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(q.promptTitle)
                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundColor(AppTheme.textPrimary)
                            if let zh = q.dialoguePromptZh {
                                Text(zh)
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color(hex: 0xEBF8FF))
                        )
                    }
                }

                // 我的回答提示气泡
                HStack {
                    Spacer()
                    Text("👇 你会怎么用英语回复呢？")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.tealDeep)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppTheme.teal.opacity(0.12)))
                }
            }
            .islandCard(warmTint: warmTint)

            VStack(spacing: 11) {
                ForEach(q.options) { option in
                    choiceCard(option: option, question: q, showSubtitle: false, fullWidth: true)
                }
            }
        }
    }

    // MARK: - 通用选项卡片

    private func choiceCard(
        option: QuizOption,
        question: EnglishQuestion,
        showSubtitle: Bool,
        fullWidth: Bool = false
    ) -> some View {
        let isSelected = vm.selectedOptionText == option.title
        let isCorrectChoice = option.title.caseInsensitiveCompare(question.correctAnswer) == .orderedSame

        let borderColor: Color = {
            if vm.isSubmitted {
                if isCorrectChoice { return AppTheme.green }
                if isSelected && !isCorrectChoice { return AppTheme.coral }
            }
            return isSelected ? AppTheme.sky : AppTheme.border
        }()

        let bgColor: Color = {
            if vm.isSubmitted {
                if isCorrectChoice { return Color(hex: 0xECFDF5) }
                if isSelected && !isCorrectChoice { return Color(hex: 0xFEF2F2) }
            }
            return AppTheme.card(warmTint: warmTint)
        }()

        return Button {
            vm.selectChoice(option)
        } label: {
            Group {
                if fullWidth {
                    HStack(spacing: 10) {
                        Text(option.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if vm.isSubmitted && isCorrectChoice {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(AppTheme.green)
                        } else if vm.isSubmitted && isSelected && !isCorrectChoice {
                            Image(systemName: "xmark.circle.fill").foregroundColor(AppTheme.coral)
                        }
                    }
                    .padding(15)
                } else {
                    VStack(spacing: 6) {
                        if !option.emoji.isEmpty {
                            Text(option.emoji).font(.system(size: 32))
                        }
                        Text(option.title)
                            .font(.system(size: 19, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        if showSubtitle && !option.subtitle.isEmpty {
                            Text(option.subtitle)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 88)
                    .padding(10)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(bgColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(borderColor, lineWidth: vm.isSubmitted && (isCorrectChoice || isSelected) ? 2.5 : 1.5)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(vm.isSubmitted)
    }

    // MARK: - 波比提示与底部操作区

    private func hintBubble(_ hint: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("🦜").font(.system(size: 26))
            VStack(alignment: .leading, spacing: 3) {
                Text("波比小贴士")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.orangeDeep)
                Text(hint)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(hex: 0xFFF7E6))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.orange.opacity(0.45), lineWidth: 1.5))
        )
    }

    @ViewBuilder
    private func bottomActionArea(for q: EnglishQuestion) -> some View {
        if vm.isSubmitted && !vm.mode.isTimedBlitz {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: vm.isCurrentCorrect ? "checkmark.circle.fill" : "lightbulb.fill")
                        .font(.system(size: 22))
                        .foregroundColor(vm.isCurrentCorrect ? AppTheme.greenDeep : AppTheme.coralDeep)
                    Text(vm.isCurrentCorrect ? "太棒啦！回答正确 🎉" : "差一点点，记住正确表达哦 💡")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundColor(vm.isCurrentCorrect ? AppTheme.greenDeep : AppTheme.coralDeep)
                    Spacer()
                    Button {
                        vm.speakPrompt(slow: false)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .foregroundColor(AppTheme.skyDeep)
                            .padding(8)
                            .background(Circle().fill(Color.white))
                    }
                }

                Text(q.explanationZh)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)

                Button {
                    vm.nextStep()
                } label: {
                    Text(vm.currentIndex + 1 < vm.questions.count ? "继续下一题" : "查看本局收获")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(
                    ChunkyButtonStyle(
                        fill: vm.isCurrentCorrect ? AppTheme.green : AppTheme.coral,
                        shadow: vm.isCurrentCorrect ? AppTheme.greenDeep : AppTheme.coralDeep
                    )
                )
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(vm.isCurrentCorrect ? Color(hex: 0xE7F9E2) : Color(hex: 0xFFECEC))
                    .ignoresSafeArea(edges: .bottom)
            )
        } else if (q.kind == .wordBuilder || q.kind == .sentenceOrder) && !vm.isSubmitted {
            VStack {
                Button {
                    vm.submitBuilderAnswer()
                } label: {
                    Text("确认提交")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(
                    ChunkyButtonStyle(
                        fill: vm.canSubmitBuilder ? AppTheme.green : Color(hex: 0xCBD5E1),
                        shadow: vm.canSubmitBuilder ? AppTheme.greenDeep : Color(hex: 0x94A3B8)
                    )
                )
                .disabled(!vm.canSubmitBuilder)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    // MARK: - 结算页

    private var sessionSummaryView: some View {
        let accuracy = vm.answeredCount > 0 ? Int((Double(vm.correctCount) / Double(vm.answeredCount) * 100.0).rounded()) : 0
        return ScrollView {
            VStack(spacing: 20) {
                Spacer().frame(height: 20)

                ParrotMascotView(
                    size: 136,
                    mood: vm.isOutOfHearts ? .thinking : .cheering,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )

                Text(vm.isOutOfHearts ? "红心耗尽啦，去错词营回血再战！" : "冒险完成！Awesome! 🎉")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                if case .stage = vm.mode, !vm.isOutOfHearts {
                    HStack(spacing: 12) {
                        ForEach(1...3, id: \.self) { idx in
                            Image(systemName: idx <= vm.earnedStars ? "star.fill" : "star")
                                .font(.system(size: 40))
                                .foregroundColor(idx <= vm.earnedStars ? AppTheme.gold : Color(hex: 0xCBD5E1))
                        }
                    }
                }

                // 统计网格
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    summaryCard(title: "答对题数", value: "\(vm.correctCount) / \(vm.answeredCount)", emoji: "✅", color: AppTheme.green)
                    summaryCard(title: "正确率", value: "\(accuracy)%", emoji: "🎯", color: AppTheme.sky)
                    summaryCard(title: "获得星星币", value: "+\(vm.earnedCoins)", emoji: "⭐️", color: AppTheme.goldDeep)
                    summaryCard(title: "波比经验", value: "+\(vm.earnedXP) XP", emoji: "🦜", color: AppTheme.violet)
                }

                if vm.heartsRestored > 0 {
                    Text("❤️ 错词消除奖励：已免费恢复 \(vm.heartsRestored) 颗红心！")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.coralDeep)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color(hex: 0xFFECEC)))
                }

                Text("🧠 已自动更新艾宾浩斯遗忘曲线，下次黄金复习点会自动提醒你哦！")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)

                Button {
                    dismiss()
                } label: {
                    Text("返回语趣岛")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ChunkyButtonStyle(fill: AppTheme.teal, shadow: AppTheme.tealDeep))
                .padding(.top, 8)
            }
            .padding(20)
        }
    }

    private func summaryCard(title: String, value: String, emoji: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(emoji).font(.system(size: 26))
            Text(value)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .islandCard(cornerRadius: 20, padding: 14, warmTint: warmTint)
    }
}
