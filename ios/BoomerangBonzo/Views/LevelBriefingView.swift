import SwiftUI

struct LevelBriefingView: View {
    let level: LevelDefinition
    let record: LevelRecord
    let onStart: () -> Void
    let onBack: () -> Void

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: level.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    LocalModeBadge()

                    titleBlock

                    SunsetGlassPanel {
                        VStack(alignment: .leading, spacing: 18) {
                            objective
                            Divider()
                                .overlay(Color.white.opacity(0.15))
                            mechanic
                            Divider()
                                .overlay(Color.white.opacity(0.15))
                            scoreTargets
                        }
                    }

                    actions
                }
                .padding(.horizontal, 18)
                .padding(.top, 24)
                .padding(.bottom, 36)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("第 \(level.id) 關")
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(bonzoHex: level.palette.accent))

            Text(level.name)
                .font(.system(size: 38, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-1)
                .minimumScaleFactor(0.74)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)

            Text(level.briefing)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private var objective: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionLabel("這關要做什麼")

            Text(level.goalText)
                .font(.system(size: 23, weight: .heavy, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                ArcadeMetric(
                    label: "目標",
                    value: "\(level.goal)"
                )
                ArcadeMetric(
                    label: "時間",
                    value: "\(Int(level.duration)) 秒"
                )
            }
        }
    }

    private var mechanic: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionLabel("這次多一點麻煩")
            Text(level.mechanic)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var scoreTargets: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("星等只看分數")

            ScoreThresholdsView(
                twoStarScore: level.star2Threshold,
                threeStarScore: level.star3Threshold
            )

            HStack {
                StarRatingView(stars: record.stars)
                Spacer(minLength: 14)
                Text(
                    record.bestScore > 0
                        ? "本機最佳 \(record.bestScore.formatted())"
                        : "本機還沒留下紀錄"
                )
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .monospacedDigit()
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button(action: onStart) {
                Label("開始第 \(level.id) 關", systemImage: "arrow.right")
            }
            .buttonStyle(ArcadePrimaryButtonStyle())
            .accessibilityHint("開始 \(Int(level.duration)) 秒的單機關卡")

            Button(action: onBack) {
                Label("回關卡地圖", systemImage: "map")
            }
            .buttonStyle(ArcadeSecondaryButtonStyle())
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .foregroundStyle(BonzoViewTheme.mutedPaper)
            .textCase(.uppercase)
    }
}
