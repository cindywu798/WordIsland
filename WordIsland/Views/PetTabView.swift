import SwiftUI

/// 波比小屋：互动英语小鹦鹉养成、英语对话鼓励、5 阶进化与 6 件实时换装
struct PetTabView: View {
    @EnvironmentObject private var store: AppStore

    @State private var mascotMood: MascotMood = .idle
    @State private var speechEn: String = "Hello! Tap me to practice English!"
    @State private var speechZh: String = "你好呀！点一点我，听我说英语鼓励你！"
    @State private var showCoinAlert: Bool = false

    private let cheerPhrases: [(en: String, zh: String)] = [
        ("You are a superstar!", "你真是一位超级小明星！"),
        ("Let's explore Word Island together!", "我们一起探索语趣岛吧！"),
        ("Great job! Keep going!", "做得太棒啦！继续加油！"),
        ("English is super fun!", "学英语超级有趣！"),
        ("Give me a high five!", "和我击个掌吧！"),
        ("Your pronunciation is awesome!", "你的英语发音太赞啦！"),
        ("Practice makes perfect!", "熟能生巧，你每天都在进步！")
    ]

    private var warmTint: Bool { store.profile.eyeCare.warmTintEnabled }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                headerRow
                bobiStageCard
                feedAndEvolutionCard
                wardrobeSection
                Spacer().frame(height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .background(AppTheme.canvas(warmTint: warmTint).ignoresSafeArea())
        .alert("星星币还差一点点 ⭐", isPresented: $showCoinAlert) {
            Button("去闯关赚星星币", role: .cancel) {}
        } message: {
            Text("完成任意英语关卡、艾宾浩斯复习或 60 秒闪电词王挑战，就能收获满满星星币啦！")
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("🦜 波比树屋")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Text("陪你开口说英语的专属海岛伙伴")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "star.fill").foregroundColor(AppTheme.goldDeep)
                Text("\(store.profile.coins)")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(AppTheme.card(warmTint: warmTint)))
        }
    }

    private var bobiStageCard: some View {
        VStack(spacing: 14) {
            // 英语气泡
            VStack(spacing: 4) {
                Text(speechEn)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.tealDeep)
                    .multilineTextAlignment(.center)
                Text(speechZh)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.92))
            )

            // 点击互动小鹦鹉
            Button {
                interactWithBobi()
            } label: {
                ParrotMascotView(
                    size: 164,
                    mood: mascotMood,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                Text("Lv.\(store.petStage.rawValue) \(store.petStage.title)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppTheme.tealDeep))

                Text("点我听英语 🔊")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.tealDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.85)))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xCCFBF1), Color(hex: 0xE0F2FE)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(AppTheme.teal.opacity(0.28), lineWidth: 1.5)
                )
        )
    }

    private var feedAndEvolutionCard: some View {
        let stage = store.petStage
        let currentXP = store.profile.petXP
        let progress: Double = {
            guard let next = stage.nextXP else { return 1.0 }
            let span = max(1, next - stage.minXP)
            return min(1.0, max(0.0, Double(currentXP - stage.minXP) / Double(span)))
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("成长进化进度")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                if let next = stage.nextXP {
                    Text("\(currentXP) / \(next) XP")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.tealDeep)
                } else {
                    Text("已达最高阶：环球语趣王 👑")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.goldDeep)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xDCEAF0))
                    Capsule()
                        .fill(LinearGradient(colors: [AppTheme.teal, AppTheme.gold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(progress))
                }
            }
            .frame(height: 12)

            Button {
                if store.feedPet() {
                    mascotMood = .cheering
                    speechEn = "Yummy berry! Thank you so much!"
                    speechZh = "甜甜的单词能量果真好吃！谢谢你！"
                    SpeechService.shared.speak("Yummy! Thank you so much!", accent: store.profile.accent, slow: false)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        mascotMood = .idle
                    }
                } else {
                    showCoinAlert = true
                }
            } label: {
                HStack {
                    Text("🫐 喂食英语能量果（+45 XP）")
                    Spacer()
                    Text("20 ⭐️")
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.white.opacity(0.24)))
                }
            }
            .buttonStyle(ChunkyButtonStyle(fill: AppTheme.green, shadow: AppTheme.greenDeep))
        }
        .islandCard(warmTint: warmTint)
    }

    private var wardrobeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("✨ 波比探险衣橱（实时穿戴）")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(AppTheme.textPrimary)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(PetAccessory.catalog) { item in
                    let unlocked = store.profile.unlockedAccessories.contains(item.id)
                    let equipped = store.profile.equippedAccessories.contains(item.id)

                    Button {
                        if !store.buyOrToggleAccessory(item) {
                            showCoinAlert = true
                        } else if !equipped {
                            mascotMood = .cheering
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                mascotMood = .idle
                            }
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Text(item.emoji).font(.system(size: 34))
                            Text(item.name)
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(AppTheme.textPrimary)
                            Text(item.description)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)

                            Text(equipped ? "已穿戴 ✓" : (unlocked ? "点击穿戴" : "\(item.costCoins) ⭐️ 解锁"))
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                                .foregroundColor(equipped ? .white : (unlocked ? AppTheme.tealDeep : AppTheme.orangeDeep))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule().fill(
                                        equipped ? AppTheme.teal : (unlocked ? AppTheme.teal.opacity(0.14) : AppTheme.orange.opacity(0.14))
                                    )
                                )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(AppTheme.card(warmTint: warmTint))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(equipped ? AppTheme.teal : AppTheme.border, lineWidth: equipped ? 2.5 : 1.5)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func interactWithBobi() {
        let pick = cheerPhrases.randomElement() ?? cheerPhrases[0]
        speechEn = pick.en
        speechZh = pick.zh
        mascotMood = .cheering
        SoundManager.shared.playParrotChirp()
        HapticsManager.shared.lightTap()
        SpeechService.shared.speak(pick.en, accent: store.profile.accent, slow: store.profile.slowSpeechForKids)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            mascotMood = .idle
        }
    }
}
