import SwiftUI

struct CampaignMapView: View {
    let progress: CampaignProgress
    let profile: PlayerProfile
    let hasFullTourAccess: Bool
    let onSelect: (LevelDefinition) -> Void
    let onOpenFullTour: () -> Void
    let onOpenCollection: () -> Void
    let onOpenFieldGuide: () -> Void
    let onOpenLoadout: () -> Void
    let onOpenSettings: () -> Void
    let onOpenBonusModes: () -> Void

    @State private var expandedChapter: CampaignChapter = .newSouthWales
    @State private var showsPrivacy = false

    private var completedLevelCount: Int {
        LevelDefinition.all.filter {
            progress.record(for: $0.id).isCompleted
        }.count
    }

    private var earnedBadgeCount: Int {
        progress.earnedBadgeCount
    }

    private var mapPalette: LevelPalette {
        progress.unlockedCosmetics.contains(.nightTourMap)
            ? CampaignChapter.tasmania.palette
            : expandedChapter.palette
    }

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: mapPalette)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    quickActions
                    tourMap
                    privacyButton
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 42)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showsPrivacy) {
            PrivacyPolicyView()
        }
        .onAppear {
            expandedChapter = latestUnlockedChapter
        }
    }

    private var header: some View {
        SunsetGlassPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    LocalModeBadge()

                    Spacer(minLength: 0)

                    fullTourStatus
                }

                if progress.unlockedCosmetics.contains(.trueBonzoFrame) {
                    Label("TRUE BONZO・162／162", systemImage: "crown.fill")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.amber)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 34)
                        .background(
                            Capsule(style: .continuous)
                                .fill(BonzoViewTheme.ink.opacity(0.42))
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .stroke(BonzoViewTheme.amber, lineWidth: 2)
                        }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("全澳巡迴")
                        .font(.system(.largeTitle, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .tracking(-0.7)
                        .accessibilityAddTraits(.isHeader)

                    Text(
                        hasFullTourAccess
                            ? "九章公路。五十四關。購買後完全離線遊玩。"
                            : "前 12 關免費。喜歡手感，再一次解鎖完整巡迴。"
                    )
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .fixedSize(horizontal: false, vertical: true)
                }

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                    ],
                    spacing: 8
                ) {
                    dashboardMetric(
                        title: "主關",
                        value: "\(completedLevelCount)／54",
                        symbol: "map.fill"
                    )
                    dashboardMetric(
                        title: "道路徽章",
                        value: "\(earnedBadgeCount)／162",
                        symbol: "seal.fill"
                    )
                    dashboardMetric(
                        title: "紀念品",
                        value: "\(profile.souvenirCount)／27",
                        symbol: "shippingbox.fill"
                    )
                    dashboardMetric(
                        title: "裝備鏢",
                        value: profile.equippedBoomerang.displayName,
                        symbol: "scope"
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var fullTourStatus: some View {
        if hasFullTourAccess {
            Label("完整巡迴", systemImage: "checkmark.seal.fill")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.amber)
                .padding(.horizontal, 11)
                .frame(minHeight: 34)
                .background(
                    Capsule(style: .continuous)
                        .fill(BonzoViewTheme.ink.opacity(0.42))
                )
                .accessibilityLabel("完整澳洲巡迴已解鎖")
        } else {
            Button(action: onOpenFullTour) {
                Label("完整巡迴", systemImage: "map.fill")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.ink)
                    .padding(.horizontal, 11)
                    .frame(minHeight: 34)
                    .background(
                        Capsule(style: .continuous)
                            .fill(BonzoViewTheme.amber)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("full-tour-map-button")
            .accessibilityHint("查看一次購買永久解鎖的內容")
        }
    }

    private func dashboardMetric(
        title: String,
        value: String,
        symbol: String
    ) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.caption2, design: .rounded, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                Text(value)
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .padding(.horizontal, 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.32))
        )
        .accessibilityElement(children: .combine)
    }

    private var quickActions: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
            ],
            spacing: 10
        ) {
            mapAction(
                title: "收藏櫃",
                detail: "\(profile.souvenirCount)／27",
                symbol: "shippingbox.fill",
                action: onOpenCollection
            )
            mapAction(
                title: "全澳動物圖鑑",
                detail: "45 種・5 種職能",
                symbol: "pawprint.fill",
                action: onOpenFieldGuide
            )
            mapAction(
                title: "Roadhouse 鏢架",
                detail: profile.equippedBoomerang.displayName,
                symbol: "scope",
                action: onOpenLoadout
            )
            mapAction(
                title: "特技與連戰",
                detail: "18 題・Rodeo・Boss Rush",
                symbol: "flag.checkered",
                action: onOpenBonusModes
            )
            mapAction(
                title: "設定",
                detail: "聲音・震動・輔助",
                symbol: "slider.horizontal.3",
                action: onOpenSettings
            )
        }
    }

    private func mapAction(
        title: String,
        detail: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Text(detail)
                        .font(.system(.caption2, design: .rounded, weight: .semibold))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(BonzoViewTheme.panel.opacity(0.78))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var tourMap: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("澳洲巡迴公路")
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .accessibilityAddTraits(.isHeader)
                    Text("通過每章 Boss，下一段公路才會開。")
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                }

                Spacer()

                Image(systemName: "location.north.fill")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .accessibilityLabel("地圖北方")
            }

            VStack(spacing: 0) {
                ForEach(Array(CampaignChapter.allCases.enumerated()), id: \.element) {
                    index,
                    chapter in
                    chapterSection(chapter, index: index)

                    if let next = CampaignChapter(rawValue: chapter.rawValue + 1) {
                        MapRoadConnector(
                            fromLeading: chapterIsLeading(index),
                            toLeading: chapterIsLeading(index + 1),
                            showsFerry: next == .tasmania
                        )
                        .frame(height: next == .tasmania ? 78 : 54)
                        .accessibilityHidden(true)
                    }
                }
            }
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(BonzoViewTheme.panel.opacity(0.46))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
        }
    }

    @ViewBuilder
    private func chapterSection(
        _ chapter: CampaignChapter,
        index: Int
    ) -> some View {
        let progressUnlocked = isChapterProgressUnlocked(chapter)
        let purchaseLocked = !FullTourAccessPolicy.canAccessChapter(
            chapter.rawValue,
            hasFullTour: hasFullTourAccess
        )
        let unlocked = progressUnlocked && !purchaseLocked
        let completed = isChapterCompleted(chapter)
        let leading = chapterIsLeading(index)

        VStack(spacing: 10) {
            Button {
                if purchaseLocked {
                    onOpenFullTour()
                } else if progressUnlocked {
                    expandedChapter = chapter
                }
            } label: {
                ChapterMapMarker(
                    chapter: chapter,
                    isLeading: leading,
                    isUnlocked: unlocked,
                    isPurchaseLocked: purchaseLocked,
                    isCompleted: completed,
                    isExpanded: expandedChapter == chapter
                )
            }
            .buttonStyle(.plain)
            .disabled(!progressUnlocked && !purchaseLocked)
            .accessibilityLabel(chapterAccessibilityLabel(
                chapter,
                unlocked: unlocked,
                purchaseLocked: purchaseLocked,
                completed: completed
            ))
            .accessibilityHint(
                purchaseLocked
                    ? "查看完整澳洲巡迴"
                    : unlocked
                        ? "展開本章六個關卡"
                        : "先通過上一章 Boss"
            )

            if expandedChapter == chapter, unlocked {
                ChapterLevelRoute(
                    levels: levels(in: chapter),
                    progress: progress,
                    onSelect: onSelect
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 12)
        .animation(.easeInOut(duration: 0.22), value: expandedChapter)
    }

    private var privacyButton: some View {
        Button {
            showsPrivacy = true
        } label: {
            Label("隱私與支援", systemImage: "hand.raised.fill")
                .font(.system(.body, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.paper)
                .frame(maxWidth: .infinity, minHeight: 56)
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
        .accessibilityHint("查看本機資料保存方式與支援資訊")
    }

    private var latestUnlockedChapter: CampaignChapter {
        CampaignChapter.allCases.last {
            isChapterProgressUnlocked($0)
                && FullTourAccessPolicy.canAccessChapter(
                    $0.rawValue,
                    hasFullTour: hasFullTourAccess
                )
        }
            ?? .newSouthWales
    }

    private func levels(in chapter: CampaignChapter) -> [LevelDefinition] {
        LevelDefinition.all.filter { $0.chapter == chapter }
    }

    private func chapterIsLeading(_ index: Int) -> Bool {
        [true, false, true, false, false, true, false, true, false][index]
    }

    private func isChapterProgressUnlocked(
        _ chapter: CampaignChapter
    ) -> Bool {
        if chapter == .newSouthWales {
            return true
        }
        if chapter == .actFinals {
            return CampaignChapter.allCases
                .filter { $0 != .actFinals }
                .allSatisfy(isChapterCompleted)
        }
        return progress.record(for: (chapter.rawValue - 1) * 6).isCompleted
    }

    private func isChapterCompleted(_ chapter: CampaignChapter) -> Bool {
        progress.record(for: chapter.rawValue * 6).isCompleted
    }

    private func chapterAccessibilityLabel(
        _ chapter: CampaignChapter,
        unlocked: Bool,
        purchaseLocked: Bool,
        completed: Bool
    ) -> String {
        if purchaseLocked {
            return "第 \(chapter.rawValue) 章，\(chapter.name)，屬於完整澳洲巡迴"
        }
        if completed {
            return "第 \(chapter.rawValue) 章，\(chapter.name)，已通過並取得章印"
        }
        if unlocked {
            return "第 \(chapter.rawValue) 章，\(chapter.name)，已解鎖"
        }
        return "第 \(chapter.rawValue) 章，\(chapter.name)，尚未解鎖"
    }
}

private struct ChapterMapMarker: View {
    let chapter: CampaignChapter
    let isLeading: Bool
    let isUnlocked: Bool
    let isPurchaseLocked: Bool
    let isCompleted: Bool
    let isExpanded: Bool

    private var accent: Color {
        Color(bonzoHex: chapter.palette.accent)
    }

    var body: some View {
        HStack(spacing: 12) {
            if !isLeading {
                Spacer(minLength: 20)
                chapterLabel
            }

            ZStack {
                Circle()
                    .fill(
                        isUnlocked
                            ? BonzoViewTheme.ink.opacity(0.94)
                            : BonzoViewTheme.ink.opacity(0.64)
                    )
                Circle()
                    .stroke(
                        isExpanded
                            ? accent
                            : Color.white.opacity(isUnlocked ? 0.22 : 0.08),
                        lineWidth: isExpanded ? 4 : 2
                    )
                Circle()
                    .trim(from: 0.08, to: 0.88)
                    .stroke(
                        accent.opacity(isUnlocked ? 0.68 : 0.16),
                        style: StrokeStyle(lineWidth: 3, dash: [3, 5])
                    )
                    .rotationEffect(.degrees(-30))

                if isPurchaseLocked {
                    VStack(spacing: 1) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 20, weight: .black))
                        Text("FULL")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(BonzoViewTheme.amber)
                } else if isCompleted {
                    VStack(spacing: 0) {
                        Image(systemName: "seal.fill")
                            .font(.system(size: 25, weight: .black))
                        Text("章印")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(accent)
                } else if isUnlocked {
                    Text("\(chapter.rawValue)")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(accent)
                        .monospacedDigit()
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(BonzoViewTheme.mutedPaper.opacity(0.42))
                }
            }
            .frame(width: 76, height: 76)
            .shadow(color: accent.opacity(isExpanded ? 0.34 : 0.12), radius: 12)

            if isLeading {
                chapterLabel
                Spacer(minLength: 20)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 92)
        .contentShape(Rectangle())
        .opacity(isUnlocked ? 1 : 0.62)
    }

    private var chapterLabel: some View {
        VStack(
            alignment: isLeading ? .leading : .trailing,
            spacing: 4
        ) {
            Text("第 \(chapter.rawValue) 章")
                .font(.system(.caption, design: .rounded, weight: .black))
                .foregroundStyle(accent)
            Text(chapter.name)
                .font(.system(.headline, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .multilineTextAlignment(isLeading ? .leading : .trailing)
                .fixedSize(horizontal: false, vertical: true)
            Text(
                isPurchaseLocked
                    ? "完整巡迴內容"
                    : isCompleted
                        ? "章印已蓋"
                        : isUnlocked ? "點一下展開" : "公路未開"
            )
                .font(.system(.caption2, design: .rounded, weight: .semibold))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
        }
        .frame(maxWidth: 190, alignment: isLeading ? .leading : .trailing)
    }
}

private struct MapRoadConnector: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let fromLeading: Bool
    let toLeading: Bool
    let showsFerry: Bool

    @State private var ferryAtFarBank = false

    var body: some View {
        GeometryReader { proxy in
            let from = CGPoint(
                x: fromLeading ? proxy.size.width * 0.18 : proxy.size.width * 0.82,
                y: 0
            )
            let to = CGPoint(
                x: toLeading ? proxy.size.width * 0.18 : proxy.size.width * 0.82,
                y: proxy.size.height
            )

            ZStack {
                Path { path in
                    path.move(to: from)
                    path.addCurve(
                        to: to,
                        control1: CGPoint(x: from.x, y: proxy.size.height * 0.48),
                        control2: CGPoint(x: to.x, y: proxy.size.height * 0.52)
                    )
                }
                .stroke(
                    BonzoViewTheme.amber.opacity(0.44),
                    style: StrokeStyle(
                        lineWidth: 3,
                        lineCap: .round,
                        dash: [4, 8]
                    )
                )

                if showsFerry {
                    VStack(spacing: 1) {
                        Image(systemName: "ferry.fill")
                            .font(.system(size: 23, weight: .black))
                        Image(systemName: "water.waves")
                            .font(.system(size: 17, weight: .bold))
                    }
                    .foregroundStyle(BonzoViewTheme.paper)
                    .padding(7)
                    .background(Circle().fill(Color(bonzoHex: "#315E70")))
                    .offset(
                        x: reduceMotion ? 0 : (ferryAtFarBank ? 16 : -16)
                    )
                    .onAppear {
                        guard !reduceMotion else { return }
                        withAnimation(
                            .easeInOut(duration: 1.8)
                                .repeatForever(autoreverses: true)
                        ) {
                            ferryAtFarBank = true
                        }
                    }
                }
            }
        }
    }
}

private struct ChapterLevelRoute: View {
    let levels: [LevelDefinition]
    let progress: CampaignProgress
    let onSelect: (LevelDefinition) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(levels.enumerated()), id: \.element.id) {
                index,
                level in
                levelRow(level, index: index)

                if index < levels.count - 1 {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 14)
                        .overlay {
                            VStack(spacing: 3) {
                                ForEach(0..<3, id: \.self) { _ in
                                    Circle()
                                        .fill(BonzoViewTheme.amber.opacity(0.42))
                                        .frame(width: 3, height: 3)
                                }
                            }
                        }
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(BonzoViewTheme.ink.opacity(0.34))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        }
    }

    private func levelRow(
        _ level: LevelDefinition,
        index: Int
    ) -> some View {
        let record = progress.record(for: level.id)
        let unlocked = progress.isUnlocked(levelID: level.id)
        let leading = index.isMultiple(of: 2)

        return Button {
            onSelect(level)
        } label: {
            HStack(spacing: 12) {
                if !leading {
                    Spacer(minLength: 20)
                    levelLabel(level, record: record, alignment: .trailing)
                }

                LevelRoadNode(
                    level: level,
                    record: record,
                    isUnlocked: unlocked
                )

                if leading {
                    levelLabel(level, record: record, alignment: .leading)
                    Spacer(minLength: 20)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 68)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .opacity(unlocked ? 1 : 0.55)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(levelAccessibilityLabel(
            level,
            record: record,
            unlocked: unlocked
        ))
        .accessibilityHint(unlocked ? "開啟關卡說明" : "先完成前一關")
    }

    private func levelLabel(
        _ level: LevelDefinition,
        record: LevelRecord,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            HStack(spacing: 5) {
                if level.isBoss {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(BonzoViewTheme.amber)
                }
                Text(level.name)
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
            }

            RoadBadgeStrip(earned: record.earnedBadges)

            if record.bestScore > 0 {
                Text("最佳 \(record.bestScore.formatted())")
                    .font(.system(.caption2, design: .rounded, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .monospacedDigit()
            }
        }
        .frame(
            maxWidth: 190,
            alignment: alignment == .leading ? .leading : .trailing
        )
    }

    private func levelAccessibilityLabel(
        _ level: LevelDefinition,
        record: LevelRecord,
        unlocked: Bool
    ) -> String {
        guard unlocked else {
            return "第 \(level.id) 關，\(level.name)，尚未解鎖"
        }
        return "第 \(level.id) 關，\(level.name)，道路徽章 \(record.earnedBadges.count) 枚，共 3 枚"
    }
}

private struct LevelRoadNode: View {
    let level: LevelDefinition
    let record: LevelRecord
    let isUnlocked: Bool

    private var accent: Color {
        Color(bonzoHex: level.palette.accent)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    record.isCompleted
                        ? accent.opacity(0.26)
                        : BonzoViewTheme.panel.opacity(0.94)
                )
            Circle()
                .stroke(
                    isUnlocked ? accent.opacity(0.72) : Color.white.opacity(0.10),
                    lineWidth: level.isBoss ? 3 : 2
                )

            if isUnlocked {
                if level.isBoss {
                    Image(systemName: record.isCompleted ? "crown.fill" : "crown")
                        .font(.system(size: 21, weight: .black))
                        .foregroundStyle(accent)
                } else {
                    Text("\(level.slot)")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(accent)
                        .monospacedDigit()
                }
            } else {
                Image(systemName: "lock.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper.opacity(0.44))
            }
        }
        .frame(width: level.isBoss ? 60 : 54, height: level.isBoss ? 60 : 54)
        .shadow(
            color: accent.opacity(record.isCompleted ? 0.28 : 0.08),
            radius: 8
        )
    }
}

private struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("沒有資料可以賣。")
                        .font(.system(.largeTitle, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)

                    policySection(
                        title: "這款遊戲不收集資料",
                        body: "沒有帳號、廣告、分析、追蹤、藍牙、區網或雲端同步。開發者不會收到遊玩資料或付款資料。"
                    )
                    policySection(
                        title: "進度只留在本機",
                        body: "關卡、道路徽章、最佳分數、袋鼠蛋蛋開瓶器收藏、迴力鏢裝備、特技紀錄與設定，都存於這台 iPhone 的 App 儲存空間。移除 App 時，這些資料也會一併移除。"
                    )
                    policySection(
                        title: "購買由 App Store 處理",
                        body: "購買、恢復、退款與家庭共享由 Apple 處理。App 只在 Keychain 保存最小化的已驗證解鎖狀態，讓購買後能離線遊玩；重新安裝或換機時可使用「恢復購買」重新核對。"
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
                    .font(.system(.body, design: .rounded, weight: .heavy))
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
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(BonzoViewTheme.amber)
            Text(body)
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
