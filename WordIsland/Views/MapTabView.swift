import SwiftUI

/// 闯关主地图：1–6 年级 6 大英语海岛 · 24 单元 · 72 关（支持单元词卡预习与美/英音速切）
struct MapTabView: View {
    @EnvironmentObject private var store: AppStore
    let onStartMode: (QuizMode) -> Void

    @State private var showGradePicker: Bool = false
    @State private var previewUnit: EnglishUnit? = nil
    @State private var showNoHeartsAlert: Bool = false

    private var grade: GradeLevel { store.selectedGrade }
    private var accentColor: Color { Color(hex: grade.accentHex) }
    private var deepColor: Color { Color(hex: grade.deepHex) }
    private var warmTint: Bool { store.profile.eyeCare.warmTintEnabled }

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.canvas(warmTint: warmTint).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    topStatusBar
                    islandHeroBanner
                    dailyAndEbbinghausStrip

                    let units = CurriculumCatalog.units(for: grade)
                    ForEach(units) { unit in
                        unitSection(unit: unit)
                    }

                    Spacer().frame(height: 36)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }
        }
        .sheet(isPresented: $showGradePicker) {
            GradePickerSheet(selectedGrade: grade) { picked in
                store.selectedGrade = picked
                SoundManager.shared.playTap()
                HapticsManager.shared.lightTap()
                showGradePicker = false
            }
        }
        .sheet(item: $previewUnit) { unit in
            UnitVocabPreviewSheet(unit: unit)
                .environmentObject(store)
        }
        .alert("红心体力暂时用完啦 ❤️", isPresented: $showNoHeartsAlert) {
            Button("去错词营免费回血") {
                if !store.profile.mistakes.isEmpty {
                    onStartMode(.mistakeCamp)
                } else {
                    store.restoreHearts(3)
                }
            }
            Button("波比送你 2 颗心") {
                store.restoreHearts(2)
                SoundManager.shared.playParrotChirp()
            }
            Button("稍后再来", role: .cancel) {}
        } message: {
            Text("每 15 分钟会自动恢复 1 颗红心，也可以去「错词消除营」复习或让波比为你加油回血哦！")
        }
    }

    // MARK: - 顶部状态栏

    private var topStatusBar: some View {
        HStack(spacing: 8) {
            Button {
                SoundManager.shared.playTap()
                showGradePicker = true
            } label: {
                HStack(spacing: 6) {
                    Text(grade.badgeEmoji)
                    Text(grade.shortTitle)
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(accentColor)
                )
            }

            // 美音 / 英音一键切换
            Button {
                let next: AccentPreference = store.profile.accent == .us ? .uk : .us
                store.setAccent(next)
                SoundManager.shared.playTap()
                SpeechService.shared.speak("Hello!", accent: next, slow: store.profile.slowSpeechForKids)
            } label: {
                Text(store.profile.accent.shortLabel)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(AppTheme.card(warmTint: warmTint))
                            .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1.5))
                    )
            }

            Spacer()

            statPill(icon: "flame.fill", value: "\(store.profile.streakDays)", color: AppTheme.orange)
            statPill(icon: "heart.fill", value: "\(store.profile.hearts)", color: AppTheme.coral)
            statPill(icon: "star.fill", value: "\(store.profile.coins)", color: AppTheme.goldDeep)
        }
    }

    private func statPill(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(AppTheme.card(warmTint: warmTint))
                .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1.2))
        )
    }

    // MARK: - 岛屿头部横幅

    private var islandHeroBanner: some View {
        let progress = store.gradeProgress(for: grade)
        return ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [accentColor, deepColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: accentColor.opacity(0.28), radius: 14, x: 0, y: 6)

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(grade.cefrLevel)
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(deepColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.white.opacity(0.92)))

                        Text("新课标 + Phonics")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                    }

                    Text("\(grade.badgeEmoji) \(grade.islandName)")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)

                    Text(grade.subtitle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))

                    HStack(spacing: 8) {
                        ProgressView(value: Double(progress.cleared), total: Double(max(progress.total, 1)))
                            .tint(AppTheme.gold)
                            .frame(width: 110)
                        Text("已通关 \(progress.cleared)/\(progress.total)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 2)
                }

                Spacer()

                ParrotMascotView(
                    size: 86,
                    mood: .idle,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )
            }
            .padding(18)
        }
    }

    // MARK: - 今日目标 & 艾宾浩斯智能复习条

    private var dailyAndEbbinghausStrip: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("🎯 今日英语目标")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        Spacer()
                        Text("\(store.todayQuestions) / \(store.profile.dailyGoalQuestions) 题")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.tealDeep)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(hex: 0xE2EEF2))
                            Capsule()
                                .fill(LinearGradient(colors: [AppTheme.teal, AppTheme.sky], startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * min(1.0, CGFloat(store.todayQuestions) / CGFloat(max(1, store.profile.dailyGoalQuestions))))
                        }
                    }
                    .frame(height: 10)
                }
            }
            .islandCard(cornerRadius: 18, padding: 14, warmTint: warmTint)

            // 艾宾浩斯黄金复习入口条
            let dueCount = store.dueReviewCards.count
            if dueCount > 0 {
                Button {
                    SoundManager.shared.playTap()
                    onStartMode(.ebbinghausReview)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(AppTheme.violet.opacity(0.16)).frame(width: 42, height: 42)
                            Text("🧠").font(.system(size: 20))
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("艾宾浩斯黄金复习 · \(dueCount) 词待巩固")
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(AppTheme.textPrimary)
                            Text("当前记忆保留率 \(store.averageRetentionPercent)% · 趁热复习记得最牢")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        Spacer()

                        Text("去复习")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(AppTheme.violet))
                    }
                    .islandCard(cornerRadius: 18, padding: 12, warmTint: warmTint)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 单元与蜿蜒闯关节点

    private func unitSection(unit: EnglishUnit) -> some View {
        VStack(spacing: 16) {
            // 单元标题卡片（带「词卡预习」按钮）
            HStack(spacing: 12) {
                Text(unit.emoji)
                    .font(.system(size: 30))
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(accentColor.opacity(0.14)))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Unit \(unit.orderInGrade)")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(accentColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(accentColor.opacity(0.13)))
                        Text(unit.topicTag)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Text(unit.title)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                    Text(unit.subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                Button {
                    SoundManager.shared.playTap()
                    previewUnit = unit
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("预习词卡")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                    }
                    .foregroundColor(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(accentColor.opacity(0.12))
                    )
                }
            }
            .islandCard(cornerRadius: 22, padding: 14, warmTint: warmTint)

            // 3 个蜿蜒关卡节点
            VStack(spacing: 22) {
                ForEach(Array(unit.stages.enumerated()), id: \.element.id) { idx, stage in
                    let unlocked = store.isStageUnlocked(stage)
                    let earnedStars = store.stars(for: stage.id)
                    let xOffset: CGFloat = idx == 0 ? -42 : (idx == 1 ? 42 : 0)

                    stageNode(stage: stage, unlocked: unlocked, stars: earnedStars)
                        .offset(x: xOffset)
                }
            }
            .padding(.vertical, 6)
        }
    }

    private func stageNode(stage: EnglishStage, unlocked: Bool, stars: Int) -> some View {
        let isCurrent = unlocked && stars == 0
        let fill: Color = !unlocked ? Color(hex: 0xCBD5E1) : (stage.difficulty == .boss ? AppTheme.gold : accentColor)
        let shadow: Color = !unlocked ? Color(hex: 0x94A3B8) : (stage.difficulty == .boss ? AppTheme.goldDeep : deepColor)

        return Button {
            guard unlocked else {
                SoundManager.shared.playWrong()
                HapticsManager.shared.warning()
                return
            }
            if store.profile.hearts <= 0 {
                showNoHeartsAlert = true
                return
            }
            SoundManager.shared.playTap()
            HapticsManager.shared.mediumTap()
            onStartMode(.stage(stage))
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    if isCurrent {
                        Circle()
                            .stroke(fill.opacity(0.35), lineWidth: 6)
                            .frame(width: 96, height: 96)
                    }

                    // 3D 底座阴影
                    Circle()
                        .fill(shadow)
                        .frame(width: 78, height: 78)
                        .offset(y: 6)

                    // 按钮圆盘
                    Circle()
                        .fill(fill)
                        .frame(width: 78, height: 78)
                        .overlay(
                            Group {
                                if !unlocked {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 26, weight: .bold))
                                        .foregroundColor(.white.opacity(0.85))
                                } else {
                                    Image(systemName: stage.difficulty.badgeSymbol)
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundColor(stage.difficulty == .boss ? AppTheme.textPrimary : .white)
                                }
                            }
                        )
                }

                // 星级展示
                HStack(spacing: 3) {
                    ForEach(1...3, id: \.self) { starIdx in
                        Image(systemName: starIdx <= stars ? "star.fill" : "star")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(starIdx <= stars ? AppTheme.gold : Color(hex: 0xCBD5E1))
                    }
                }

                VStack(spacing: 1) {
                    Text(stage.title)
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(unlocked ? AppTheme.textPrimary : AppTheme.textSecondary)
                    Text(stage.difficulty.label)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 年级岛屿切换弹窗

struct GradePickerSheet: View {
    let selectedGrade: GradeLevel
    let onSelect: (GradeLevel) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(GradeLevel.allCases) { g in
                        let isSelected = g == selectedGrade
                        Button {
                            onSelect(g)
                        } label: {
                            HStack(spacing: 14) {
                                Text(g.badgeEmoji)
                                    .font(.system(size: 32))
                                    .frame(width: 54, height: 54)
                                    .background(Circle().fill(Color(hex: g.accentHex).opacity(0.16)))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 8) {
                                        Text("\(g.shortTitle) · \(g.islandName)")
                                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(g.cefrLevel)
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(hex: g.deepHex))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(Color(hex: g.accentHex).opacity(0.15)))
                                    }
                                    Text(g.subtitle)
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundColor(AppTheme.textSecondary)
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 24))
                                        .foregroundColor(Color(hex: g.accentHex))
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .stroke(isSelected ? Color(hex: g.accentHex) : AppTheme.border, lineWidth: isSelected ? 2.5 : 1.5)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.canvasCool.ignoresSafeArea())
            .navigationTitle("选择小学年级岛屿")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - 单元词汇自然拼读预习弹窗（点词即读）

