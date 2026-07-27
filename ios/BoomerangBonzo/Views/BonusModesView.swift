import SwiftUI

struct BonusModesView: View {
    let campaign: CampaignProgress
    let profile: PlayerProfile
    let hasFullTourAccess: Bool
    let onSelect: (GameRunDefinition) -> Void
    let onOpenFullTour: () -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: LevelDefinition.all.last?.palette)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SunsetGlassPanel {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("路邊特技")
                                .font(.system(size: 31, weight: .black, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.paper)
                                .accessibilityAddTraits(.isHeader)
                            Text("18 題一鏢小考，再附兩個不需要伺服器的麻煩。")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.mutedPaper)
                        }
                    }

                    forEachChapter
                    extraModes

                    Button(action: onClose) {
                        Label("回到巡迴地圖", systemImage: "map.fill")
                    }
                    .buttonStyle(ArcadeSecondaryButtonStyle())
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private var forEachChapter: some View {
        ForEach(1...9, id: \.self) { chapter in
            let progressUnlocked = campaign.record(for: chapter * 6).stars > 0
            let purchaseLocked = !FullTourAccessPolicy.canAccessStunt(
                chapter: chapter,
                hasFullTour: hasFullTourAccess
            )
            let unlocked = progressUnlocked && !purchaseLocked
            VStack(alignment: .leading, spacing: 10) {
                Text("第 \(chapter) 章特技板")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)

                ForEach(StuntCatalog.all.filter { $0.chapter == chapter }) { stunt in
                    let record = profile.stuntRecords[stunt.id.rawValue]
                    Button {
                        if purchaseLocked {
                            onOpenFullTour()
                        } else {
                            onSelect(.stunt(stunt))
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(
                                systemName: purchaseLocked
                                    ? "lock.fill"
                                    : record?.completed == true
                                        ? "checkmark.seal.fill"
                                        : unlocked ? "scope" : "lock.fill"
                            )
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(
                                    record?.completed == true
                                        ? BonzoViewTheme.amber
                                        : BonzoViewTheme.mutedPaper
                                )
                                .frame(width: 32)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(stunt.name)
                                    .font(.system(size: 16, weight: .black, design: .rounded))
                                    .foregroundStyle(BonzoViewTheme.paper)
                                Text(
                                    purchaseLocked
                                        ? "完整巡迴內容"
                                        : unlocked
                                            ? stunt.briefing
                                            : "通過本章 Boss 後開放"
                                )
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                                    .lineLimit(2)
                            }

                            Spacer(minLength: 6)

                            Text("\(Int(stunt.duration))s")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(BonzoViewTheme.mutedPaper)
                                .monospacedDigit()
                        }
                        .padding(13)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(BonzoViewTheme.panel.opacity(unlocked ? 0.82 : 0.48))
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!progressUnlocked && !purchaseLocked)
                }
            }
        }
    }

    private var extraModes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("巡迴後")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)

            extraModeCard(
                title: "Rodeo Run",
                subtitle: "三分鐘，三次失接。波次全部在本機重組。",
                record: profile.rodeoRecord,
                run: .rodeo
            )
            extraModeCard(
                title: "Boss Rush",
                subtitle: "九名 Boss 連戰，只給三次失接。",
                record: profile.bossRushRecord,
                run: .bossRush
            )
        }
    }

    private func extraModeCard(
        title: String,
        subtitle: String,
        record: BonusRunRecord,
        run: GameRunDefinition
    ) -> some View {
        let progressUnlocked = campaign.record(for: 54).stars > 0
        let purchaseLocked = !FullTourAccessPolicy.canAccessEndgame(
            hasFullTour: hasFullTourAccess
        )
        let unlocked = progressUnlocked && !purchaseLocked
        return Button {
            if purchaseLocked {
                onOpenFullTour()
            } else {
                onSelect(run)
            }
        } label: {
            HStack(spacing: 12) {
                Image(
                    systemName: unlocked
                        ? "flag.checkered"
                        : "lock.fill"
                )
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(unlocked ? BonzoViewTheme.amber : BonzoViewTheme.mutedPaper)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Text(
                        purchaseLocked
                            ? "完整巡迴內容"
                            : unlocked ? subtitle : "通過第 54 關後開放"
                    )
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                    if record.bestScore > 0 {
                        Text(
                            "本機最佳 \(record.bestScore.formatted())・連段 ×\(record.bestCombo)・接鏢 \(Int((record.bestCatchRate * 100).rounded()))%"
                        )
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(BonzoViewTheme.panel.opacity(unlocked ? 0.84 : 0.48))
            )
        }
        .buttonStyle(.plain)
        .disabled(!progressUnlocked && !purchaseLocked)
    }
}

struct BonusResultOverlayView: View {
    let run: GameRunDefinition
    let result: GameResult
    let onRetry: () -> Void
    let onModes: () -> Void
    let onMap: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.56)
                .ignoresSafeArea()

            SunsetGlassPanel {
                VStack(alignment: .leading, spacing: 18) {
                    LocalModeBadge()

                    Text(run.title)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.amber)

                    Text(result.isCleared ? "特技完成。" : "這次公路不蓋章。")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .tracking(-0.6)
                        .accessibilityAddTraits(.isHeader)

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10),
                        ],
                        spacing: 10
                    ) {
                        ArcadeMetric(label: "分數", value: result.score.formatted())
                        ArcadeMetric(label: "最高連段", value: "×\(result.bestCombo)")
                        ArcadeMetric(
                            label: "Perfect",
                            value: result.metrics.perfectCatches.formatted()
                        )
                        ArcadeMetric(
                            label: "接鏢率",
                            value: "\(Int((result.metrics.catchRate * 100).rounded()))%"
                        )
                    }

                    Button(action: onRetry) {
                        Label("再跑一次", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(ArcadePrimaryButtonStyle())

                    Button(action: onModes) {
                        Label("回特技板", systemImage: "flag.checkered")
                    }
                    .buttonStyle(ArcadeSecondaryButtonStyle())

                    Button(action: onMap) {
                        Label("回巡迴地圖", systemImage: "map.fill")
                    }
                    .buttonStyle(ArcadeSecondaryButtonStyle())
                }
            }
            .padding(18)
        }
        .preferredColorScheme(.dark)
    }
}
