import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

enum AppTheme {
    static let canvasCool = Color(hex: 0xF3F9FB)
    static let canvasWarm = Color(hex: 0xFAF4E6) // 护眼暖纸背景
    static let cardCool = Color.white
    static let cardWarm = Color(hex: 0xFFFDF7)
    static let border = Color(hex: 0xDDEBF0)
    static let textPrimary = Color(hex: 0x162A38)
    static let textSecondary = Color(hex: 0x5D7282)

    static let teal = Color(hex: 0x14B8A6)
    static let tealDeep = Color(hex: 0x0D9488)
    static let sky = Color(hex: 0x1CB0F6)
    static let skyDeep = Color(hex: 0x0E8AC8)
    static let green = Color(hex: 0x58CC02)
    static let greenDeep = Color(hex: 0x46A302)
    static let orange = Color(hex: 0xFF8A2B)
    static let orangeDeep = Color(hex: 0xDB6A10)
    static let gold = Color(hex: 0xFFC800)
    static let goldDeep = Color(hex: 0xD99E00)
    static let coral = Color(hex: 0xFF5A5F)
    static let coralDeep = Color(hex: 0xD93B40)
    static let violet = Color(hex: 0x8B5CF6)
    static let violetDeep = Color(hex: 0x6D3AD6)

    static func canvas(warmTint: Bool) -> Color {
        warmTint ? canvasWarm : canvasCool
    }

    static func card(warmTint: Bool) -> Color {
        warmTint ? cardWarm : cardCool
    }

    static func phonicsColor(for kind: PhonicsChunkKind) -> Color {
        switch kind {
        case .consonant: return Color(hex: 0x0EA5E9)
        case .vowel: return Color(hex: 0xFF5A5F)
        case .digraph: return Color(hex: 0x8B5CF6)
        case .magicE: return Color(hex: 0xF59E0B)
        case .blend: return Color(hex: 0x10B981)
        case .syllable: return Color(hex: 0x14B8A6)
        }
    }
}

/// 3D 立体按压质感按钮（专为儿童手指触控优化）
struct ChunkyButtonStyle: ButtonStyle {
    let fill: Color
    let shadow: Color
    var foreground: Color = .white
    var cornerRadius: CGFloat = 18
    var depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundColor(foreground)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(shadow)
                        .offset(y: configuration.isPressed ? 1 : depth)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(fill)
                        .offset(y: configuration.isPressed ? depth - 1 : 0)
                }
            )
            .padding(.bottom, depth)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct IslandCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 16
    var warmTint: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.card(warmTint: warmTint))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1.5)
                    )
                    .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
            )
    }
}

extension View {
    func islandCard(cornerRadius: CGFloat = 22, padding: CGFloat = 16, warmTint: Bool = false) -> some View {
        modifier(IslandCardModifier(cornerRadius: cornerRadius, padding: padding, warmTint: warmTint))
    }
}

/// iOS 16 原生自适应自动换行流式布局（用于积木拼词与连词成句瓦片）
struct FlowWrapLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                maxRowWidth = max(maxRowWidth, currentX - spacing)
                currentX = 0
                currentY += rowHeight + lineSpacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        maxRowWidth = max(maxRowWidth, max(0, currentX - spacing))
        return CGSize(width: min(maxWidth, maxRowWidth), height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var rows: [[(LayoutSubview, CGSize)]] = [[]]
        var rowWidths: [CGFloat] = [0]

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            let lastRowWidth = rowWidths[rowWidths.count - 1]
            let extra = rows[rows.count - 1].isEmpty ? size.width : spacing + size.width
            if !rows[rows.count - 1].isEmpty && lastRowWidth + extra > maxWidth {
                rows.append([(view, size)])
                rowWidths.append(size.width)
            } else {
                rows[rows.count - 1].append((view, size))
                rowWidths[rowWidths.count - 1] += extra
            }
        }

        var y = bounds.minY
        for (rowIdx, row) in rows.enumerated() {
            let rowHeight = row.map { $0.1.height }.max() ?? 0
            var x = bounds.minX + max(0, (maxWidth - rowWidths[rowIdx]) / 2.0)
            for (view, size) in row {
                let yOffset = (rowHeight - size.height) / 2.0
                view.place(
                    at: CGPoint(x: x, y: y + yOffset),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: size.width, height: size.height)
                )
                x += size.width + spacing
            }
            y += rowHeight + lineSpacing
        }
    }
}

/// 色彩高亮自然拼读音块胶囊
struct PhonicsChunkPill: View {
    let chunk: PhonicsChunk
    var isHidden: Bool = false
    var revealedAnswer: String? = nil

    var body: some View {
        let color = AppTheme.phonicsColor(for: chunk.kind)
        VStack(spacing: 4) {
            Text(displayText)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(isHidden && revealedAnswer == nil ? AppTheme.orangeDeep : .white)
                .frame(minWidth: 42)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isHidden && revealedAnswer == nil ? Color(hex: 0xFFF3DC) : color)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(
                                    isHidden && revealedAnswer == nil ? AppTheme.orange : color.opacity(0.35),
                                    style: StrokeStyle(lineWidth: 2, dash: isHidden && revealedAnswer == nil ? [6, 4] : [])
                                )
                        )
                )

            if !chunk.soundHint.isEmpty {
                Text(chunk.soundHint)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
    }

    private var displayText: String {
        if isHidden {
            return revealedAnswer ?? "?"
        }
        return chunk.text
    }
}

/// 动态音频波形条（用于朗读播放与麦克风收音反馈）
struct AudioWaveBars: View {
    let isActive: Bool
    var level: Double = 0.65
    var color: Color = AppTheme.teal

    @State private var phase: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { idx in
                let centerWeight = 1.0 - abs(Double(idx) - 3.0) * 0.2
                let dynamicBoost = isActive ? max(0.25, level) * centerWeight : 0.18
                let animatedFactor = (phase && idx % 2 == 0) || (!phase && idx % 2 == 1) ? 1.0 : 0.62
                let barHeight = max(6, min(32, 30 * dynamicBoost * animatedFactor))

                Capsule()
                    .fill(color)
                    .frame(width: 5, height: barHeight)
            }
        }
        .frame(height: 34)
        .animation(.easeInOut(duration: 0.22), value: phase)
        .animation(.easeOut(duration: 0.1), value: level)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true)) {
                phase.toggle()
            }
        }
    }
}
