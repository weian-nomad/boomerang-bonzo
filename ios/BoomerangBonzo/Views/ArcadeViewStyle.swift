import SwiftUI

enum BonzoViewTheme {
    static let ink = Color(red: 0.10, green: 0.08, blue: 0.14)
    static let paper = Color(red: 1.00, green: 0.96, blue: 0.86)
    static let mutedPaper = Color(red: 0.84, green: 0.80, blue: 0.75)
    static let amber = Color(red: 0.98, green: 0.67, blue: 0.24)
    static let amberPressed = Color(red: 0.88, green: 0.51, blue: 0.15)
    static let eucalyptus = Color(red: 0.25, green: 0.42, blue: 0.36)
    static let panel = Color(red: 0.12, green: 0.09, blue: 0.17)
}

extension Color {
    init(bonzoHex hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let red: UInt64
        let green: UInt64
        let blue: UInt64

        switch cleaned.count {
        case 3:
            red = ((value >> 8) & 0xF) * 17
            green = ((value >> 4) & 0xF) * 17
            blue = (value & 0xF) * 17
        default:
            red = (value >> 16) & 0xFF
            green = (value >> 8) & 0xFF
            blue = value & 0xFF
        }

        self.init(
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255
        )
    }
}

struct SunsetBackdrop: View {
    var palette: LevelPalette?

    private var skyTop: Color {
        palette.map { Color(bonzoHex: $0.skyTop) }
            ?? Color(red: 0.15, green: 0.12, blue: 0.27)
    }

    private var skyBottom: Color {
        palette.map { Color(bonzoHex: $0.skyBottom) }
            ?? Color(red: 0.88, green: 0.38, blue: 0.24)
    }

    private var ground: Color {
        palette.map { Color(bonzoHex: $0.ground) }
            ?? Color(red: 0.21, green: 0.15, blue: 0.20)
    }

