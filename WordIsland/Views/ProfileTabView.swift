import SwiftUI

/// 成长馆：荣誉档案、1–6 年级进度、12 枚勋章、护眼时长看板与带安全门锁的「家长成长中心」
struct ProfileTabView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showParentGate: Bool = false
    @State private var showParentCenter: Bool = false

    private var warmTint: Bool { store.profile.eyeCare.warmTintEnabled }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerCard
                eyeCareStatusBanner
                gradeMasterySection
                achievementsSection
                parentCenterEntryButton
                Spacer().frame(height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .background(AppTheme.canvas(warmTint: warmTint).ignoresSafeArea())
        .sheet(isPresented: $showParentGate) {
            ParentGateSheet {
                showParentGate = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showParentCenter = true
                }
            }
        }
        .sheet(isPresented: $showParentCenter) {
            ParentCenterSheet()
                .environmentObject(store)
        }
    }

    // MARK: - 顶部成长名片

    private var headerCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ParrotMascotView(
                    size: 76,
                    mood: .idle,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text("语趣岛小探险家")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("当前主岛：\(store.selectedGrade.shortTitle) · \(store.selectedGrade.islandName)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                    Text("发音设置：\(store.profile.accent.label) \(store.profile.slowSpeechForKids ? "· 慢速童声" : "")")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.tealDeep)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                metricBox(title: "累计答题", value: "\(store.profile.totalQuestionsAnswered)", color: AppTheme.skyDeep)
                metricBox(title: "开口跟读", value: "\(store.profile.totalSpokenCompleted) 次", color: AppTheme.coral)
                metricBox(title: "综合正确率", value: "\(store.overallAccuracyPercent)%", color: AppTheme.greenDeep)
                metricBox(title: "连续打卡", value: "\(store.profile.streakDays) 天", color: AppTheme.orangeDeep)
            }
        }
        .islandCard(warmTint: warmTint)
    }

    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.canvas(warmTint: warmTint))
        )
    }

    // MARK: - 护眼与今日用眼看板

    private var eyeCareStatusBanner: some View {
        let mins = max(1, store.todayStudyMinutes)
        let limitText = store.profile.eyeCare.dailyLimitMinutes > 0 ? "/ \(store.profile.eyeCare.dailyLimitMinutes) 分钟" : "（无上限）"
        return HStack(spacing: 12) {
            Text("🌿")
                .font(.system(size: 28))
                .frame(width: 48, height: 48)
                .background(Circle().fill(AppTheme.green.opacity(0.15)))

            VStack(alignment: .leading, spacing: 3) {
                Text("今日护眼学习时长：\(mins) 分钟 \(limitText)")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Text("每学习 \(store.profile.eyeCare.reminderIntervalMinutes) 分钟将自动触发 20 秒远眺护眼提醒")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
        }
        .islandCard(cornerRadius: 20, padding: 14, warmTint: warmTint)
    }

    // MARK: - 1–6 年级进度

    private var gradeMasterySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🏝️ 小学 1–6 年级海岛征服度")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            ForEach(GradeLevel.allCases) { g in
                let prog = store.gradeProgress(for: g)
                VStack(spacing: 5) {
                    HStack {
                        Text("\(g.badgeEmoji) \(g.shortTitle) · \(g.islandName)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        Spacer()
                        Text("\(prog.cleared) / \(prog.total) 关")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(hex: g.deepHex))
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(hex: 0xE2EEF2))
                            Capsule()
                                .fill(Color(hex: g.accentHex))
                                .frame(width: geo.size.width * CGFloat(prog.cleared) / CGFloat(max(1, prog.total)))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .islandCard(warmTint: warmTint)
    }

    // MARK: - 12 枚荣誉勋章

    private var achievementsSection: some View {
        let badges = store.achievements
        let unlockedCount = badges.filter { $0.isUnlocked }.count

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🏅 荣誉勋章墙")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Text("\(unlockedCount) / \(badges.count)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.goldDeep)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(badges) { badge in
                    VStack(spacing: 5) {
                        Text(badge.emoji)
                            .font(.system(size: 28))
                            .opacity(badge.isUnlocked ? 1.0 : 0.28)
                            .saturation(badge.isUnlocked ? 1.0 : 0.0)
                        Text(badge.title)
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(badge.isUnlocked ? AppTheme.textPrimary : AppTheme.textSecondary)
                            .lineLimit(1)
                        Text(badge.subtitle)
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 96)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(badge.isUnlocked ? Color(hex: 0xFFFBEB) : AppTheme.canvas(warmTint: warmTint))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(badge.isUnlocked ? AppTheme.gold : AppTheme.border, lineWidth: 1.2)
                            )
                    )
                }
            }
        }
        .islandCard(warmTint: warmTint)
    }

    // MARK: - 家长成长报告入口

    private var parentCenterEntryButton: some View {
        Button {
            SoundManager.shared.playTap()
            showParentGate = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text("家长成长报告与护眼防沉迷中心")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                    Text("查看四维听说拼写报告 · 设置每日时长 · 护眼暖色与语音")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .opacity(0.9)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ChunkyButtonStyle(fill: Color(hex: 0x1E293B), shadow: Color(hex: 0x0F172A)))
    }
}

