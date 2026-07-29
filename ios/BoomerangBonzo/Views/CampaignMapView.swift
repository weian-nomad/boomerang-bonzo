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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
                VStack(alignment: .leading, spacing: 16) {
                    titleRow
                    heroCard
                    iconRow
                    tourMap
                    footer
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 42)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showsPrivacy) {
            PrivacyPolicyView()
        }
        .onAppear {
            expandedChapter = heroLevel.map(\.chapter) ?? latestUnlockedChapter
        }
    }

    private var titleRow: some View {
        HStack(spacing: 10) {
            Text("全澳巡迴")
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .tracking(-0.5)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 0)

            fullTourStatus
        }
    }

    /// The next thing to play, promoted to the very top of the map.
    private var heroLevel: LevelDefinition? {
        LevelDefinition.all.first {
            progress.isUnlocked(levelID: $0.id)
                && !progress.record(for: $0.id).isCompleted
                && FullTourAccessPolicy.canAccessCampaignLevel(
                    $0.id,
                    hasFullTour: hasFullTourAccess
                )
        }
    }

    @ViewBuilder
    private var heroCard: some View {
        if let level = heroLevel {
            let isFresh = completedLevelCount == 0
            Button {
                onSelect(level)
            } label: {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("\(level.chapter.name)・第 \(level.slot) 關")
                            .font(.system(.caption, design: .rounded, weight: .heavy))
                            .foregroundStyle(BonzoViewTheme.ink.opacity(0.7))
                        Text(isFresh ? "開始「\(level.name)」" : "繼續「\(level.name)」")
                            .font(.system(.title3, design: .rounded, weight: .black))
                            .foregroundStyle(BonzoViewTheme.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("主關 \(completedLevelCount)／54・徽章 \(earnedBadgeCount)／162")
                            .font(.system(.caption2, design: .rounded, weight: .bold))
                            .foregroundStyle(BonzoViewTheme.ink.opacity(0.62))
                            .monospacedDigit()
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 37, weight: .black))
                        .foregroundStyle(BonzoViewTheme.ink.opacity(0.85))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(BonzoViewTheme.amber)
                )
                .shadow(
                    color: BonzoViewTheme.ink.opacity(0.3),
                    radius: 14,
                    y: 8
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                "\(isFresh ? "開始" : "繼續")第 \(level.id) 關，\(level.name)"
            )
            .accessibilityHint("開啟關卡說明")
        } else if !hasFullTourAccess {
            Button(action: onOpenFullTour) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("前 12 關都通了")
                            .font(.system(.caption, design: .rounded, weight: .heavy))
                            .foregroundStyle(BonzoViewTheme.ink.opacity(0.7))
                        Text("解鎖完整澳洲巡迴")
                            .font(.system(.title3, design: .rounded, weight: .black))
                            .foregroundStyle(BonzoViewTheme.ink)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "map.fill")
                        .font(.system(size: 30, weight: .black))
                        .foregroundStyle(BonzoViewTheme.ink.opacity(0.85))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(BonzoViewTheme.amber)
                )
            }
            .buttonStyle(.plain)
            .accessibilityHint("查看一次購買永久解鎖的內容")
        } else {
            HStack(spacing: 12) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                VStack(alignment: .leading, spacing: 4) {
                    Text("五十四關全數通過")
                        .font(.system(.headline, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                    Text("徽章 \(earnedBadgeCount)／162。挑喜歡的路段再跑一次。")
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(BonzoViewTheme.mutedPaper)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(BonzoViewTheme.panel.opacity(0.78))
            )
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private var fullTourStatus: some View {
        if hasFullTourAccess {
            Label("完整巡迴", systemImage: "checkmark.seal.fill")
                .font(.system(.caption, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .padding(.horizontal, 11)
                .frame(minHeight: 44)
                .background(
                    Capsule(style: .continuous)
                        .fill(BonzoViewTheme.ink.opacity(0.42))
                )
                .accessibilityLabel("完整澳洲巡迴已解鎖")
        } else {
            Button(action: onOpenFullTour) {
                Label("完整巡迴", systemImage: "map.fill")
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.ink)
                    .padding(.horizontal, 11)
                    .frame(minHeight: 44)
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

    private var iconRow: some View {
        HStack(spacing: 8) {
            iconAction(
                title: "收藏櫃",
                symbol: "shippingbox.fill",
                detail: "袋鼠蛋蛋 \(profile.souvenirCount)／27",
                action: onOpenCollection
            )
            iconAction(
                title: "圖鑑",
                symbol: "pawprint.fill",
                detail: "45 種澳洲動物圖鑑",
                action: onOpenFieldGuide
            )
            iconAction(
                title: "鏢架",
                symbol: "scope",
                detail: "目前裝備 \(profile.equippedBoomerang.displayName)",
                action: onOpenLoadout
            )
            iconAction(
                title: "特技",
                symbol: "flag.checkered",
                detail: "特技、Rodeo 與 Boss Rush",
                action: onOpenBonusModes
            )
            iconAction(
                title: "設定",
                symbol: "slider.horizontal.3",
                detail: "聲音、震動與輔助",
                action: onOpenSettings
            )
        }
    }

    private func iconAction(
        title: String,
        symbol: String,
        detail: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .frame(width: 46, height: 46)
                    .background(
                        Circle()
                            .fill(BonzoViewTheme.panel.opacity(0.78))
                    )
                    .overlay {
                        Circle()
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    }
                Text(title)
                    .font(.system(.caption2, design: .rounded, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(detail)
    }

    private var tourMap: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("巡迴公路")
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                Text("通過每章 Boss 開下一段")
                    .font(.system(.caption2, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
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
                        .frame(height: next == .tasmania ? 64 : 44)
                        .accessibilityHidden(true)
                    }
                }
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
                .transition(
                    reduceMotion
                        ? .identity
                        : .opacity.combined(with: .move(edge: .top))
                )
            }
        }
        .padding(.horizontal, 12)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.22),
            value: expandedChapter
        )
    }

    private var footer: some View {
        VStack(spacing: 10) {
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

            HStack(spacing: 14) {
                LocalModeBadge()

                Spacer(minLength: 0)

                Button {
                    showsPrivacy = true
                } label: {
                    Label("隱私與支援", systemImage: "hand.raised.fill")
                        .font(.system(.footnote, design: .rounded, weight: .heavy))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(
                            Capsule(style: .continuous)
                                .fill(BonzoViewTheme.panel.opacity(0.72))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityHint("查看本機資料保存方式與支援資訊")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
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
                        : isUnlocked
                            ? (isExpanded ? "目前路段" : "點一下展開")
                            : "公路未開"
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
        VStack(spacing: 6) {
            ForEach(levels, id: \.id) { level in
                levelRow(level)
            }
        }
        .padding(.bottom, 4)
    }

    private func levelRow(_ level: LevelDefinition) -> some View {
        let record = progress.record(for: level.id)
        let unlocked = progress.isUnlocked(levelID: level.id)

        return Button {
            onSelect(level)
        } label: {
            HStack(spacing: 12) {
                LevelRoadNode(
                    level: level,
                    record: record,
                    isUnlocked: unlocked
                )

                HStack(spacing: 5) {
                    if level.isBoss {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(BonzoViewTheme.amber)
                    }
                    Text(level.name)
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 8)

                RoadBadgeStrip(earned: record.earnedBadges)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(BonzoViewTheme.ink.opacity(0.30))
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(levelAccessibilityLabel(
                level,
                record: record,
                unlocked: unlocked
            ))
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .opacity(unlocked ? 1 : 0.55)
        .accessibilityHint(unlocked ? "開啟關卡說明" : "先完成前一關")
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
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(accent)
                } else {
                    Text("\(level.slot)")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(accent)
                        .monospacedDigit()
                }
            } else {
                Image(systemName: "lock.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper.opacity(0.44))
            }
        }
        .frame(width: level.isBoss ? 48 : 44, height: level.isBoss ? 48 : 44)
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
