import SwiftUI

struct PostLevelTwelveUnlockTransitionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onComplete: () -> Void

    @State private var phase: UnlockTransitionPhase = .wombatFarewell
    @State private var wombatHasDeparted = false
    @State private var stampIsSet = false
    @State private var illuminatedRegionCount = 0
    @State private var ferryProgress: CGFloat = 0
    @State private var hasCompleted = false

    private var backdropPalette: LevelPalette {
        phase.rawValue >= UnlockTransitionPhase.regions.rawValue
            ? CampaignChapter.tasmania.palette
            : CampaignChapter.victoria.palette
    }

    var body: some View {
        ZStack {
            SunsetBackdrop(palette: backdropPalette)

            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        transitionHeader

                        phaseContent
                            .frame(maxWidth: .infinity)
                            .id(phase)
                            .transition(phaseTransition)
                            .contentShape(Rectangle())
                            .onTapGesture(perform: advance)
                            .accessibilityAction(named: "快轉下一幕", advance)

                        stageProgress

                        actionButton
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
                    .padding(.bottom, 28)
                    .frame(
                        minHeight: proxy.size.height,
                        alignment: .center
                    )
                }
                .scrollIndicators(.hidden)
            }
        }
        .preferredColorScheme(.dark)
        .task(id: phase) {
            await runCurrentPhase()
        }
    }

    private var phaseTransition: AnyTransition {
        if reduceMotion {
            return .opacity
        }

        return .asymmetric(
            insertion: .opacity.combined(with: .scale(scale: 0.96)),
            removal: .opacity
        )
    }

    private var transitionHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "seal.fill")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("澳洲巡迴")
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .foregroundStyle(BonzoViewTheme.paper)
                Text("維多利亞完成・公路正在往南開")
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
            }

            Spacer(minLength: 0)

            Text("\(phase.rawValue + 1)／\(UnlockTransitionPhase.allCases.count)")
                .font(.system(.caption, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .monospacedDigit()
        }
        .padding(.horizontal, 15)
        .frame(minHeight: 58)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(BonzoViewTheme.panel.opacity(0.76))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "澳洲巡迴，維多利亞完成，轉場第 \(phase.rawValue + 1) 幕，共 \(UnlockTransitionPhase.allCases.count) 幕"
        )
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch phase {
        case .wombatFarewell:
            SunsetGlassPanel {
                VStack(spacing: 16) {
                    SalutingWombatView()
                        .frame(width: 230, height: 220)
                        .offset(
                            x: reduceMotion || !wombatHasDeparted
                                ? 0
                                : 300
                        )
                        .opacity(wombatHasDeparted ? 0 : 1)
                        .accessibilityHidden(true)

                    transitionTitle(
                        eyebrow: "第 12 關完成",
                        title: "袋熊 Boss 敬禮退場",
                        detail: "高地推土機把公路讓出來了。"
                    )
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "第 12 關完成。袋熊 Boss 敬禮退場，高地推土機把公路讓出來了。"
            )

        case .victoriaStamp:
            SunsetGlassPanel {
                VStack(spacing: 22) {
                    VictoriaChapterStamp()
                        .frame(width: 210, height: 210)
                        .scaleEffect(
                            reduceMotion
                                ? 1
                                : stampIsSet ? 1 : 1.52
                        )
                        .rotationEffect(
                            reduceMotion
                                ? .zero
                                : .degrees(stampIsSet ? -7 : 12)
                        )
                        .opacity(stampIsSet ? 1 : 0)
                        .accessibilityHidden(true)

                    transitionTitle(
                        eyebrow: "第 2 章",
                        title: "維多利亞章印已蓋",
                        detail: "海岸的風停不了鏢，倒是很會吹帽子。"
                    )
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "第 2 章，維多利亞章印已蓋。"
            )

        case .regions:
            SunsetGlassPanel {
                VStack(spacing: 18) {
                    AustraliaTourUnlockMap(
                        illuminatedRegionCount: illuminatedRegionCount,
                        ferryProgress: 0,
                        showsFerryRoute: false
                    )
                    .frame(maxWidth: 460)
                    .aspectRatio(1.12, contentMode: .fit)
                    .accessibilityHidden(true)

                    transitionTitle(
                        eyebrow: "地圖拉遠",
                        title: "七段新公路亮起",
                        detail: "塔州、南澳、西澳、北境、紅土、北昆士蘭與 ACT。"
                    )
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "澳洲地圖拉遠。塔州、南澳、西澳、北境、紅土、北昆士蘭與 ACT 七段新公路依序亮起。"
            )

        case .ferry:
            SunsetGlassPanel {
                VStack(spacing: 18) {
                    AustraliaTourUnlockMap(
                        illuminatedRegionCount: illuminatedRegionCount,
                        ferryProgress: ferryProgress,
                        showsFerryRoute: true
                    )
                    .frame(maxWidth: 460)
                    .aspectRatio(1.12, contentMode: .fit)
                    .accessibilityHidden(true)

                    transitionTitle(
                        eyebrow: "巴斯海峽",
                        title: "渡輪駛向塔州",
                        detail: "航線亮了。船在海峽中央停下。"
                    )
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "渡輪駛向塔斯馬尼亞，在巴斯海峽航線中央停下。"
            )

        case .destination:
            SunsetGlassPanel {
                VStack(spacing: 18) {
                    AustraliaTourUnlockMap(
                        illuminatedRegionCount: illuminatedRegionCount,
                        ferryProgress: ferryProgress,
                        showsFerryRoute: true
                    )
                    .frame(maxWidth: 410)
                    .aspectRatio(1.20, contentMode: .fit)
                    .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text("下一站")
                            .font(.system(.caption, design: .rounded, weight: .black))
                            .foregroundStyle(BonzoViewTheme.amber)
                            .textCase(.uppercase)
                            .tracking(1.2)
                        Text("塔斯馬尼亞")
                            .font(.system(.largeTitle, design: .rounded, weight: .black))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .tracking(-0.7)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                        Text("完整巡迴在海的另一邊。")
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(BonzoViewTheme.mutedPaper)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "下一站，塔斯馬尼亞。完整巡迴在海的另一邊。"
            )
        }
    }

    private func transitionTitle(
        eyebrow: String,
        title: String,
        detail: String
    ) -> some View {
        VStack(spacing: 7) {
            Text(eyebrow)
                .font(.system(.caption, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.amber)
                .textCase(.uppercase)
                .tracking(1)

            Text(title)
                .font(.system(.title2, design: .rounded, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text(detail)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var stageProgress: some View {
        HStack(spacing: 8) {
            ForEach(UnlockTransitionPhase.allCases, id: \.self) { stage in
                Capsule(style: .continuous)
                    .fill(
                        stage.rawValue <= phase.rawValue
                            ? BonzoViewTheme.amber
                            : Color.white.opacity(0.20)
                    )
                    .frame(
                        width: stage == phase ? 26 : 8,
                        height: 8
                    )
            }
        }
        .animation(
            reduceMotion
                ? .linear(duration: 0.12)
                : .easeInOut(duration: 0.25),
            value: phase
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var actionButton: some View {
        if phase == .destination {
            Button(action: advance) {
                Label("查看完整巡迴", systemImage: "arrow.right")
            }
            .buttonStyle(ArcadePrimaryButtonStyle())
            .accessibilityHint("完成轉場並開啟完整巡迴內容")
        } else {
            Button(action: advance) {
                Label("快轉下一幕", systemImage: "forward.fill")
            }
            .buttonStyle(ArcadeSecondaryButtonStyle())
            .accessibilityHint("不用等待目前動畫，直接播放下一幕")
        }
    }

    @MainActor
    private func runCurrentPhase() async {
        switch phase {
        case .wombatFarewell:
            if reduceMotion {
                await sleep(seconds: 0.40)
            } else {
                await sleep(seconds: 0.52)
                guard !Task.isCancelled else {
                    return
                }
                withAnimation(.easeIn(duration: 0.72)) {
                    wombatHasDeparted = true
                }
                await sleep(seconds: 1.08)
            }

        case .victoriaStamp:
            withAnimation(
                reduceMotion
                    ? .linear(duration: 0.12)
                    : .spring(response: 0.40, dampingFraction: 0.72)
            ) {
                stampIsSet = true
            }
            await sleep(seconds: reduceMotion ? 0.40 : 1.40)

        case .regions:
            if reduceMotion {
                illuminatedRegionCount = PaidTourRegion.allCases.count
                await sleep(seconds: 0.40)
            } else {
                for count in 1...PaidTourRegion.allCases.count {
                    await sleep(seconds: 0.18)
                    guard !Task.isCancelled else {
                        return
                    }
                    withAnimation(.spring(response: 0.30, dampingFraction: 0.70)) {
                        illuminatedRegionCount = count
                    }
                }
                await sleep(seconds: 1.14)
            }

        case .ferry:
            withAnimation(
                reduceMotion
                    ? .linear(duration: 0.12)
                    : .easeOut(duration: 1.45)
            ) {
                ferryProgress = AustraliaTourUnlockMap.ferryStopProgress
            }
            await sleep(seconds: reduceMotion ? 0.40 : 2.20)

        case .destination:
            await sleep(seconds: reduceMotion ? 0.40 : 1.20)
        }

        guard !Task.isCancelled else {
            return
        }
        advance()
    }

    @MainActor
    private func sleep(seconds: Double) async {
        do {
            try await Task.sleep(for: .seconds(seconds))
        } catch {
            return
        }
    }

    @MainActor
    private func advance() {
        guard !hasCompleted else {
            return
        }

        if phase == .destination {
            hasCompleted = true
            onComplete()
            return
        }

        if phase == .regions {
            illuminatedRegionCount = PaidTourRegion.allCases.count
        }

        guard let nextPhase = UnlockTransitionPhase(rawValue: phase.rawValue + 1) else {
            return
        }

        switch nextPhase {
        case .wombatFarewell:
            wombatHasDeparted = false
        case .victoriaStamp:
            stampIsSet = false
        case .regions:
            illuminatedRegionCount = reduceMotion
                ? PaidTourRegion.allCases.count
                : 0
        case .ferry:
            illuminatedRegionCount = PaidTourRegion.allCases.count
            ferryProgress = reduceMotion
                ? AustraliaTourUnlockMap.ferryStopProgress
                : 0
        case .destination:
            ferryProgress = AustraliaTourUnlockMap.ferryStopProgress
        }

        withAnimation(
            reduceMotion
                ? .linear(duration: 0.12)
                : .easeInOut(duration: 0.36)
        ) {
            phase = nextPhase
        }
    }
}

private enum UnlockTransitionPhase: Int, CaseIterable, Hashable {
    case wombatFarewell
    case victoriaStamp
    case regions
    case ferry
    case destination
}

private enum PaidTourRegion: Int, CaseIterable, Hashable {
    case tasmania
    case southAustralia
    case westernAustralia
    case topEnd
    case redCentre
    case northQueensland
    case act

    var shortName: String {
        switch self {
        case .tasmania: "塔州"
        case .southAustralia: "南澳"
        case .westernAustralia: "西澳"
        case .topEnd: "北境"
        case .redCentre: "紅土"
        case .northQueensland: "北昆"
        case .act: "ACT"
        }
    }

    var position: UnitPoint {
        switch self {
        case .tasmania: UnitPoint(x: 0.72, y: 0.90)
        case .southAustralia: UnitPoint(x: 0.49, y: 0.61)
        case .westernAustralia: UnitPoint(x: 0.21, y: 0.54)
        case .topEnd: UnitPoint(x: 0.47, y: 0.22)
        case .redCentre: UnitPoint(x: 0.50, y: 0.44)
        case .northQueensland: UnitPoint(x: 0.73, y: 0.31)
        case .act: UnitPoint(x: 0.78, y: 0.62)
        }
    }
}

private struct SalutingWombatView: View {
    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width, proxy.size.height) / 230

            ZStack {
                Ellipse()
                    .fill(BonzoViewTheme.ink.opacity(0.22))
                    .frame(width: 172 * scale, height: 30 * scale)
                    .offset(y: 93 * scale)

                RoundedRectangle(cornerRadius: 58 * scale, style: .continuous)
                    .fill(Color(red: 0.44, green: 0.34, blue: 0.29))
                    .frame(width: 150 * scale, height: 137 * scale)
                    .offset(y: 31 * scale)

                RoundedRectangle(cornerRadius: 21 * scale, style: .continuous)
                    .fill(BonzoViewTheme.eucalyptus)
                    .frame(width: 112 * scale, height: 54 * scale)
                    .offset(y: 31 * scale)
                    .overlay {
                        Text("12")
                            .font(.system(size: 26 * scale, weight: .black, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .offset(y: 31 * scale)
                    }

                Circle()
                    .fill(Color(red: 0.52, green: 0.41, blue: 0.35))
                    .frame(width: 119 * scale, height: 119 * scale)
                    .offset(y: -48 * scale)

                ear(x: -44 * scale, scale: scale)
                ear(x: 44 * scale, scale: scale)

                HStack(spacing: 35 * scale) {
                    Circle()
                        .fill(BonzoViewTheme.ink)
                    Circle()
                        .fill(BonzoViewTheme.ink)
                }
                .frame(width: 58 * scale, height: 10 * scale)
                .offset(y: -57 * scale)

                RoundedRectangle(cornerRadius: 10 * scale, style: .continuous)
                    .fill(BonzoViewTheme.ink)
                    .frame(width: 25 * scale, height: 16 * scale)
                    .offset(y: -33 * scale)

                Capsule()
                    .fill(Color(red: 0.52, green: 0.41, blue: 0.35))
                    .frame(width: 34 * scale, height: 94 * scale)
                    .rotationEffect(.degrees(43))
                    .offset(x: 76 * scale, y: -23 * scale)

                Circle()
                    .fill(Color(red: 0.52, green: 0.41, blue: 0.35))
                    .frame(width: 36 * scale, height: 36 * scale)
                    .offset(x: 106 * scale, y: -61 * scale)

                Capsule()
                    .fill(BonzoViewTheme.amber)
                    .frame(width: 10 * scale, height: 55 * scale)
                    .rotationEffect(.degrees(43))
                    .offset(x: 89 * scale, y: -41 * scale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func ear(x: CGFloat, scale: CGFloat) -> some View {
        Circle()
            .fill(Color(red: 0.48, green: 0.37, blue: 0.32))
            .frame(width: 42 * scale, height: 42 * scale)
            .overlay {
                Circle()
                    .fill(Color(red: 0.78, green: 0.55, blue: 0.48).opacity(0.62))
                    .padding(10 * scale)
            }
            .offset(x: x, y: -91 * scale)
    }
}

private struct VictoriaChapterStamp: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(BonzoViewTheme.amber.opacity(0.13))
            Circle()
                .stroke(BonzoViewTheme.amber, lineWidth: 7)
                .padding(8)
            Circle()
                .stroke(
                    BonzoViewTheme.paper.opacity(0.76),
                    style: StrokeStyle(lineWidth: 3, dash: [4, 6])
                )
                .padding(22)

            VStack(spacing: 7) {
                Image(systemName: "seal.fill")
                    .font(.system(size: 43, weight: .black))
                Text("VICTORIA")
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .tracking(1.4)
                Text("第 2 章完成")
                    .font(.system(.caption, design: .rounded, weight: .black))
            }
            .foregroundStyle(BonzoViewTheme.amber)
        }
        .shadow(color: BonzoViewTheme.ink.opacity(0.35), radius: 16, y: 9)
    }
}

private struct AustraliaTourUnlockMap: View {
    static let ferryStopProgress: CGFloat = 0.56

    let illuminatedRegionCount: Int
    let ferryProgress: CGFloat
    let showsFerryRoute: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                AustraliaSilhouette()
                    .fill(BonzoViewTheme.eucalyptus.opacity(0.78))
                    .overlay {
                        AustraliaSilhouette()
                            .stroke(Color.white.opacity(0.34), lineWidth: 2)
                    }

                TasmaniaSilhouette()
                    .fill(BonzoViewTheme.eucalyptus.opacity(0.78))
                    .overlay {
                        TasmaniaSilhouette()
                            .stroke(Color.white.opacity(0.34), lineWidth: 2)
                    }

                victoriaOrigin(in: proxy.size)

                if showsFerryRoute {
                    ferryRoute(in: proxy.size)
                }

                ForEach(PaidTourRegion.allCases, id: \.self) { region in
                    regionMarker(
                        region,
                        in: proxy.size,
                        isIlluminated: region.rawValue < illuminatedRegionCount
                    )
                }

                if showsFerryRoute {
                    ferry(in: proxy.size)
                }
            }
        }
    }

    private func victoriaOrigin(in size: CGSize) -> some View {
        VStack(spacing: 2) {
            Circle()
                .fill(BonzoViewTheme.paper)
                .frame(width: 8, height: 8)
            Text("VIC")
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
        }
        .position(
            x: size.width * 0.70,
            y: size.height * 0.71
        )
    }

    private func regionMarker(
        _ region: PaidTourRegion,
        in size: CGSize,
        isIlluminated: Bool
    ) -> some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(
                        isIlluminated
                            ? BonzoViewTheme.amber
                            : BonzoViewTheme.panel.opacity(0.74)
                    )
                Circle()
                    .stroke(
                        isIlluminated
                            ? Color.white.opacity(0.72)
                            : Color.white.opacity(0.18),
                        lineWidth: isIlluminated ? 2 : 1
                    )
                if isIlluminated {
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: 9, weight: .black))
                        .foregroundStyle(BonzoViewTheme.ink)
                }
            }
            .frame(width: 24, height: 24)
            .shadow(
                color: BonzoViewTheme.amber.opacity(isIlluminated ? 0.58 : 0),
                radius: 9
            )

            Text(region.shortName)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(
                    isIlluminated
                        ? BonzoViewTheme.paper
                        : BonzoViewTheme.mutedPaper.opacity(0.68)
                )
                .fixedSize()
        }
        .scaleEffect(isIlluminated ? 1 : 0.82)
        .position(
            x: size.width * region.position.x,
            y: size.height * region.position.y
        )
    }

    private func ferryRoute(in size: CGSize) -> some View {
        Path { path in
            path.move(
                to: CGPoint(
                    x: size.width * 0.70,
                    y: size.height * 0.74
                )
            )
            path.addQuadCurve(
                to: CGPoint(
                    x: size.width * 0.72,
                    y: size.height * 0.88
                ),
                control: CGPoint(
                    x: size.width * 0.78,
                    y: size.height * 0.80
                )
            )
        }
        .trim(from: 0, to: 0.92)
        .stroke(
            BonzoViewTheme.amber.opacity(0.82),
            style: StrokeStyle(
                lineWidth: 3,
                lineCap: .round,
                dash: [5, 6]
            )
        )
    }

    private func ferry(in size: CGSize) -> some View {
        let start = CGPoint(
            x: size.width * 0.70,
            y: size.height * 0.74
        )
        let control = CGPoint(
            x: size.width * 0.78,
            y: size.height * 0.80
        )
        let end = CGPoint(
            x: size.width * 0.72,
            y: size.height * 0.88
        )
        let progress = min(max(ferryProgress, 0), 1)
        let inverse = 1 - progress
        let position = CGPoint(
            x: inverse * inverse * start.x
                + 2 * inverse * progress * control.x
                + progress * progress * end.x,
            y: inverse * inverse * start.y
                + 2 * inverse * progress * control.y
                + progress * progress * end.y
        )

        return Image(systemName: "ferry.fill")
            .font(.system(size: 21, weight: .black))
            .foregroundStyle(BonzoViewTheme.paper)
            .padding(7)
            .background(
                Circle()
                    .fill(BonzoViewTheme.panel.opacity(0.94))
            )
            .overlay {
                Circle()
                    .stroke(BonzoViewTheme.amber, lineWidth: 2)
            }
            .position(position)
    }
}

private struct AustraliaSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        path.move(to: point(0.12, 0.25, in: rect))
        path.addCurve(
            to: point(0.36, 0.17, in: rect),
            control1: point(0.18, 0.15, in: rect),
            control2: point(0.29, 0.14, in: rect)
        )
        path.addCurve(
            to: point(0.57, 0.21, in: rect),
            control1: point(0.43, 0.12, in: rect),
            control2: point(0.52, 0.14, in: rect)
        )
        path.addCurve(
            to: point(0.69, 0.08, in: rect),
            control1: point(0.61, 0.12, in: rect),
            control2: point(0.66, 0.04, in: rect)
        )
        path.addCurve(
            to: point(0.76, 0.29, in: rect),
            control1: point(0.72, 0.14, in: rect),
            control2: point(0.70, 0.23, in: rect)
        )
        path.addCurve(
            to: point(0.85, 0.58, in: rect),
            control1: point(0.87, 0.36, in: rect),
            control2: point(0.90, 0.47, in: rect)
        )
        path.addCurve(
            to: point(0.59, 0.86, in: rect),
            control1: point(0.79, 0.71, in: rect),
            control2: point(0.72, 0.82, in: rect)
        )
        path.addCurve(
            to: point(0.34, 0.76, in: rect),
            control1: point(0.48, 0.90, in: rect),
            control2: point(0.42, 0.78, in: rect)
        )
        path.addCurve(
            to: point(0.13, 0.57, in: rect),
            control1: point(0.25, 0.75, in: rect),
            control2: point(0.18, 0.68, in: rect)
        )
        path.addCurve(
            to: point(0.12, 0.25, in: rect),
            control1: point(0.07, 0.46, in: rect),
            control2: point(0.09, 0.34, in: rect)
        )
        path.closeSubpath()

        return path
    }

    private func point(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        CGPoint(
            x: rect.minX + rect.width * x,
            y: rect.minY + rect.height * y
        )
    }
}

