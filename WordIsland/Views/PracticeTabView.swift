import SwiftUI

/// 练习营：艾宾浩斯智能复习 + 60 秒闪电词王 + 自然拼读实验室（Phonics Lab）+ 错词消除营
struct PracticeTabView: View {
    @EnvironmentObject private var store: AppStore
    let onStartMode: (QuizMode) -> Void

    @State private var selectedPhonicsCategory: String = WordBankData.phonicsCategories.first ?? "短元音 CVC"
    @State private var blitzGrade: GradeLevel = .grade1

    private var warmTint: Bool { store.profile.eyeCare.warmTintEnabled }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerBar
                ebbinghausCard
                wordBlitzCard
                phonicsLabSection
                mistakeCampSection
                Spacer().frame(height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .background(AppTheme.canvas(warmTint: warmTint).ignoresSafeArea())
        .onAppear {
            blitzGrade = store.selectedGrade
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("英语全能练习营")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Text("科学遗忘曲线复习 · 自然拼读实验室 · 闪电词王")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
        }
    }

    // MARK: - 1. 艾宾浩斯智能复习

    private var ebbinghausCard: some View {
        let dueCount = store.dueReviewCards.count
        let totalWords = store.profile.reviewCards.count
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [AppTheme.violet, Color(hex: 0x6366F1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 54, height: 54)
                    Text("🧠").font(.system(size: 28))
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("艾宾浩斯智能复习")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        if dueCount > 0 {
                            Text("\(dueCount) 词到期")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(AppTheme.coral))
                        }
                    }
                    Text("按 10分 → 1天 → 2天 → 4天 → 7天 → 15天 黄金间隔巩固")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            // 记忆指标条
            HStack(spacing: 10) {
                miniMetric(title: "平均记忆率", value: "\(store.averageRetentionPercent)%", color: AppTheme.violet)
                miniMetric(title: "已收录词汇", value: "\(totalWords) 词", color: AppTheme.skyDeep)
                miniMetric(title: "深度牢记", value: "\(store.masteredWordCount) 词", color: AppTheme.greenDeep)
            }

