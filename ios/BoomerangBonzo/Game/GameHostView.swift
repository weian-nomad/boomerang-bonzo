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
            goal: BonzoGameScene.goal(for: level, run: run),
            hint: level.mechanic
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
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller: GameSessionController
    @State private var requiresResume = false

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
            SpriteView(
                scene: controller.scene,
                options: [.ignoresSiblingOrder]
            )
            .ignoresSafeArea()

            VStack(spacing: 10) {
                hud
                    .padding(.horizontal, 14)

                objective

                Spacer(minLength: 0)

                Text(controller.hud.hint)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(
                        Capsule(style: .continuous)
                            .fill(BonzoViewTheme.panel.opacity(0.72))
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    }
                    .padding(.horizontal, 28)

                HStack(spacing: 12) {
                    Button {
                        controller.scene.activateFrenzy()
                    } label: {
                        Label(
                            controller.hud.frenzyActive
                                ? "狂鏢中"
                                : "狂鏢",
                            systemImage: "tornado"
                        )
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            controller.hud.frenzyReady
                                ? BonzoViewTheme.ink
                                : BonzoViewTheme.mutedPaper
                        )
                        .padding(.horizontal, 16)
                        .frame(minHeight: 54)
                        .background(
                            Capsule(style: .continuous)
                                .fill(
                                    controller.hud.frenzyReady
                                        ? BonzoViewTheme.amber
                                        : BonzoViewTheme.panel.opacity(0.78)
                                )
                        )
                    }
                    .disabled(!controller.hud.frenzyReady)
                    .accessibilityHint("能量滿後手動啟動六秒狂鏢")

                    Spacer(minLength: 0)

                    Button(action: onExit) {
                        Label("退出", systemImage: "map")
                            .labelStyle(.titleAndIcon)
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundStyle(BonzoViewTheme.paper)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 54)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(BonzoViewTheme.panel.opacity(0.78))
                            )
                    }
                    .accessibilityHint("結束這次嘗試並回到關卡地圖")
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 8)
            .padding(.bottom, 8)

            if requiresResume {
                resumeOverlay
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            let startsInterrupted = scenePhase != .active
            requiresResume = startsInterrupted
            controller.scene.setGameplayPaused(startsInterrupted)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                controller.scene.setGameplayPaused(requiresResume)
            } else {
                requiresResume = true
                controller.scene.setGameplayPaused(true)
            }
        }
        .onDisappear {
            controller.scene.setGameplayPaused(true)
        }
    }

    private var resumeOverlay: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Text("荒野先暫停")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)

                Text("時間與動物都停住了。準備好再繼續丟。")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.mutedPaper)
                    .multilineTextAlignment(.center)

                Button("繼續丟") {
                    requiresResume = false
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
    }

    private var hud: some View {
        HStack(alignment: .top, spacing: 12) {
            metric(
                label: "分數",
                value: controller.hud.score.formatted(),
                isTrailing: false,
                showsFever: false
            )

            ZStack {
                Circle()
                    .fill(
                        controller.hud.isUrgent
                            ? Color(red: 0.61, green: 0.22, blue: 0.19)
                            : BonzoViewTheme.panel.opacity(0.74)
                    )
                Circle()
                    .stroke(
                        controller.hud.isUrgent
                            ? BonzoViewTheme.amber.opacity(0.88)
                            : Color.white.opacity(0.2),
                        lineWidth: 1
                    )
                Text(controller.hud.remaining.formatted())
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(BonzoViewTheme.paper)
                    .monospacedDigit()
            }
            .frame(width: 58, height: 58)
            .accessibilityLabel("剩下 \(controller.hud.remaining) 秒")

            metric(
                label: "手感",
                value: "×\(controller.hud.comboMultiplier.formatted(.number.precision(.fractionLength(0...2))))",
                isTrailing: true,
                showsFever: true
            )
        }
    }

    private func metric(
        label: String,
        value: String,
        isTrailing: Bool,
        showsFever: Bool
    ) -> some View {
        VStack(alignment: isTrailing ? .trailing : .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
            Text(value)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(BonzoViewTheme.paper)
                .monospacedDigit()
                .minimumScaleFactor(0.72)
                .lineLimit(1)

            if showsFever {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.black.opacity(0.24))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        BonzoViewTheme.amber,
                                        Color(red: 1, green: 0.88, blue: 0.54),
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: proxy.size.width
                                    * min(1, max(0, controller.hud.fever / 100))
                            )
                    }
                }
                .frame(height: 4)
            } else {
                Color.clear.frame(height: 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: isTrailing ? .trailing : .leading)
    }

    private var objective: some View {
        HStack(spacing: 10) {
            VStack(spacing: 2) {
                Text(
                    level.archetype == .confidenceBoss
                        ? "剩餘自信"
                        : "本關目標"
                )
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(BonzoViewTheme.mutedPaper)
                Text(objectiveValue)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(Color(bonzoHex: level.palette.accent))
                    .monospacedDigit()
            }

            if controller.hud.souvenirFound {
                Image(systemName: "key.horizontal.fill")
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(BonzoViewTheme.amber)
                    .frame(width: 30, height: 30)
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.22))
                    )
                    .accessibilityLabel("本關袋鼠蛋蛋開瓶器已收藏")
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 50)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(BonzoViewTheme.panel.opacity(0.74))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private var objectiveValue: String {
        if level.archetype == .confidenceBoss {
            return "\(max(0, controller.hud.goal - controller.hud.goalCount))／\(controller.hud.goal)"
        }
        return "\(controller.hud.goalCount)／\(controller.hud.goal)"
    }
}