private struct TasmaniaSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        path.move(
            to: CGPoint(
                x: rect.minX + rect.width * 0.68,
                y: rect.minY + rect.height * 0.86
            )
        )
        path.addCurve(
            to: CGPoint(
                x: rect.minX + rect.width * 0.76,
                y: rect.minY + rect.height * 0.87
            ),
            control1: CGPoint(
                x: rect.minX + rect.width * 0.71,
                y: rect.minY + rect.height * 0.84
            ),
            control2: CGPoint(
                x: rect.minX + rect.width * 0.74,
                y: rect.minY + rect.height * 0.84
            )
        )
        path.addCurve(
            to: CGPoint(
                x: rect.minX + rect.width * 0.72,
                y: rect.minY + rect.height * 0.96
            ),
            control1: CGPoint(
                x: rect.minX + rect.width * 0.77,
                y: rect.minY + rect.height * 0.90
            ),
            control2: CGPoint(
                x: rect.minX + rect.width * 0.75,
                y: rect.minY + rect.height * 0.94
            )
        )
        path.addCurve(
            to: CGPoint(
                x: rect.minX + rect.width * 0.68,
                y: rect.minY + rect.height * 0.86
            ),
            control1: CGPoint(
                x: rect.minX + rect.width * 0.69,
                y: rect.minY + rect.height * 0.95
            ),
            control2: CGPoint(
                x: rect.minX + rect.width * 0.67,
                y: rect.minY + rect.height * 0.90
            )
        )
        path.closeSubpath()

        return path
    }
}

private struct PostLevelTwelveUnlockTransitionViewPreviews: PreviewProvider {
    static var previews: some View {
        PostLevelTwelveUnlockTransitionView(onComplete: {})
            .previewDisplayName("第 12 關後轉場")
    }
}
