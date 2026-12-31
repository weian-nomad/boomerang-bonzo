import SwiftUI

struct LevelBriefingView: View {
    let level: LevelDefinition
    let record: LevelRecord
    let equippedBoomerang: TourBoomerangID
    let onStart: () -> Void
    let onBack: () -> Void

    @State private var showsChallengeDetails = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var boomerang: TourBoomerangDefinition {
        TourBoomerangCatalog.definition(for: equippedBoomerang)
    }

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: level.palette)

            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        titleBlock
                        if level.id == 1 && !record.isCompleted {
                            firstThrowGuide
                        }
                        essentials
                        challengeDetails
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)

                actionBar
            }
        }
        .preferredColorScheme(.dark)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("第 \(level.chapterIndex) 章・第 \(level.slot) 關")
                .font(.system(.footnote, design: .rounded, weight: .heavy))
                .foregroundStyle(Color(bonzoHex: level.palette.accent))

            Text(level.name)
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.8)
                .minimumScaleFactor(0.7)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)

            Text("\(level.featuredSpecies.name)登場。")
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(BonzoViewTheme.paper.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }


    private var firstThrowGuide: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("第一鏢：三個手勢就會玩")
                .font(.system(.headline, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .accessibilityAddTraits(.isHeader)

            guideStep(symbol: "hand.draw.fill", title: "往上拖曳", detail: "看見瞄準線，把鏢拉向競技靶。")
            guideStep(symbol: "arrow.up.right.circle.fill", title: "放手出鏢", detail: "讓回力鏢穿過靶，不必一直按著。")
            guideStep(symbol: "arrow.left.and.right", title: "左右接回", detail: "在畫面下方滑動，接回你的鏢。")

            Text("第一關命中三個固定競技靶並接回。先玩，再慢慢拿滿徽章。")
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .foregroundStyle(BonzoViewTheme.paper.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(BonzoViewTheme.panel.opacity(0.82)))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(BonzoViewTheme.amber.opacity(0.5), lineWidth: 1) }
        .accessibilityIdentifier("first-throw-guide")
    }

    private func guideStep(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(.title3, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.ink)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 12).fill(BonzoViewTheme.amber))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(detail)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.paper.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var essentials: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                essentialStat(
                    symbol: "target",
                    label: "目標",
                    value: level.goalText
                )
            }

            HStack(spacing: 10) {
                essentialChip(
                    symbol: "clock.fill",
                    text: "\(Int(level.duration)) 秒"
                )
                if level.souvenirSlot != nil {
                    essentialChip(
                        symbol: "key.horizontal.fill",
                        text: "藏著紀念品"
                    )
                }
            }

            Divider()
                .overlay(Color.white.opacity(0.14))

            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .frame(width: 20)
                    .padding(.top, 1)
                Text(level.mechanic)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.paper.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            speciesChips
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(BonzoViewTheme.panel.opacity(0.66))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
    }

    private func essentialStat(
        symbol: String,
        label: String,
        value: String
    ) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .frame(width: 20)
                .padding(.top, 3)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.paper)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label)：\(value)")
    }

    private func essentialChip(symbol: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .black))
            Text(text)
                .font(.system(.caption, design: .rounded, weight: .heavy))
                .monospacedDigit()
        }
        .foregroundStyle(BonzoViewTheme.paper)
        .padding(.horizontal, 10)
        .frame(minHeight: 30)
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.09))
        )
        .accessibilityElement(children: .combine)
    }

    private var speciesChips: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 132), spacing: 7)],
            alignment: .leading,
            spacing: 7
        ) {
            ForEach(
                Array(level.species.enumerated()),
                id: \.offset
            ) { _, appearance in
                HStack(spacing: 6) {
                    Image(systemName: roleSymbol(appearance.role))
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(roleColor(appearance.role))
                    Text(appearance.species.name)
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    Text(roleLabel(appearance.role))
                        .font(.system(.caption2, design: .rounded, weight: .bold))
                        .foregroundStyle(roleColor(appearance.role))
                }
                .padding(.horizontal, 9)
                .frame(minHeight: 30)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(appearance.species.name)，\(roleAccessibilityLabel(appearance.role))"
                )
            }
        }
    }

    private var challengeDetails: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showsChallengeDetails.toggle()
                }
            } label: {
                HStack {
                    Text("挑戰詳情")
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Spacer()
                    HStack(spacing: 8) {
                        RoadBadgeStrip(earned: record.earnedBadges)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(BonzoViewTheme.mutedPaper)
                            .rotationEffect(
                                .degrees(showsChallengeDetails ? 180 : 0)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("挑戰詳情，道路徽章 \(record.earnedBadges.count) 枚，共 3 枚")
            .accessibilityHint(showsChallengeDetails ? "收合徽章與裝備細節" : "展開徽章與裝備細節")

            if showsChallengeDetails {
                VStack(alignment: .leading, spacing: 16) {
                    badgeTargets
                    if level.souvenirSlot != nil {
                        Divider().overlay(Color.white.opacity(0.12))
                        souvenir
                    }
                    Divider().overlay(Color.white.opacity(0.12))
                    equippedLoadout
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .transition(reduceMotion ? .identity : .opacity)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.4))
        )
    }

    private var souvenir: some View {
        HStack(spacing: 12) {
            if let definition = RooBallsCollection.souvenir(
                forLevelID: level.id
            ) {
                RooBallsSouvenirView(
                    definition: definition,
                    isCollected: true,
                    size: 44
                )
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("袋鼠蛋蛋開瓶器・\(level.souvenirSlot?.label ?? "")")
                    .font(.system(.footnote, design: .rounded, weight: .heavy))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text("出程開扣，回程穿過，接住鏢才算收藏。")
                    .font(.system(.caption2, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var badgeTargets: some View {
        VStack(alignment: .leading, spacing: 11) {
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

            Text(
                record.bestScore > 0
                    ? "本機最佳 \(record.bestScore.formatted())"
                    : "本機還沒留下紀錄"
            )
            .font(.system(.caption, design: .rounded, weight: .bold))
            .foregroundStyle(BonzoViewTheme.mutedPaper)
            .monospacedDigit()
        }
        .padding(.top, 4)
    }

    private var equippedLoadout: some View {
        HStack(spacing: 12) {
            TourBoomerangGlyph(id: equippedBoomerang)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(boomerang.id.displayName)
                    .font(.system(.footnote, design: .rounded, weight: .heavy))
                    .foregroundStyle(BonzoViewTheme.paper)

                Text(
                    "飛行 ×\(stat(boomerang.stats.flightSpeed))・回程 ×\(stat(boomerang.stats.returnCurve))・接鏢 \(Int(boomerang.stats.catchRadius)) pt"
                )
                .font(.system(.caption2, design: .rounded, weight: .bold))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button(action: onBack) {
                Image(systemName: "map")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .frame(width: 56, height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .fill(Color.white.opacity(0.10))
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    }
            }
            .accessibilityLabel("回關卡地圖")

            Button(action: onStart) {
                Label("開始第 \(level.id) 關", systemImage: "arrow.right")
            }
            .buttonStyle(ArcadePrimaryButtonStyle())
            .accessibilityIdentifier("level-start-button")
            .accessibilityHint("開始 \(Int(level.duration)) 秒的單機關卡")
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(
            LinearGradient(
                colors: [
                    BonzoViewTheme.ink.opacity(0),
                    BonzoViewTheme.ink.opacity(0.55),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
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
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(
                    record.earnedBadges.contains(kind)
                        ? BonzoViewTheme.amber
                        : BonzoViewTheme.mutedPaper
                )
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text(text)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func roleLabel(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "可碰"
        case .protected: "保護"
        case .mechanism: "機關"
        case .hint: "提示"
        case .scenery: "背景"
        }
    }

    private func roleAccessibilityLabel(_ role: SpeciesRole) -> String {
        switch role {
        case .opponent: "競技對手，可以碰"
        case .protected: "受保護，不能打"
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
