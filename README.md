# 语趣岛 · 小学英语大冒险 (WordIsland)

一款使用纯原生 **SwiftUI** 开发的面向小学 1–6 年级（对接 2022 中国新课标 / 人教版 PEP + 自然拼读 Phonics）的游戏化英语学习 iOS App（零第三方依赖，支持 iPhone 与 iPad，iOS 16.0+，已配齐 **Xcode Cloud / TestFlight** 归档配置、麦克风/语音识别权限描述与 Apple 隐私清单）。

- **显示名称**: `语趣岛`
- **Bundle Identifier**: `com.cindy.WordIsland`
- **目标设备**: iPhone & iPad (`iOS 16.0+`)
- **主入口**: `WordIsland.xcodeproj`（Scheme: `WordIsland`）

## 核心亮点

- **全小学 1–6 年级 24 单元 · 72 关海岛冒险 + 192 个核心拼读词库**：
  - **一年级（字母彩虹岛 · Pre-A1 启蒙）**：26 字母拼读音 A–Z、1–10 数字与彩虹色彩、日常问候与萌宠动物。
  - **二年级（拼读奇趣岛 · Pre-A1 拼读）**：CVC 短元音拼读（a/e/i/o/u）、美味水果与食物、温暖家庭、书包文具与身体部位。
  - **三年级（校园对话岛 · A1 入门）**：双字母组合（sh/ch/th/ck）与魔法 E 长元音、校园教室、玩具与空间方位（in/on/under/behind）、数字 11–20。
  - **四年级（生活探险岛 · A1 进阶）**：四季与天气预报、时间作息表达、快乐农场与蔬果、衣橱穿搭与询价购物。
  - **五年级（奇境语法岛 · A1+ 拓展）**：星期课程与才艺、现在进行时（-ing）、十二个月份与中外节日、自然公园与 There be 句型。
  - **六年级（环球演讲岛 · A2 小升初）**：交通出行与问路、一般过去时动词变形、形容词比较级与职业梦想、一般将来时与地球环保。
- **7 大多模态英语题型闭环**：
  - **听音辨词**（原生 `AVSpeechSynthesizer` 美式/英式自由切换 + 儿童慢速 🐢 朗读）
  - **自然拼读拆音**（色彩高亮音素块，见词能读、听音能写）
  - **积木拼词**（防误触立体字母瓦片，支持撤回与音节提示）
  - **麦克风开口跟读评测**（原生 `Speech` + `AVAudioEngine` 端侧优先离线识别、实时声波与同音词容错评分，静音环境支持一键听读打卡）
  - **情景对话气泡**（24 个生活校园真实情景剧场）
  - **连词成句 / 图词速配**（语法语序训练 + 单元词卡点读预习）
- **4 大科学强化训练营**：
  - **艾宾浩斯遗忘曲线智能复习**：按 `10分 → 1天 → 2天 → 4天 → 7天 → 15天 → 30天` 科学排期，实时计算记忆保留率。
  - **60 秒闪电词王挑战**：按年级极速听音/看义抢答，连击火焰与最高分纪录。
  - **自然拼读实验室（Phonics Lab）**：5 大模块 20 组核心发音规则，所有例词即点即读 + 专项特训。
  - **智能错词消除营**：自动收录错词，消灭错词可免费恢复红心体力与星星币。
- **小鹦鹉伙伴「波比」养成与装扮**：手绘 SwiftUI 矢量动画小鹦鹉，点击即可用英语鼓励孩子，支持 5 阶成长进化与 6 件实时穿戴装扮（侦探眼镜、绅士领结、主播耳机麦、魔法博士帽、星辰披风、词王金皇冠）。
- **家长成长报告与护眼防沉迷守护**：内置乘法安全门锁进入家长中心，提供近 7 天学习柱状图、听说拼写四维能力评估、艾宾浩斯记忆报告、**20-20-20 护眼远眺休息提醒**、**每日学习时长上限**与**护眼暖纸模式**。
- **原生音效与合规配置**：内置 `AVAudioEngine` 程序化合成音效与 `UIKit` 震动触感；完整配置 `PrivacyInfo.xcprivacy`（`UserDefaults` `CA92.1`）、`NSMicrophoneUsageDescription`、`NSSpeechRecognitionUsageDescription`、`ITSAppUsesNonExemptEncryption = false` 与 1024×1024 无透明通道 AppIcon。

## 网页交互预览

仓库内置 [`WebPreview/index.html`](WebPreview/index.html)，直接在浏览器打开即可体验完整的 1–6 年级闯关、自然拼读实验室、美/英音朗读、开口跟读、60 秒闪电词王、艾宾浩斯复习、波比养成与家长护眼中心。

## 通过 Xcode Cloud 直出 TestFlight（无需 Mac）

1. 在 [Apple Developer Identifiers](https://developer.apple.com/account/resources/identifiers/list) 注册 App ID：`com.cindy.WordIsland`。
2. 在 [App Store Connect](https://appstoreconnect.apple.com) 新建 iOS App，选择上述 Bundle ID（`com.cindy.WordIsland`）。
3. 进入该 App 的 **Xcode Cloud** 标签页，点击 **Get Started**，授权并绑定本 GitHub 仓库（`cindywu798/WordIsland`）。
4. 在 Workflow 配置中确认：
   - **Scheme**: `WordIsland`
   - **Action**: `Archive - iOS`（Deployment Preparation 选择 **TestFlight and App Store**）
   - **Post-Actions**: 添加 **TestFlight Internal Testing**，选中内部测试组。
5. 点击 **Start Build**，等待云端 macOS 编译归档完成后，即可在 iPhone / iPad 的 **TestFlight** 中直接安装体验！

## 通过 Mac 的 Xcode 本地运行或打包

1. 克隆本仓库并用 Xcode 15+ 打开 `WordIsland.xcodeproj`。
2. 在 **Signing & Capabilities** 中确认你的 Apple Developer Team。
3. 选择 iPhone / iPad 模拟器运行，或选择 **Any iOS Device (arm64)** 点击 **Product → Archive** 上传 TestFlight。
