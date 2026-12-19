import SwiftUI

struct ActiveQuizLaunch: Identifiable {
    let id = UUID()
    let mode: QuizMode
}

/// 主容器：4 大标签页（闯关岛 / 练习营 / 波比屋 / 成长馆）+ 全屏答题引擎 + 护眼守护弹层
struct ContentView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selectedTab: Int = 0
    @State private var activeSession: ActiveQuizLaunch? = nil

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                MapTabView { mode in
                    activeSession = ActiveQuizLaunch(mode: mode)
                }
                .tabItem {
                    Label("闯关岛", systemImage: "map.fill")
                }
                .tag(0)

                PracticeTabView { mode in
                    activeSession = ActiveQuizLaunch(mode: mode)
                }
                .tabItem {
                    Label("练习营", systemImage: "bolt.circle.fill")
                }
                .tag(1)

                PetTabView()
                    .tabItem {
                        Label("波比屋", systemImage: "bird.fill")
                    }
                    .tag(2)

                ProfileTabView()
                    .tabItem {
                        Label("成长馆", systemImage: "chart.bar.doc.horizontal.fill")
                    }
                    .tag(3)
            }
            .tint(AppTheme.teal)

            if store.showEyeRestAlert {
                EyeCareRestOverlayView()
                    .transition(.opacity)
                    .zIndex(90)
            }

            if store.showDailyLimitAlert {
                DailyLimitOverlayView()
                    .transition(.opacity)
                    .zIndex(95)
            }
        }
        .fullScreenCover(item: $activeSession) { launch in
            QuizSessionView(mode: launch.mode, store: store)
                .environmentObject(store)
        }
    }
}
