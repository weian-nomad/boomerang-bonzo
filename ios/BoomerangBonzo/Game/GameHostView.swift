import Combine
import SpriteKit
import SwiftUI

@MainActor
final class GameSessionController: ObservableObject, BonzoGameSceneDelegate {
    @Published private(set) var hud: GameHUDSnapshot

    let scene: BonzoGameScene
    private let onFinish: (GameResult) -> Void

    init(
        level: LevelDefinition,
        run: GameRunDefinition,
        boomerangID: TourBoomerangID,
        boomerangStats: TourBoomerangStats,
        settings: GameSettings,
        collectedSouvenirs: Set<RooBallsSouvenirID>,
        roadBadgeCount: Int,
        onFinish: @escaping (GameResult) -> Void
    ) {
        hud = GameHUDSnapshot(
            remaining: Int(run.duration ?? level.duration),
            goal: BonzoGameScene.goal(for: level, run: run)
        )
        scene = BonzoGameScene(
            size: CGSize(width: 390, height: 844),
            level: level,
            run: run,
            boomerangID: boomerangID,
            boomerangStats: boomerangStats,
            settings: settings,
            collectedSouvenirs: collectedSouvenirs,
            roadBadgeCount: roadBadgeCount
        )
        self.onFinish = onFinish
        scene.gameDelegate = self
    }

    func gameScene(
        _ scene: BonzoGameScene,
        didUpdate snapshot: GameHUDSnapshot
    ) {
        hud = snapshot
    }

    func gameScene(_ scene: BonzoGameScene, didFinish result: GameResult) {
        onFinish(result)
    }
}

struct GameHostView: View {
    private enum PauseReason: Equatable {
        case interrupted
        case userPaused
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller: GameSessionController
    @State private var pauseReason: PauseReason?

    private let level: LevelDefinition
    private let onExit: () -> Void

    init(
        level: LevelDefinition,
        run: GameRunDefinition,
        boomerangID: TourBoomerangID,
        boomerangStats: TourBoomerangStats,
        settings: GameSettings,
        collectedSouvenirs: Set<RooBallsSouvenirID>,
        roadBadgeCount: Int,
        onFinish: @escaping (GameResult) -> Void,
        onExit: @escaping () -> Void
    ) {
        self.level = level
        self.onExit = onExit
        _controller = StateObject(
            wrappedValue: GameSessionController(
                level: level,
                run: run,
                boomerangID: boomerangID,
                boomerangStats: boomerangStats,
                settings: settings,
                collectedSouvenirs: collectedSouvenirs,
                roadBadgeCount: roadBadgeCount,
                onFinish: onFinish
            )
        )
    }