    private var accent: Color {
        palette.map { Color(bonzoHex: $0.accent) }
            ?? BonzoViewTheme.amber
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [skyTop, skyBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Circle()
                    .fill(accent.opacity(0.82))
                    .frame(width: proxy.size.width * 0.54)
                    .blur(radius: 1)
                    .offset(
                        x: proxy.size.width * 0.23,
                        y: proxy.size.height * 0.04
                    )

                HorizonRidge(depth: 0.56)
                    .fill(ground.opacity(0.66))

                HorizonRidge(depth: 0.68)
                    .fill(ground)

                LinearGradient(
                    colors: [.clear, BonzoViewTheme.ink.opacity(0.52)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct HorizonRidge: Shape {
    let depth: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let y = rect.height * depth
        path.move(to: CGPoint(x: 0, y: y + rect.height * 0.04))
        path.addCurve(
            to: CGPoint(x: rect.width * 0.48, y: y),
            control1: CGPoint(x: rect.width * 0.15, y: y - rect.height * 0.07),
            control2: CGPoint(x: rect.width * 0.29, y: y + rect.height * 0.06)
        )
        path.addCurve(
            to: CGPoint(x: rect.width, y: y + rect.height * 0.03),
            control1: CGPoint(x: rect.width * 0.67, y: y - rect.height * 0.08),
            control2: CGPoint(x: rect.width * 0.84, y: y + rect.height * 0.07)
        )
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct SunsetGlassPanel<Content: View>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .background {
                if reduceTransparency {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(BonzoViewTheme.panel.opacity(0.98))
                } else {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(BonzoViewTheme.panel.opacity(0.47))
                        }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.48),
                                BonzoViewTheme.amber.opacity(0.18),
                                Color.white.opacity(0.08),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: BonzoViewTheme.ink.opacity(0.34), radius: 22, y: 14)
    }
}

struct LocalModeBadge: View {
    var body: some View {
        Label("單機・本機進度", systemImage: "iphone")
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(BonzoViewTheme.paper)
            .padding(.horizontal, 13)
            .frame(minHeight: 34)
            .background(
                Capsule(style: .continuous)
                    .fill(BonzoViewTheme.eucalyptus.opacity(0.82))
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            }
            .accessibilityLabel("單機遊戲，進度保存在這台 iPhone")
    }
}

struct StarRatingView: View {
    let stars: Int
    var size: CGFloat = 19

    var body: some View {
        HStack(spacing: 5) {
            ForEach(1...3, id: \.self) { index in
                Image(systemName: index <= stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(
                        index <= stars
                            ? BonzoViewTheme.amber
                            : BonzoViewTheme.mutedPaper.opacity(0.42)
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) 顆星，共 3 顆")
    }
}

struct RoadBadgeStrip: View {
    let earned: Set<RoadBadgeKind>
    var newlyEarned: Set<RoadBadgeKind> = []
    var showsLabels = false

    var body: some View {
        HStack(spacing: showsLabels ? 8 : 6) {
            badge(.completion, label: "完成", symbol: "flag.checkered")
            badge(.technique, label: "技巧", symbol: "scope")
            badge(.mastery, label: "大師", symbol: "crown.fill")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "道路徽章 \(earned.count) 枚，共 3 枚"
        )
    }

    private func badge(
        _ kind: RoadBadgeKind,
        label: String,
        symbol: String
    ) -> some View {
        let isEarned = earned.contains(kind)
        let isNew = newlyEarned.contains(kind)

        return HStack(spacing: 5) {
            Image(systemName: symbol)
                .symbolRenderingMode(.monochrome)
            if showsLabels {
                Text(label)
            }
        }
        .font(.system(size: showsLabels ? 12 : 14, weight: .black, design: .rounded))
        .foregroundStyle(
            isEarned
                ? BonzoViewTheme.ink
                : BonzoViewTheme.mutedPaper.opacity(0.48)
        )
        .padding(.horizontal, showsLabels ? 9 : 8)
        .frame(minHeight: showsLabels ? 32 : 30)
        .background(
            Capsule()
                .fill(
                    isEarned
                        ? (isNew ? Color.white : BonzoViewTheme.amber)
                        : Color.white.opacity(0.06)
                )
        )
        .overlay {
            Capsule()
                .stroke(
                    isNew
                        ? BonzoViewTheme.amber
                        : Color.white.opacity(isEarned ? 0.2 : 0.08),
                    lineWidth: isNew ? 2 : 1
                )
        }
    }
}

struct ScoreThresholdsView: View {
    let twoStarScore: Int
    let threeStarScore: Int

    var body: some View {
        HStack(spacing: 10) {
            threshold(stars: 2, score: twoStarScore)
            threshold(stars: 3, score: threeStarScore)
        }
        .accessibilityElement(children: .combine)
    }

    private func threshold(stars: Int, score: Int) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(BonzoViewTheme.amber)
            Text("\(stars) 星 \(score.formatted())")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundStyle(BonzoViewTheme.paper)
        .padding(.horizontal, 11)
        .frame(minHeight: 34)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
    }
}

struct ArcadePrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(BonzoViewTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        configuration.isPressed
                            ? BonzoViewTheme.amberPressed
                            : BonzoViewTheme.amber
                    )
            )
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.35), lineWidth: 1)
                    .padding(1)
            }
            .shadow(
                color: BonzoViewTheme.ink.opacity(configuration.isPressed ? 0.10 : 0.28),
                radius: configuration.isPressed ? 2 : 9,
                y: configuration.isPressed ? 1 : 6
            )
            .scaleEffect(
                reduceMotion ? 1 : (configuration.isPressed ? 0.985 : 1)
            )
            .opacity(isEnabled ? 1 : 0.45)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

struct ArcadeSecondaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundStyle(BonzoViewTheme.paper)
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.15 : 0.09))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            }
            .scaleEffect(
                reduceMotion ? 1 : (configuration.isPressed ? 0.985 : 1)
            )
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

/// Plain page header for secondary screens — a bare title row instead of a
/// dedicated glass panel, so panels stay reserved for actual content.
struct ArcadePageHeader: View {
    let title: String
    var subtitle: String?
    var subtitleColor: Color = BonzoViewTheme.mutedPaper

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.6)
                .accessibilityAddTraits(.isHeader)

            if let subtitle {
                Text(subtitle)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(subtitleColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }
}

struct ArcadeCompactSecondaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(BonzoViewTheme.paper)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.14 : 0.08))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            }
            .scaleEffect(
                reduceMotion ? 1 : (configuration.isPressed ? 0.985 : 1)
            )
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

struct ArcadeMetric: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(.caption, design: .rounded, weight: .bold))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .textCase(.uppercase)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.paper)
                .monospacedDigit()
                .minimumScaleFactor(0.72)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.white.opacity(0.07))
        )
    }
}
