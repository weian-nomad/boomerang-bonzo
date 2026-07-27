import SwiftUI

struct LevelBriefingView: View {
    let level: LevelDefinition
    let record: LevelRecord
    let equippedBoomerang: TourBoomerangID
    let onStart: () -> Void
    let onBack: () -> Void

    private var boomerang: TourBoomerangDefinition {
        TourBoomerangCatalog.definition(for: equippedBoomerang)
    }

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
                            safetyRoles
                            if level.souvenirSlot != nil {
                                Divider()
                                    .overlay(Color.white.opacity(0.15))
                                souvenir
                            }
                            Divider()
                                .overlay(Color.white.opacity(0.15))
                            equippedLoadout
                            Divider()
                                .overlay(Color.white.opacity(0.15))
                            badgeTargets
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
            Text("第 \(level.chapterIndex) 章・第 \(level.slot) 關")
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

    private var safetyRoles: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("畫面裡誰能碰")

            ForEach(
                Array(level.species.enumerated()),
                id: \.offset
            ) { _, appearance in
                HStack(spacing: 9) {
                    Image(systemName: roleSymbol(appearance.role))
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(roleColor(appearance.role))
                        .frame(width: 22)
                    Text(appearance.species.name)
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Spacer(minLength: 8)
                    Text(roleLabel(appearance.role))
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var souvenir: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("本關紀念品")

            HStack(spacing: 12) {
                if let definition = RooBallsCollection.souvenir(
                    forLevelID: level.id
                ) {
                    RooBallsSouvenirView(
                        definition: definition,
                        isCollected: true,
                        size: 52
                    )
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("袋鼠蛋蛋開瓶器・\(level.souvenirSlot?.label ?? "")")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Text("出程開扣，回程穿過，最後把鏢接住。收藏才會算數。")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var badgeTargets: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("三枚道路徽章")

            badgeRule(
                .completion,
                label: "完成",
                text: level.badges.completion.text
            )
            badgeRule(
                .technique,
                label: "技巧",
                text: level.badges.technique.text
            )
            badgeRule(
                .mastery,
                label: "大師",
                text: level.badges.mastery.text
            )

            HStack {
                RoadBadgeStrip(
                    earned: record.earnedBadges,
                    showsLabels: false
                )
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

    private var equippedLoadout: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("這次帶哪支鏢")

            HStack(spacing: 12) {
                TourBoomerangGlyph(id: equippedBoomerang)
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    Text(boomerang.id.displayName)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)

                    Text(
                        "飛行 ×\(stat(boomerang.stats.flightSpeed))・回程 ×\(stat(boomerang.stats.returnCurve))・接鏢 \(Int(boomerang.stats.catchRadius)) pt"
                    )
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                }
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

    private func stat(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2)))
    }

    private func badgeRule(
        _ kind: RoadBadgeKind,
        label: String,
        text: String
    ) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: record.earnedBadges.contains(kind)
                  ? "checkmark.seal.fill"
                  : "circle")
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(
                    record.earnedBadges.contains(kind)
                        ? BonzoViewTheme.amber
                        : BonzoViewTheme.mutedPaper
                )
                .frame(width: 21)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(text)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func roleLabel(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "競技對手"
        case .protected: "保護・不能打"
        case .mechanism: "只打機關"
        case .hint: "提示角色"
        case .scenery: "生態背景"
        }
    }

    private func roleSymbol(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "sportscourt.fill"
        case .protected: "shield.fill"
        case .mechanism: "bell.fill"
        case .hint: "waveform"
        case .scenery: "leaf.fill"
        }
    }

    private func roleColor(_ role: SpeciesRole) -> Color {
        switch role {
        case .opponent: BonzoViewTheme.amber
        case .protected: Color(bonzoHex: "#78C9A4")
        case .mechanism: Color(bonzoHex: "#84B9DE")
        case .hint: Color(bonzoHex: "#D4A5E8")
        case .scenery: BonzoViewTheme.mutedPaper
        }
    }
}
