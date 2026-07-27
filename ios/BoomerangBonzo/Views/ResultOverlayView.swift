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
                    VStack(alignment: .leading, spacing: 18) {
                        resultHeader

                        Divider()
                            .overlay(Color.white.opacity(0.15))

                        metrics

                        badgeSummary

                        souvenirSummary

                        Text(resultCopy)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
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
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("第 \(level.id) 關")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(bonzoHex: level.palette.accent))

                Spacer()

                LocalModeBadge()
            }

            Text(result.isCleared ? "過關。" : "時間到了。")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.8)
                .accessibilityAddTraits(.isHeader)

            if result.isCleared {
                RoadBadgeStrip(
                    earned: earnedBadges,
                    newlyEarned: newlyEarnedBadges,
                    showsLabels: true
                )
            } else {
                Text("\(result.goalCount)／\(level.goal)")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .monospacedDigit()
                    .accessibilityLabel("完成 \(result.goalCount)，目標 \(level.goal)")
            }
        }
    }

    private var metrics: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
            ],
            spacing: 10
        ) {
            ArcadeMetric(label: "分數", value: result.score.formatted())
            ArcadeMetric(
                label: "目標",
                value: "\(result.goalCount)／\(level.goal)"
            )
            ArcadeMetric(label: "最高連段", value: "×\(result.bestCombo)")
            ArcadeMetric(
                label: "接鏢率",
                value: "\(Int((result.metrics.catchRate * 100).rounded()))%"
            )
        }
    }

    @ViewBuilder
    private var souvenirSummary: some View {
        if let collectedSouvenir {
            HStack(spacing: 13) {
                RooBallsSouvenirView(
                    definition: collectedSouvenir,
                    isCollected: true,
                    size: 54
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text("正宗澳洲紀念品到手！")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)

                    Text(
                        "\(collectedSouvenir.tag) 袋鼠蛋蛋・\(souvenirCount)／27"
                    )
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .monospacedDigit()
                }

                Spacer(minLength: 0)
            }
            .padding(13)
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

    private var badgeSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(
                newlyEarnedBadges.isEmpty
                    ? "道路徽章"
                    : "新道路徽章 +\(newlyEarnedBadges.count)"
            )
            .font(.system(size: 14, weight: .black, design: .rounded))
            .foregroundStyle(
                newlyEarnedBadges.isEmpty
                    ? BonzoViewTheme.mutedPaper
                    : BonzoViewTheme.amber
            )

            RoadBadgeStrip(
                earned: earnedBadges,
                newlyEarned: newlyEarnedBadges,
                showsLabels: true
            )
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
        VStack(spacing: 12) {
            if result.isCleared, let onNext {
                Button(action: onNext) {
                    Label(nextActionTitle, systemImage: "arrow.right")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                Button(action: onRetry) {
                    Label("再投一次", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(ArcadeSecondaryButtonStyle())

                Button(action: onMap) {
                    Label("回關卡地圖", systemImage: "map")
                }
                .buttonStyle(ArcadeSecondaryButtonStyle())
            } else if result.isCleared {
                Button(action: onMap) {
                    Label("回關卡地圖", systemImage: "map")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                Button(action: onRetry) {
                    Label("再投一次", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(ArcadeSecondaryButtonStyle())
            } else {
                Button(action: onRetry) {
                    Label("再投一次", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(ArcadePrimaryButtonStyle())

                Button(action: onMap) {
                    Label("回關卡地圖", systemImage: "map")
                }
                .buttonStyle(ArcadeSecondaryButtonStyle())
            }
        }
    }
}
