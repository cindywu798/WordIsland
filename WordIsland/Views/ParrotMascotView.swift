import SwiftUI

enum MascotMood {
    case idle
    case cheering
    case listening
    case thinking
    case resting
}

/// 纯 SwiftUI 矢量手绘小鹦鹉伙伴「波比 (Bobi)」——支持 5 阶成长光环与 6 件实时可穿戴装扮
struct ParrotMascotView: View {
    var size: CGFloat = 120
    var mood: MascotMood = .idle
    var equippedAccessories: [String] = ["headset"]
    var stage: PetEvolutionStage = .hatchling

    @State private var bobbing: Bool = false
    @State private var wingAngle: Double = 0

    private var hasGlasses: Bool { equippedAccessories.contains("glasses") }
    private var hasBowtie: Bool { equippedAccessories.contains("bowtie") }
    private var hasHeadset: Bool { equippedAccessories.contains("headset") }
    private var hasGradCap: Bool { equippedAccessories.contains("grad_cap") }
    private var hasStarCape: Bool { equippedAccessories.contains("star_cape") }
    private var hasGoldCrown: Bool { equippedAccessories.contains("gold_crown") }

    var body: some View {
        ZStack {
            // 高阶进化光环
            if stage.rawValue >= 3 {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: stage.rawValue >= 5 ? 0xFFC800 : 0x38BDF8).opacity(0.32),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: size * 0.1,
                            endRadius: size * 0.58
                        )
                    )
                    .frame(width: size * 1.15, height: size * 1.15)
            }

            // 星辰探险披风（位于身体后方）
            if hasStarCape {
                CapeShape()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x6366F1), Color(hex: 0x8B5CF6)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.84, height: size * 0.56)
                    .offset(y: size * 0.16)
                    .overlay(
                        HStack(spacing: size * 0.18) {
                            Text("✦").font(.system(size: size * 0.1)).foregroundColor(Color(hex: 0xFDE047))
                            Text("✦").font(.system(size: size * 0.08)).foregroundColor(Color(hex: 0xFDE047))
                        }
                        .offset(y: size * 0.25)
                    )
            }

            // 小尾巴羽毛
            ZStack {
                Capsule()
                    .fill(Color(hex: 0x0EA5E9))
                    .frame(width: size * 0.14, height: size * 0.34)
                    .rotationEffect(.degrees(-32))
                    .offset(x: -size * 0.32, y: size * 0.22)
                Capsule()
                    .fill(Color(hex: 0x14B8A6))
                    .frame(width: size * 0.12, height: size * 0.28)
                    .rotationEffect(.degrees(-46))
                    .offset(x: -size * 0.36, y: size * 0.18)
            }

            // 小脚丫
            HStack(spacing: size * 0.16) {
                ParrotFoot(size: size)
                ParrotFoot(size: size)
            }
            .offset(y: size * 0.40)

            // 身体与头羽（翡翠薄荷青渐变）
            ZStack {
                // 主体圆润椭圆
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x34D399), Color(hex: 0x14B8A6), Color(hex: 0x0EA5E9)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.70, height: size * 0.78)
                    .offset(y: size * 0.03)

                // 头顶呆毛三簇
                HStack(spacing: -size * 0.03) {
                    Capsule()
                        .fill(Color(hex: 0x2DD4BF))
                        .frame(width: size * 0.09, height: size * 0.18)
                        .rotationEffect(.degrees(-20))
                    Capsule()
                        .fill(Color(hex: 0x34D399))
                        .frame(width: size * 0.10, height: size * 0.22)
                        .offset(y: -size * 0.03)
                    Capsule()
                        .fill(Color(hex: 0x2DD4BF))
                        .frame(width: size * 0.08, height: size * 0.16)
                        .rotationEffect(.degrees(22))
                }
                .offset(y: -size * 0.37)

                // 暖阳奶油小肚肚
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFEF08A), Color(hex: 0xFDE047)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.44, height: size * 0.42)
                    .offset(y: size * 0.18)

                // 脸部柔和奶油心形羽区
                HStack(spacing: -size * 0.06) {
                    Circle()
                        .fill(Color(hex: 0xFEF9C3))
                        .frame(width: size * 0.31, height: size * 0.31)
                    Circle()
                        .fill(Color(hex: 0xFEF9C3))
                        .frame(width: size * 0.31, height: size * 0.31)
                }
                .offset(y: -size * 0.07)

                // 左右翅膀
                Ellipse()
                    .fill(Color(hex: 0x0D9488))
                    .frame(width: size * 0.22, height: size * 0.34)
                    .rotationEffect(.degrees(mood == .cheering ? 38 : (16 + wingAngle)), anchor: .top)
                    .offset(x: -size * 0.34, y: size * 0.10)

                Ellipse()
                    .fill(Color(hex: 0x0D9488))
                    .frame(width: size * 0.22, height: size * 0.34)
                    .rotationEffect(.degrees(mood == .cheering ? -38 : (-16 - wingAngle)), anchor: .top)
                    .offset(x: size * 0.34, y: size * 0.10)

                // 粉红腮红
                HStack(spacing: size * 0.32) {
                    Ellipse()
                        .fill(Color(hex: 0xFB7185).opacity(0.45))
                        .frame(width: size * 0.13, height: size * 0.07)
                    Ellipse()
                        .fill(Color(hex: 0xFB7185).opacity(0.45))
                        .frame(width: size * 0.13, height: size * 0.07)
                }
                .offset(y: size * 0.02)

                // 眼睛（随心情变化）
                eyesLayer
                    .offset(y: -size * 0.08)

                // 弯弯小金嘴
                ZStack {
                    // 下喙微笑
                    Circle()
                        .trim(from: 0.05, to: 0.45)
                        .fill(Color(hex: 0xEA580C))
                        .frame(width: size * 0.15, height: size * 0.14)
                        .offset(y: size * 0.03)

                    // 上喙弯钩
                    BeakShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xFBBF24), Color(hex: 0xF59E0B)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: size * 0.18, height: size * 0.16)
                        .overlay(
                            BeakShape()
                                .stroke(Color(hex: 0xD97706), lineWidth: max(1, size * 0.014))
                        )
                }
                .offset(y: size * 0.01)

                // 装扮层：领结
                if hasBowtie {
                    HStack(spacing: -size * 0.02) {
                        TriangleShape()
                            .fill(Color(hex: 0xFF5A5F))
                            .frame(width: size * 0.12, height: size * 0.10)
                            .rotationEffect(.degrees(90))
                        Circle()
                            .fill(Color(hex: 0xFFC800))
                            .frame(width: size * 0.06, height: size * 0.06)
                        TriangleShape()
                            .fill(Color(hex: 0xFF5A5F))
                            .frame(width: size * 0.12, height: size * 0.10)
                            .rotationEffect(.degrees(-90))
                    }
                    .offset(y: size * 0.17)
                }

                // 装扮层：圆眼镜（或护眼休息墨镜）
                if mood == .resting {
                    sunglassesLayer
                        .offset(y: -size * 0.08)
                } else if hasGlasses {
                    glassesLayer
                        .offset(y: -size * 0.08)
                }

                // 装扮层：主播耳机麦
                if hasHeadset {
                    headsetLayer
                }

                // 装扮层：博士帽 / 金皇冠
                if hasGradCap {
                    gradCapLayer
                        .offset(y: -size * 0.40)
                } else if hasGoldCrown {
                    crownLayer
                        .offset(y: -size * 0.41)
                }
            }
        }
        .frame(width: size, height: size)
        .offset(y: bobbing ? -size * 0.03 : size * 0.02)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                bobbing = true
            }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                wingAngle = 10
            }
        }
    }

    @ViewBuilder
    private var eyesLayer: some View {
        if mood == .cheering {
            HStack(spacing: size * 0.17) {
                ArcEye().stroke(Color(hex: 0x162A38), style: StrokeStyle(lineWidth: max(2.2, size * 0.032), lineCap: .round))
                    .frame(width: size * 0.13, height: size * 0.08)
                ArcEye().stroke(Color(hex: 0x162A38), style: StrokeStyle(lineWidth: max(2.2, size * 0.032), lineCap: .round))
                    .frame(width: size * 0.13, height: size * 0.08)
            }
        } else {
            HStack(spacing: size * 0.14) {
                eyeBall
                eyeBall
            }
        }
    }

    private var eyeBall: some View {
        ZStack {
            Circle()
                .fill(Color(hex: 0x162A38))
                .frame(width: size * 0.14, height: size * 0.14)
            Circle()
                .fill(Color.white)
                .frame(width: size * 0.052, height: size * 0.052)
                .offset(x: -size * 0.024, y: -size * 0.026)
            Circle()
                .fill(Color.white.opacity(0.8))
                .frame(width: size * 0.024, height: size * 0.024)
                .offset(x: size * 0.026, y: size * 0.024)
        }
    }

    private var glassesLayer: some View {
        HStack(spacing: size * 0.04) {
            Circle()
                .stroke(Color(hex: 0x1E293B), lineWidth: max(2, size * 0.024))
                .frame(width: size * 0.21, height: size * 0.21)
            Rectangle()
                .fill(Color(hex: 0x1E293B))
                .frame(width: size * 0.05, height: max(2, size * 0.02))
            Circle()
                .stroke(Color(hex: 0x1E293B), lineWidth: max(2, size * 0.024))
                .frame(width: size * 0.21, height: size * 0.21)
        }
    }

    private var sunglassesLayer: some View {
        HStack(spacing: size * 0.04) {
            RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                .fill(Color(hex: 0x1E293B))
                .frame(width: size * 0.22, height: size * 0.15)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.04)
                        .fill(Color(hex: 0x38BDF8).opacity(0.35))
                        .frame(width: size * 0.07, height: size * 0.03)
                        .offset(x: -size * 0.04, y: -size * 0.03)
                )
            Rectangle()
                .fill(Color(hex: 0x1E293B))
                .frame(width: size * 0.05, height: max(2.5, size * 0.024))
            RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                .fill(Color(hex: 0x1E293B))
                .frame(width: size * 0.22, height: size * 0.15)
        }
    }

    private var headsetLayer: some View {
        ZStack {
            // 头梁弧线
            Circle()
                .trim(from: 0.56, to: 0.94)
                .stroke(Color(hex: 0xFF5A5F), style: StrokeStyle(lineWidth: max(3.5, size * 0.055), lineCap: .round))
                .frame(width: size * 0.74, height: size * 0.74)
                .offset(y: -size * 0.02)

            // 左右耳罩
            HStack(spacing: size * 0.64) {
                RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                    .fill(Color(hex: 0xFF5A5F))
                    .frame(width: size * 0.12, height: size * 0.22)
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.05)
                            .fill(Color(hex: 0xFF8A2B))
                            .frame(width: size * 0.06, height: size * 0.14)
                    )
                RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
                    .fill(Color(hex: 0xFF5A5F))
                    .frame(width: size * 0.12, height: size * 0.22)
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.05)
                            .fill(Color(hex: 0xFF8A2B))
                            .frame(width: size * 0.06, height: size * 0.14)
                    )
            }
            .offset(y: -size * 0.05)
        }
    }

    private var gradCapLayer: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: 0x1E293B))
                .frame(width: size * 0.34, height: size * 0.11)
                .offset(y: size * 0.05)
            DiamondCapShape()
                .fill(Color(hex: 0x0F172A))
                .frame(width: size * 0.56, height: size * 0.18)
            // 金色流苏
            Rectangle()
                .fill(Color(hex: 0xFFC800))
                .frame(width: size * 0.022, height: size * 0.16)
                .offset(x: size * 0.22, y: size * 0.07)
            Circle()
                .fill(Color(hex: 0xFFC800))
                .frame(width: size * 0.05, height: size * 0.05)
                .offset(x: size * 0.22, y: size * 0.15)
        }
    }

    private var crownLayer: some View {
        CrownShape()
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0xFDE047), Color(hex: 0xF59E0B)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: size * 0.34, height: size * 0.18)
            .overlay(
                CrownShape()
                    .stroke(Color(hex: 0xD97706), lineWidth: max(1.2, size * 0.015))
            )
    }
}