struct UnitVocabPreviewSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let unit: EnglishUnit

    var body: some View {
        let words = WordBankData.words(forUnit: unit.id)
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Text("点击任意词卡即可听纯正\(store.profile.accent.shortLabel)朗读，查看自然拼读拆音与例句！")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(words) { word in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                Text(word.emoji)
                                    .font(.system(size: 32))
                                    .frame(width: 50, height: 50)
                                    .background(Circle().fill(AppTheme.teal.opacity(0.12)))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(word.word)
                                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(word.phonetic)
                                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    Text("\(word.partOfSpeech) \(word.meaning)")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundColor(AppTheme.tealDeep)
                                }

                                Spacer()

                                Button {
                                    SpeechService.shared.speak(word.word, accent: store.profile.accent, slow: false)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 38, height: 38)
                                        .background(Circle().fill(AppTheme.teal))
                                }

                                Button {
                                    SpeechService.shared.speak(word.word, accent: store.profile.accent, slow: true)
                                } label: {
                                    Text("🐢")
                                        .font(.system(size: 16))
                                        .frame(width: 36, height: 36)
                                        .background(Circle().fill(AppTheme.sky.opacity(0.16)))
                                }
                            }

                            // 自然拼读色块拆解
                            HStack(spacing: 6) {
                                ForEach(Array(word.chunks.enumerated()), id: \.offset) { _, chunk in
                                    Text(chunk.text)
                                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(AppTheme.phonicsColor(for: chunk.kind))
                                        )
                                }
                                Spacer()
                            }

                            // 例句点读
                            Button {
                                SpeechService.shared.speak(word.exampleEn, accent: store.profile.accent, slow: store.profile.slowSpeechForKids)
                            } label: {
                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "quote.opening")
                                        .font(.system(size: 11))
                                        .foregroundColor(AppTheme.sky)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(word.exampleEn)
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(word.exampleZh)
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill")
                                        .foregroundColor(AppTheme.sky)
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppTheme.canvasCool)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        .islandCard(cornerRadius: 20, padding: 14)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.canvasCool.ignoresSafeArea())
            .navigationTitle("\(unit.emoji) \(unit.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        SpeechService.shared.stop()
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
        }
        .onDisappear {
            SpeechService.shared.stop()
        }
    }
}
