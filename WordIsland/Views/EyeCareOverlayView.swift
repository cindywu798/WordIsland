import Combine
import SwiftUI

/// 20-20-20 护眼远眺休息弹层（学习满定时长温柔触发，呵护小学生视力）
struct EyeCareRestOverlayView: View {
    @EnvironmentObject private var store: AppStore
    @State private var remainingSeconds: Int = 20
    private let countdownTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x0F766E).opacity(0.95), Color(hex: 0x065F46).opacity(0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                ParrotMascotView(
                    size: 138,
                    mood: .resting,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )

                Text("🌿 护眼远眺时间到啦！")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)

                Text("你已经认真学习 \(store.profile.eyeCare.reminderIntervalMinutes) 分钟啦！\n请抬头看看 6 米外的窗外绿树或远景，轻轻眨眨眼睛 20 秒～")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                // 20 秒倒计时圆环
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.22), lineWidth: 10)
                        .frame(width: 112, height: 112)
                    Circle()
                        .trim(from: 0, to: CGFloat(20 - remainingSeconds) / 20.0)
                        .stroke(Color(hex: 0xA7F3D0), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 112, height: 112)
                        .animation(.linear(duration: 0.9), value: remainingSeconds)

                    VStack(spacing: 2) {
                        Text("\(remainingSeconds)s")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text(remainingSeconds > 0 ? "远眺放松中" : "休息好啦")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(Color(hex: 0xA7F3D0))
                    }
                }
                .padding(.vertical, 8)

                Spacer()

                if remainingSeconds == 0 {
                    Button {
                        SoundManager.shared.playCorrect(combo: 2)
                        HapticsManager.shared.success()
                        store.completeEyeRest()
                    } label: {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("眼睛休息好啦，继续冒险！")
                        }
                        .frame(maxWidth: 320)
                    }
                    .buttonStyle(ChunkyButtonStyle(fill: AppTheme.gold, shadow: AppTheme.goldDeep, foreground: AppTheme.textPrimary))
                } else {
                    Button {
                        store.completeEyeRest()
                    } label: {
                        Text("家长跳过本次休息")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.72))
                            .padding(.vertical, 8)
                    }
                }

                Spacer().frame(height: 24)
            }
            .padding()
        }
        .onAppear {
            remainingSeconds = 20
        }
        .onReceive(countdownTimer) { _ in
            if remainingSeconds > 0 {
                remainingSeconds -= 1
            }
        }
    }
}

/// 每日学习时长上限提醒弹层
struct DailyLimitOverlayView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()

            VStack(spacing: 18) {
                ParrotMascotView(
                    size: 110,
                    mood: .resting,
                    equippedAccessories: store.profile.equippedAccessories,
                    stage: store.petStage
                )

                Text("今日学习时长已达标 🎉")
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundColor(AppTheme.textPrimary)

                Text("今天已经学习满 \(store.profile.eyeCare.dailyLimitMinutes) 分钟啦！\n劳逸结合记得多去户外运动，明天波比继续等你来语趣岛！")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)

                Button {
                    store.dismissDailyLimitForToday()
                } label: {
                    Text("家长授权 · 今日延长 15 分钟")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ChunkyButtonStyle(fill: AppTheme.teal, shadow: AppTheme.tealDeep))
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.white)
            )
            .padding(.horizontal, 28)
        }
    }
}