private struct ParrotFoot: View {
    let size: CGFloat
    var body: some View {
        HStack(spacing: size * 0.015) {
            Capsule().fill(Color(hex: 0xF59E0B)).frame(width: size * 0.055, height: size * 0.09).rotationEffect(.degrees(18))
            Capsule().fill(Color(hex: 0xF59E0B)).frame(width: size * 0.055, height: size * 0.10)
            Capsule().fill(Color(hex: 0xF59E0B)).frame(width: size * 0.055, height: size * 0.09).rotationEffect(.degrees(-18))
        }
    }
}

private struct BeakShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.15)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control: CGPoint(x: rect.maxX * 0.85, y: rect.maxY)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.midY),
            control: CGPoint(x: rect.minX + rect.width * 0.15, y: rect.maxY)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.15)
        )
        return p
    }
}

private struct ArcEye: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(x: rect.midX, y: rect.minY)
        )
        return p
    }
}

private struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct DiamondCapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

private struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.25))
        p.addLine(to: CGPoint(x: rect.width * 0.28, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.width * 0.72, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.25))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct CapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.width * 0.22, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.width * 0.78, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control: CGPoint(x: rect.midX, y: rect.maxY * 0.90)
        )
        p.closeSubpath()
        return p
    }
}