    var body: some View {
        ZStack {
            if pauseReason == nil {
                gameplayLayer
            } else {
                pauseOverlay
            }
        }
        .background(BonzoViewTheme.ink)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            let startsInterrupted = scenePhase != .active
            pauseReason = startsInterrupted ? .interrupted : nil
            controller.scene.setGameplayPaused(startsInterrupted)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                controller.scene.setGameplayPaused(pauseReason != nil)
            } else {
                if pauseReason == nil {
                    pauseReason = .interrupted
                }
                controller.scene.setGameplayPaused(true)
            }
        }
        .onDisappear {
            controller.scene.setGameplayPaused(true)
        }
    }

    private var gameplayLayer: some View {
        ZStack {
            SpriteView(
                scene: controller.scene,
                options: [.ignoresSiblingOrder]
            )
            .ignoresSafeArea()
            .accessibilityIdentifier("game-playfield")
            .accessibilityHidden(pauseReason != nil)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                Spacer(minLength: 0)
            }
            .accessibilityHidden(pauseReason != nil)

            frenzyLayer
                .accessibilityHidden(pauseReason != nil)

#if DEBUG
            if ProcessInfo.processInfo.arguments.contains(
                "-bonzo-ui-testing"
            ) {
                Text(".")
                    .foregroundStyle(Color.white.opacity(0.001))
                    .frame(width: 1, height: 1)
                    .clipped()
                    .allowsHitTesting(false)
                    .accessibilityLabel("Bonzo 接鏢位置")
                    .accessibilityValue(
                        "\(Int(controller.hud.catcherX.rounded()))"
                    )
                    .accessibilityIdentifier("game-catcher-position")
                    .accessibilityHidden(pauseReason != nil)
            }
#endif
        }
    }

    // MARK: - Persistent HUD

    private var topBar: some View {
        ZStack(alignment: .top) {
            HStack(alignment: .top, spacing: 8) {
                scoreCluster
                    .accessibilityHidden(true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                timerCluster
                    .accessibilityHidden(true)

                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 1)
            }
            .frame(height: 72)
            .frame(maxWidth: .infinity, alignment: .top)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(hudAccessibilityLabel)
            .accessibilityIdentifier("game-hud-status")

            HStack {
                Spacer(minLength: 0)
                pauseButton
            }
        }
        .frame(height: 72)
        .frame(maxWidth: .infinity, alignment: .top)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.18),
            value: controller.hud.comboMultiplier > 1
        )
    }

    private var scoreCluster: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(controller.hud.score.formatted())
                .font(.system(size: 21, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .contentTransition(.numericText())

            if controller.hud.comboMultiplier > 1 {
                Text(
                    "×\(controller.hud.comboMultiplier.formatted(.number.precision(.fractionLength(0...1))))"
                )
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.ink)
                .monospacedDigit()
                .padding(.horizontal, 8)
                .frame(minHeight: 22)
                .background(
                    Capsule(style: .continuous)
                        .fill(BonzoViewTheme.amber)
                )
                .transition(
                    reduceMotion
                        ? .opacity
                        : .scale.combined(with: .opacity)
                )
            }
        }
    }

    private var timerCluster: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(
                        controller.hud.isUrgent
                            ? Color(red: 0.61, green: 0.22, blue: 0.19)
                            : BonzoViewTheme.panel.opacity(0.72)
                    )
                Circle()
                    .stroke(Color.white.opacity(0.14), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: goalProgress)
                    .stroke(
                        Color(bonzoHex: level.palette.accent),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Text(controller.hud.remaining.formatted())
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .monospacedDigit()
            }
            .frame(width: 50, height: 50)

            Text(objectiveValue)
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper.opacity(0.88))
                .monospacedDigit()
                .padding(.horizontal, 7)
                .frame(minHeight: 18)
                .background(
                    Capsule(style: .continuous)
                        .fill(BonzoViewTheme.ink.opacity(0.4))
                )
        }
    }

    private var pauseButton: some View {
        Button(action: pauseGame) {
            Image(systemName: "pause.fill")
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(BonzoViewTheme.paper)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(BonzoViewTheme.panel.opacity(0.72))
                )
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                }
        }
        .accessibilityLabel("暫停")
        .accessibilityHint("暫停關卡，可繼續或退出")
        .accessibilityIdentifier("game-pause-button")
        .accessibilityHidden(pauseReason != nil)
    }

    // MARK: - Frenzy control

    private var frenzyLayer: some View {
        GeometryReader { proxy in
            HStack {
                Spacer()
                frenzyControl
            }
            .padding(.trailing, 14)
            // Keep the control above the bottom catch movement band, which
            // spans the lowest 22 percent of the scene.
            .frame(
                maxHeight: .infinity,
                alignment: .bottom
            )
            .padding(.bottom, proxy.size.height * 0.22 + 12)
        }
        .ignoresSafeArea()
        .allowsHitTesting(
            controller.hud.frenzyReady
                && !controller.hud.frenzyActive
                && pauseReason == nil
        )
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.2),
            value: controller.hud.frenzyReady
        )
    }

    @ViewBuilder
    private var frenzyControl: some View {
        let hud = controller.hud
        let charge = min(1, max(0, hud.fever / 100))

        if hud.frenzyReady && !hud.frenzyActive {
            Button {
                controller.scene.activateFrenzy()
            } label: {
                frenzyVisual(
                    charge: charge,
                    isReady: true
                )
                .frame(width: 58, height: 58)
            }
            .accessibilityLabel("狂鏢")
            .accessibilityValue("已充滿，可啟動")
            .accessibilityHint("啟動六秒狂鏢")
            .accessibilityIdentifier("game-frenzy-button")
            .transition(
                reduceMotion
                    ? .opacity
                    : .scale.combined(with: .opacity)
            )
        } else {
            frenzyVisual(
                charge: hud.frenzyActive ? 1 : charge,
                isReady: false
            )
            .frame(width: 40, height: 40)
            .opacity(hud.frenzyActive ? 0.35 : 0.62)
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("狂鏢充能")
            .accessibilityValue(
                hud.frenzyActive
                    ? "進行中"
                    : "\(Int(hud.fever)) %"
            )
            .accessibilityIdentifier("game-frenzy-charge")
            .transition(.opacity)
        }
    }

    private func frenzyVisual(
        charge: Double,
        isReady: Bool
    ) -> some View {
        ZStack {
            Circle()
                .fill(
                    isReady
                        ? BonzoViewTheme.amber
                        : BonzoViewTheme.panel.opacity(0.55)
                )
            Circle()
                .trim(from: 0, to: charge)
                .stroke(
                    BonzoViewTheme.amber.opacity(isReady ? 0.4 : 0.9),
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(2)
            Image(systemName: "tornado")
                .font(.system(
                    size: isReady ? 21 : 15,
                    weight: .black
                ))
                .foregroundStyle(
                    isReady
                        ? BonzoViewTheme.ink
                        : BonzoViewTheme.mutedPaper.opacity(0.9)
                )
        }
    }

    // MARK: - Pause overlay

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text(
                    pauseReason == .interrupted
                        ? "荒野先暫停"
                        : "先喘口氣"
                )
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)

                Text(level.mechanic)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button("繼續丟") {
                    pauseReason = nil
                    controller.scene.setGameplayPaused(false)
                }
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 58)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(BonzoViewTheme.amber)
                )
                .accessibilityHint("繼續目前關卡")

                Button {
                    onExit()
                } label: {
                    Label("退出本關", systemImage: "map")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(BonzoViewTheme.paper)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white.opacity(0.09))
                        )
                }
                .accessibilityHint("結束這次嘗試並回到關卡地圖")
            }
            .padding(24)
            .frame(maxWidth: 330)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(BonzoViewTheme.panel)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            }
            .padding(24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("game-pause-overlay")
    }

    // MARK: - Helpers

    private func pauseGame() {
        pauseReason = .userPaused
        controller.scene.setGameplayPaused(true)
    }

    private var goalProgress: Double {
        guard controller.hud.goal > 0 else { return 0 }
        return min(
            1,
            Double(controller.hud.goalCount) / Double(controller.hud.goal)
        )
    }

    private var objectiveValue: String {
        if level.archetype == .confidenceBoss {
            return "\(max(0, controller.hud.goal - controller.hud.goalCount))／\(controller.hud.goal)"
        }
        return "\(controller.hud.goalCount)／\(controller.hud.goal)"
    }

    private var hudAccessibilityLabel: String {
        let hud = controller.hud
        let goalText = level.archetype == .confidenceBoss
            ? "剩餘自信 \(max(0, hud.goal - hud.goalCount))，共 \(hud.goal)"
            : "目標完成 \(hud.goalCount)，共 \(hud.goal)"
        return "分數 \(hud.score)，剩 \(hud.remaining) 秒，\(goalText)"
    }
}
