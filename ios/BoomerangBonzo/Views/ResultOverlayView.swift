import SwiftUI

struct ResultOverlayView: View {
    let result: GameResult
    let level: LevelDefinition
    let earnedBadges: Set<RoadBadgeKind>
    let newlyEarnedBadges: Set<RoadBadgeKind>
    let collectedSouvenir: RooBallsSouvenirDefinition?
    let souvenirCount: Int
    let nextActionTitle: String
    let onNext: (() -> Void)?
    let onRetry: () -> Void
    let onMap: () -> Void

    @State private var showsExtraMetrics = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        result: GameResult,
        level: LevelDefinition,
        earnedBadges: Set<RoadBadgeKind>,
        newlyEarnedBadges: Set<RoadBadgeKind>,
        collectedSouvenir: RooBallsSouvenirDefinition?,
        souvenirCount: Int,
        nextActionTitle: String = "前往下一關",
        onNext: (() -> Void)?,
        onRetry: @escaping () -> Void,
        onMap: @escaping () -> Void
    ) {
        self.result = result
        self.level = level
        self.earnedBadges = earnedBadges
        self.newlyEarnedBadges = newlyEarnedBadges
        self.collectedSouvenir = collectedSouvenir
        self.souvenirCount = souvenirCount
        self.nextActionTitle = nextActionTitle
        self.onNext = onNext
        self.onRetry = onRetry
        self.onMap = onMap
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.56)
                .ignoresSafeArea()

            ScrollView {
                SunsetGlassPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        resultHeader

                        scoreBlock

                        badgeSummary

                        souvenirSummary

                        extraMetrics

                        Text(resultCopy)
                            .font(.system(.footnote, design: .rounded, weight: .semibold))
                            .foregroundStyle(BonzoViewTheme.mutedPaper)
                            .fixedSize(horizontal: false, vertical: true)

                        actions
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 28)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .contain)
    }

    private var resultHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("第 \(level.id) 關・\(level.name)")
                .font(.system(.footnote, design: .rounded, weight: .heavy))
                .foregroundStyle(Color(bonzoHex: level.palette.accent))

            Text(result.isCleared ? "過關。" : "時間到了。")
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.8)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var scoreBlock: some View {
        HStack(alignment: .lastTextBaseline, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("分數")
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                Text(result.score.formatted())
                    .font(.system(.largeTitle, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 2) {
                Text(
                    level.archetype == .confidenceBoss
                        ? "剩餘自信"
                        : "目標"
                )
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                Text(resultObjectiveValue)
                    .font(.system(.title2, design: .rounded, weight: .black))
                    .foregroundStyle(
                        result.goalCount >= level.goal
                            ? BonzoViewTheme.amber
                            : BonzoViewTheme.paper
                    )
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(scoreAccessibilityLabel)
    }

    private var resultObjectiveValue: String {
        if level.archetype == .confidenceBoss {
            return max(0, level.goal - result.goalCount).formatted()
        }
        return "\(result.goalCount)／\(level.goal)"
    }

    private var scoreAccessibilityLabel: String {
        if level.archetype == .confidenceBoss {
            return "分數 \(result.score)，剩餘自信 \(resultObjectiveValue)"
        }
        return "分數 \(result.score)，目標完成 \(result.goalCount)，共 \(level.goal)"
    }

    @ViewBuilder
    private var badgeSummary: some View {
        if !newlyEarnedBadges.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                Text("新道路徽章 +\(newlyEarnedBadges.count)")
                    .font(.system(.footnote, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)

                RoadBadgeStrip(
                    earned: newlyEarnedBadges,
                    newlyEarned: newlyEarnedBadges,
                    showsLabels: true
                )
            }
        }
    }

    @ViewBuilder
    private var souvenirSummary: some View {
        if let collectedSouvenir {
            HStack(spacing: 13) {
                RooBallsSouvenirView(
                    definition: collectedSouvenir,
                    isCollected: true,
                    size: 50
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text("正宗澳洲紀念品到手！")
                        .font(.system(.footnote, design: .rounded, weight: .heavy))
                        .foregroundStyle(BonzoViewTheme.paper)

                    Text(
                        "\(collectedSouvenir.tag) 袋鼠蛋蛋・\(souvenirCount)／27"
                    )
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .monospacedDigit()
                }

                Spacer(minLength: 0)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(BonzoViewTheme.amber.opacity(0.10))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(BonzoViewTheme.amber.opacity(0.30), lineWidth: 1)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var extraMetrics: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                    showsExtraMetrics.toggle()
                }
            } label: {
                HStack {
                    Text("更多統計")
                        .font(.system(.caption, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .rotationEffect(.degrees(showsExtraMetrics ? 180 : 0))
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("更多統計")
            .accessibilityHint(showsExtraMetrics ? "收合連段與接鏢率" : "展開連段與接鏢率")

            if showsExtraMetrics {
                HStack(spacing: 10) {
                    ArcadeMetric(label: "最高連段", value: "×\(result.bestCombo)")
                    ArcadeMetric(
                        label: "接鏢率",
                        value: "\(Int((result.metrics.catchRate * 100).rounded()))%"
                    )
                }
                .padding(.bottom, 6)
                .transition(reduceMotion ? .identity : .opacity)
            }
        }
    }

    private var resultCopy: String {
        guard result.isCleared else {
            let remaining = max(0, level.goal - result.goalCount)
            return remaining > 0
                ? "還差 \(remaining)。荒野會等，牠們也只好等。"
                : "分數沒少，只是時間很有意見。"
        }

        switch newlyEarnedBadges.count {
        case 3:
            return "三枚一次拿齊。公路管理處被迫蓋章。"
        case 1...:
            return "有新章。澳洲仍然很大。"
        default:
            return "過了。徽章還有空位，路也還在。"
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 10) {
            if result.isCleared, let onNext {
                Button(action: onNext) {
                    Label(nextActionTitle, systemImage: "arrow.right")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                HStack(spacing: 10) {
                    Button(action: onRetry) {
                        Label("再投一次", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(ArcadeCompactSecondaryButtonStyle())

                    Button(action: onMap) {
                        Label("回地圖", systemImage: "map")
                    }
                    .buttonStyle(ArcadeCompactSecondaryButtonStyle())
                }
            } else if result.isCleared {
                Button(action: onMap) {
                    Label("回關卡地圖", systemImage: "map")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                Button(action: onRetry) {
                    Label("再投一次", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(ArcadeCompactSecondaryButtonStyle())
            } else {
                Button(action: onRetry) {
                    Label("再投一次", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                Button(action: onMap) {
                    Label("回關卡地圖", systemImage: "map")
                }
                .buttonStyle(ArcadeCompactSecondaryButtonStyle())
            }
        }
    }
}
