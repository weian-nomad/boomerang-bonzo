import SwiftUI

struct ResultOverlayView: View {
    let result: GameResult
    let level: LevelDefinition
    let onNext: (() -> Void)?
    let onRetry: () -> Void
    let onMap: () -> Void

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

                        ScoreThresholdsView(
                            twoStarScore: level.star2Threshold,
                            threeStarScore: level.star3Threshold
                        )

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
                StarRatingView(stars: result.stars, size: 27)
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
            ArcadeMetric(label: "單鏢最高", value: result.bestThrow.formatted())
        }
    }

    private var resultCopy: String {
        guard result.isCleared else {
            let remaining = max(0, level.goal - result.goalCount)
            return remaining > 0
                ? "還差 \(remaining)。荒野會等，牠們也只好等。"
                : "分數沒少，只是時間很有意見。"
        }

        switch result.stars {
        case 3:
            return "三顆星。這次牠沒話說。"
        case 2:
            return "過了。還有一顆星在裝忙。"
        default:
            return "有過就算。荒野不查成績單。"
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 12) {
            if result.isCleared, let onNext {
                Button(action: onNext) {
                    Label("前往下一關", systemImage: "arrow.right")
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