// MARK: - 家长安全验证门锁（乘法心算防误触）

struct ParentGateSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onUnlocked: () -> Void

    @State private var a: Int = Int.random(in: 12...18)
    @State private var b: Int = Int.random(in: 4...8)
    @State private var inputText: String = ""
    @State private var wrongHint: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("🔒 家长身份验证")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)

                Text("请输入下方算式的答案以进入家长成长报告与护眼控制面板：")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Text("\(a) × \(b) = ?")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.tealDeep)

                TextField("请输入计算结果", text: $inputText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(wrongHint ? AppTheme.coral : AppTheme.border, lineWidth: 2))
                    )
                    .frame(maxWidth: 220)

                if wrongHint {
                    Text("答案不对哦，请再算一次")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.coral)
                }

                Button {
                    if Int(inputText.trimmingCharacters(in: .whitespaces)) == a * b {
                        SoundManager.shared.playCorrect(combo: 1)
                        onUnlocked()
                    } else {
                        wrongHint = true
                        SoundManager.shared.playWrong()
                    }
                } label: {
                    Text("验证进入")
                        .frame(maxWidth: 220)
                }
                .buttonStyle(ChunkyButtonStyle(fill: AppTheme.teal, shadow: AppTheme.tealDeep))

                Spacer()
            }
            .padding(.top, 36)
            .padding(.horizontal, 24)
            .background(AppTheme.canvasCool.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 家长成长报告与护眼控制中心

struct ParentCenterSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var showResetConfirm: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    weeklyActivityChart
                    fourDimensionSkillsCard
                    ebbinghausReportCard
                    eyeCareControlsCard
                    voiceAndGeneralSettingsCard
                    resetDangerCard
                }
                .padding(16)
            }
            .background(AppTheme.canvasCool.ignoresSafeArea())
            .navigationTitle("家长成长与护眼中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
            .alert("确认重置全部学习记录？", isPresented: $showResetConfirm) {
                Button("取消", role: .cancel) {}
                Button("确认清空", role: .destructive) {
                    store.resetAllProgress()
                }
            } message: {
                Text("将清空全部闯关星级、艾宾浩斯词汇记录、错词本与小鹦鹉波比的装扮进度，且不可恢复。")
            }
        }
    }

    // 1. 近 7 天学习柱状图
    private var weeklyActivityChart: some View {
        let days = store.last7DaysActivity()
        let maxVal = max(10, days.map { $0.questions }.max() ?? 10)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("📊 近 7 天英语学习趋势")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Text("今日 \(store.todayQuestions) 题 · \(max(1, store.todayStudyMinutes)) 分钟")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.tealDeep)
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    let ratio = CGFloat(day.questions) / CGFloat(maxVal)
                    VStack(spacing: 6) {
                        Text("\(day.questions)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(day.label == "今天" ? AppTheme.teal : AppTheme.sky.opacity(0.65))
                            .frame(height: max(10, 100 * ratio))
                        Text(day.label)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 140, alignment: .bottom)
        }
        .islandCard()
    }

    // 2. 听说拼读四维能力图谱
    private var fourDimensionSkillsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🎯 英语四维核心能力评估")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            ForEach(SkillDimension.allCases) { dim in
                let stat = store.skillStat(for: dim)
                let pct = stat.attempted > 0 ? Int((stat.accuracy * 100.0).rounded()) : 0
                VStack(spacing: 5) {
                    HStack {
                        Image(systemName: dim.icon)
                            .foregroundColor(AppTheme.tealDeep)
                        Text(dim.title)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textPrimary)
                        Spacer()
                        Text(stat.attempted > 0 ? "\(pct)%（\(stat.correct)/\(stat.attempted)）" : "待开始练习")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(hex: 0xE2EEF2))
                            Capsule()
                                .fill(AppTheme.teal)
                                .frame(width: geo.size.width * CGFloat(stat.accuracy))
                        }
                    }
                    .frame(height: 9)
                }
            }
        }
        .islandCard()
    }

    // 3. 艾宾浩斯词汇记忆报告
    private var ebbinghausReportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("🧠 艾宾浩斯词汇保留报告")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            HStack(spacing: 10) {
                reportPill(title: "平均记忆保留率", value: "\(store.averageRetentionPercent)%", color: AppTheme.violet)
                reportPill(title: "巩固中词汇", value: "\(store.learningWordCount)", color: AppTheme.orangeDeep)
                reportPill(title: "已牢记词汇", value: "\(store.masteredWordCount)", color: AppTheme.greenDeep)
            }
        }
        .islandCard()
    }

    private func reportPill(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.canvasCool))
    }

    // 4. 护眼与学习时长守护设置
    private var eyeCareControlsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("🌿 护眼与防沉迷时长控制")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            Toggle(isOn: Binding(
                get: { store.profile.eyeCare.eyeCareEnabled },
                set: {
                    var cfg = store.profile.eyeCare
                    cfg.eyeCareEnabled = $0
                    store.updateEyeCare(cfg)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("开启 20-20-20 护眼远眺提醒")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("学习满定时长自动弹出远眺休息屏")
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .tint(AppTheme.green)

            Toggle(isOn: Binding(
                get: { store.profile.eyeCare.warmTintEnabled },
                set: {
                    var cfg = store.profile.eyeCare
                    cfg.warmTintEnabled = $0
                    store.updateEyeCare(cfg)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("护眼暖纸背景模式")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("柔和米黄纸感底色，减少刺眼蓝白反光")
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .tint(AppTheme.orange)

            VStack(alignment: .leading, spacing: 6) {
                Text("单次护眼休息间隔")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                Picker("单次护眼间隔", selection: Binding(
                    get: { store.profile.eyeCare.reminderIntervalMinutes },
                    set: {
                        var cfg = store.profile.eyeCare
                        cfg.reminderIntervalMinutes = $0
                        store.updateEyeCare(cfg)
                    }
                )) {
                    Text("15 分钟").tag(15)
                    Text("20 分钟（推荐）").tag(20)
                    Text("30 分钟").tag(30)
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("每日学习时长上限")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                Picker("每日时长上限", selection: Binding(
                    get: { store.profile.eyeCare.dailyLimitMinutes },
                    set: {
                        var cfg = store.profile.eyeCare
                        cfg.dailyLimitMinutes = $0
                        store.updateEyeCare(cfg)
                    }
                )) {
                    Text("20分").tag(20)
                    Text("30分").tag(30)
                    Text("45分").tag(45)
                    Text("60分").tag(60)
                    Text("不限").tag(0)
                }
                .pickerStyle(.segmented)
            }

            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    store.triggerEyeRestPreview()
                }
            } label: {
                HStack {
                    Image(systemName: "eye.fill")
                    Text("立即体验 20 秒护眼远眺休息屏")
                }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(AppTheme.greenDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0xE7F9E2)))
            }
        }
        .islandCard()
    }

    // 5. 语音与偏好设置
    private var voiceAndGeneralSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("🔊 英语发音与学习偏好")
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            VStack(alignment: .leading, spacing: 6) {
                Text("默认英语口音")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                Picker("口音", selection: Binding(
                    get: { store.profile.accent },
                    set: { store.setAccent($0) }
                )) {
                    ForEach(AccentPreference.allCases) { accent in
                        Text(accent.label).tag(accent)
                    }
                }
                .pickerStyle(.segmented)
            }

            Toggle("默认慢速童声跟读（适合 1–3 年级）", isOn: Binding(
                get: { store.profile.slowSpeechForKids },
                set: { store.setSlowSpeech($0) }
            ))
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .tint(AppTheme.teal)

            Toggle("激励音效", isOn: Binding(
                get: { store.profile.soundEnabled },
                set: { store.setSoundEnabled($0) }
            ))
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .tint(AppTheme.teal)

            Toggle("触感震动反馈", isOn: Binding(
                get: { store.profile.hapticsEnabled },
                set: { store.setHapticsEnabled($0) }
            ))
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .tint(AppTheme.teal)

            VStack(alignment: .leading, spacing: 6) {
                Text("每日答题目标")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                Picker("每日目标", selection: Binding(
                    get: { store.profile.dailyGoalQuestions },
                    set: { store.setDailyGoal($0) }
                )) {
                    Text("10 题").tag(10)
                    Text("15 题").tag(15)
                    Text("25 题").tag(25)
                    Text("40 题").tag(40)
                }
                .pickerStyle(.segmented)
            }
        }
        .islandCard()
    }

    private var resetDangerCard: some View {
        Button(role: .destructive) {
            showResetConfirm = true
        } label: {
            Text("清空全部学习档案与进度")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(AppTheme.coralDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(hex: 0xFEF2F2))
                )
        }
    }
}