            Button {
                SoundManager.shared.playTap()
                onStartMode(.ebbinghausReview)
            } label: {
                HStack {
                    Image(systemName: "sparkles")
                    Text(dueCount > 0 ? "立即复习到期单词（\(dueCount) 词）" : "巩固当前年级高频词")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(fill: AppTheme.violet, shadow: AppTheme.violetDeep))
        }
        .islandCard(warmTint: warmTint)
    }

    private func miniMetric(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.canvas(warmTint: warmTint))
        )
    }

    // MARK: - 2. 60 秒闪电词王挑战

    private var wordBlitzCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [AppTheme.orange, AppTheme.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 54, height: 54)
                    Text("⚡️").font(.system(size: 28))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("60 秒闪电词王挑战")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("极速听音+看义抢答，最高纪录：\(store.profile.bestBlitzScore) 题 🏆")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.orangeDeep)
                }
            }

            // 年级速选胶囊
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(GradeLevel.allCases) { g in
                        let selected = blitzGrade == g
                        Button {
                            blitzGrade = g
                            SoundManager.shared.playTap()
                        } label: {
                            Text("\(g.badgeEmoji) \(g.shortTitle)")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(selected ? .white : AppTheme.textPrimary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule().fill(selected ? Color(hex: g.accentHex) : AppTheme.canvas(warmTint: warmTint))
                                )
                        }
                    }
                }
            }

            Button {
                SoundManager.shared.playTap()
                onStartMode(.wordBlitz(blitzGrade))
            } label: {
                HStack {
                    Image(systemName: "bolt.fill")
                    Text("开始 \(blitzGrade.shortTitle) 60 秒挑战")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(fill: AppTheme.orange, shadow: AppTheme.orangeDeep))
        }
        .islandCard(warmTint: warmTint)
    }

    // MARK: - 3. 自然拼读实验室（Phonics Lab）

    private var phonicsLabSection: some View {
        let rules = WordBankData.phonicsRules.filter { $0.category == selectedPhonicsCategory }

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("🧪 自然拼读实验室 (Phonics Lab)")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("点任意例词立即发音，掌握「见词能读、听音能写」秘诀")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }
                Spacer()
            }

            // 5 大拼读分类切换
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WordBankData.phonicsCategories, id: \.self) { category in
                        let selected = category == selectedPhonicsCategory
                        Button {
                            selectedPhonicsCategory = category
                            SoundManager.shared.playTap()
                        } label: {
                            Text(category)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(selected ? .white : AppTheme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule().fill(selected ? AppTheme.teal : AppTheme.canvas(warmTint: warmTint))
                                )
                        }
                    }
                }
            }

            // 规则卡片列表
            ForEach(rules) { rule in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Text(rule.pattern)
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppTheme.teal)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(rule.ruleTitle)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .foregroundColor(AppTheme.textPrimary)
                                Text(rule.ipa)
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundColor(AppTheme.tealDeep)
                            }
                            Text(rule.tipZh)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }

                    // 4 个点读例词按钮
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(rule.examples) { ex in
                            Button {
                                SpeechService.shared.speak(ex.word, accent: store.profile.accent, slow: store.profile.slowSpeechForKids)
                                HapticsManager.shared.lightTap()
                            } label: {
                                HStack(spacing: 8) {
                                    Text(ex.emoji).font(.system(size: 20))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(ex.word)
                                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                                            .foregroundColor(AppTheme.textPrimary)
                                        Text(ex.meaning)
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(AppTheme.sky)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppTheme.canvas(warmTint: warmTint))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(AppTheme.card(warmTint: warmTint))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.border, lineWidth: 1.2))
                )
            }

            Button {
                SoundManager.shared.playTap()
                onStartMode(.phonicsDrill(category: selectedPhonicsCategory))
            } label: {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("开始「\(selectedPhonicsCategory)」拼读特训")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(fill: AppTheme.teal, shadow: AppTheme.tealDeep))
        }
        .islandCard(warmTint: warmTint)
    }

    // MARK: - 4. 错词消除营

    private var mistakeCampSection: some View {
        let mistakes = store.profile.mistakes
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🩹 智能错词消除营")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Text(mistakes.isEmpty ? "暂无错词 ✨" : "待消灭 \(mistakes.count) 词")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundColor(mistakes.isEmpty ? AppTheme.greenDeep : AppTheme.coralDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(mistakes.isEmpty ? Color(hex: 0xE7F9E2) : Color(hex: 0xFFECEC)))
            }

            if mistakes.isEmpty {
                Text("太棒啦！目前错词本干干净净，答错的单词会自动收录到这里，消灭错词还能免费恢复红心哦 ❤️")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            } else {
                ForEach(mistakes.prefix(4)) { record in
                    HStack(spacing: 10) {
                        Text(record.emoji).font(.system(size: 24))
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(record.word)
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .foregroundColor(AppTheme.textPrimary)
                                if !record.phonetic.isEmpty {
                                    Text(record.phonetic)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }
                            Text(record.meaning)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                        Button {
                            SpeechService.shared.speak(record.word, accent: store.profile.accent, slow: true)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .foregroundColor(AppTheme.sky)
                                .padding(8)
                                .background(Circle().fill(AppTheme.sky.opacity(0.12)))
                        }
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.canvas(warmTint: warmTint))
                    )
                }

                Button {
                    SoundManager.shared.playTap()
                    onStartMode(.mistakeCamp)
                } label: {
                    HStack {
                        Image(systemName: "heart.fill")
                        Text("消灭错词 · 免费恢复红心与星星币")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(ChunkyButtonStyle(fill: AppTheme.coral, shadow: AppTheme.coralDeep))
            }
        }
        .islandCard(warmTint: warmTint)
    }
}
