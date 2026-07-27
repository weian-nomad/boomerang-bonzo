import SwiftUI

struct CampaignMapView: View {
    let progress: CampaignProgress
    let onSelect: (LevelDefinition) -> Void

    @State private var showsPrivacy = false

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all.last?.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    LazyVStack(spacing: 14) {
                        ForEach(LevelDefinition.all) { level in
                            let record = progress.record(for: level.id)
                            let unlocked = progress.isUnlocked(levelID: level.id)

                            Button {
                                onSelect(level)
                            } label: {
                                LevelMapCard(
                                    level: level,
                                    record: record,
                                    isUnlocked: unlocked
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(!unlocked)
                            .accessibilityLabel(accessibilityLabel(
                                level: level,
                                record: record,
                                isUnlocked: unlocked
                            ))
                            .accessibilityHint(
                                unlocked
                                    ? "開啟關卡說明"
                                    : "先完成上一關"
                            )
                        }
                    }

                    Button {
                        showsPrivacy = true
                    } label: {
                        Label("隱私與支援", systemImage: "hand.raised.fill")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(BonzoViewTheme.panel.opacity(0.72))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("查看本機資料保存方式與聯絡資訊")
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showsPrivacy) {
            PrivacyPolicyView()
        }
    }

    private var header: some View {
        SunsetGlassPanel {
            VStack(alignment: .leading, spacing: 14) {
                LocalModeBadge()

                Text("五關荒野巡迴")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .tracking(-0.8)
                    .accessibilityAddTraits(.isHeader)

                Text("一支鏢，五種很有意見的動物。")
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)

                Text("紀錄只留在這台 iPhone。不連線，也不交朋友。")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper.opacity(0.82))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func accessibilityLabel(
        level: LevelDefinition,
        record: LevelRecord,
        isUnlocked: Bool
    ) -> String {
        let state = isUnlocked
            ? "\(record.stars) 顆星，最佳 \(record.bestScore) 分"
            : "尚未解鎖"
        return "第 \(level.id) 關，\(level.name)，\(state)"
    }
}

private struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("沒有資料可以賣。")
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)

                    policySection(
                        title: "這款遊戲不收集資料",
                        body: "沒有帳號、廣告、分析、追蹤、藍牙、區網或雲端同步。遊戲不會把個人資料或遊玩資料傳出裝置。"
                    )
                    policySection(
                        title: "進度只留在本機",
                        body: "關卡進度、星等與最佳分數存於這台 iPhone 的 App 儲存空間。移除 App 時，這些資料也會一併移除。"
                    )
                    policySection(
                        title: "需要聯絡",
                        body: "支援信箱：weian@nomadsustaintech.com"
                    )

                    Link(
                        "查看完整隱私權政策",
                        destination: URL(
                            string: "https://github.com/weian-nomad/boomerang-bonzo/blob/main/PRIVACY.md"
                        )!
                    )
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .accessibilityHint("在瀏覽器開啟公開隱私權政策")
                }
                .padding(22)
            }
            .background(BonzoViewTheme.ink.ignoresSafeArea())
            .navigationTitle("隱私與支援")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func policySection(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(BonzoViewTheme.amber)
            Text(body)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct LevelMapCard: View {
    let level: LevelDefinition
    let record: LevelRecord
    let isUnlocked: Bool

    private var accent: Color {
        Color(bonzoHex: level.palette.accent)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(accent.opacity(isUnlocked ? 0.22 : 0.08))
                    Text("\(level.id)")
                        .font(.system(size: 23, weight: .black, design: .rounded))
                        .foregroundStyle(
                            isUnlocked
                                ? accent
                                : BonzoViewTheme.mutedPaper.opacity(0.48)
                        )
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 5) {
                    Text("第 \(level.id) 關")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                    Text(level.name)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                }

                Spacer(minLength: 8)

                if isUnlocked {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(accent)
                        .frame(width: 32, height: 54)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(BonzoViewTheme.mutedPaper.opacity(0.52))
                        .frame(width: 32, height: 54)
                }
            }

            Text(isUnlocked ? level.goalText : "上一關還沒收工。")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(
                    isUnlocked
                        ? BonzoViewTheme.paper.opacity(0.86)
                        : BonzoViewTheme.mutedPaper.opacity(0.60)
                )

            if isUnlocked {
                HStack {
                    StarRatingView(stars: record.stars)
                    Spacer(minLength: 12)
                    Text(
                        record.bestScore > 0
                            ? "最佳 \(record.bestScore.formatted())"
                            : "\(Int(level.duration)) 秒"
                    )
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
                }

                ScoreThresholdsView(
                    twoStarScore: level.star2Threshold,
                    threeStarScore: level.star3Threshold
                )
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(BonzoViewTheme.panel.opacity(isUnlocked ? 0.88 : 0.64))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    isUnlocked
                        ? accent.opacity(0.44)
                        : Color.white.opacity(0.08),
                    lineWidth: 1
                )
        }
        .shadow(
            color: BonzoViewTheme.ink.opacity(isUnlocked ? 0.28 : 0.12),
            radius: 14,
            y: 8
        )
        .opacity(isUnlocked ? 1 : 0.72)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
