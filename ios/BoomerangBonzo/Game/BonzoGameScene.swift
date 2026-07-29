import SpriteKit
import UIKit

private enum MechanismSequenceID: String, Hashable {
    case orderedSwitches
    case vineGates
    case fruitBank
    case singleBank
    case inflatableTargets
    case bossPrelude
}

private struct MechanismActorPlan {
    let species: AustralianSpecies
    let label: String
    let position: CGPoint
    let sequence: MechanismSequenceID
    let order: Int
    let requiredPass: BoomerangPass?
}

private struct BossChallengePlan {
    let title: String
    let bodyIsProtected: Bool
    let actors: [MechanismActorPlan]
}

struct GameHUDSnapshot: Equatable {
    var score = 0
    var remaining = 0
    var goalCount = 0
    var goal = 1
    var catcherX: CGFloat = 0
    var comboMultiplier = 1.0
    var fever = 0.0
    var isUrgent = false
    var souvenirFound = false
    var frenzyReady = false
    var frenzyActive = false
}

@MainActor
protocol BonzoGameSceneDelegate: AnyObject {
    func gameScene(_ scene: BonzoGameScene, didUpdate snapshot: GameHUDSnapshot)
    func gameScene(_ scene: BonzoGameScene, didFinish result: GameResult)
}

@MainActor
final class BonzoGameScene: SKScene {
    weak var gameDelegate: BonzoGameSceneDelegate?

    private enum BoomerangMode {
        case ready
        case aiming
        case flying
        case catching
    }

    private let level: LevelDefinition
    private let run: GameRunDefinition
    private let boomerangID: TourBoomerangID
    private let boomerangStats: TourBoomerangStats
    private let settings: GameSettings
    private let collectedSouvenirs: Set<RooBallsSouvenirID>
    private let roadBadgeCount: Int
    private let feedback: GameFeedbackService
    private let worldNode = SKNode()
    private let sceneryNode = SKNode()
    private let critterLayer = SKNode()
    private let effectsLayer = SKNode()
    private let aimGuide = SKShapeNode()
    private let boomerang = SKShapeNode()
    private let catchRing = SKShapeNode(circleOfRadius: 42)
    private let catchDirectionArrow = SKShapeNode()
    private let catcherNode = SKNode()
    private let visibilityOverlay = SKSpriteNode()
    private let toastContainer = SKNode()
    private let toastBackground = SKShapeNode()
    private let toastLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let bankPopLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")

    private var mode: BoomerangMode = .ready
    private var critters: [CritterNode] = []
    private var catchController: CatchController
    private var throwLedger = ThrowLedger()
    private var frenzyController = FrenzyController()
    private var metrics = RunMetrics()
    private var lastUpdateTime: TimeInterval = 0
    private var clock: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var nextSpawnAt: TimeInterval = 0.3
    private var nextCritterID = 1
    private var throwID = 0
    private var flightStarted: TimeInterval = 0
    private var flightDuration: TimeInterval = 1.05
    private var currentFlightProgress = 0.0
    private var recoveryUntil: TimeInterval = 0
    private var endingStarted: TimeInterval?
    private var clearPending = false
    private var bossSpawned = false
    private var bossCatchPending = false
    private var goldenCatch = false
    private var aimStart = CGPoint.zero
    private var aimPoint = CGPoint.zero
    private var aimStartedAt: TimeInterval = 0
    private var isThrowArmed = false
    private var throwPower: CGFloat = 360
    private var throwSide: CGFloat = 0
    private var throwCurve: CGFloat = 54
    private var throwOrigin = CGPoint.zero
    private var throwWind: CGFloat = 0
    private var returnDrift: CGFloat = 0
    private var bankArmedThisThrow = false
    private var hitKeys: Set<String> = []
    private var scoringTargetIDs: Set<Int> = []
    private var throwHitCount = 0
    private var meaningfulHits = 0
    private var bestCombo = 0
    private var bestThrow = 0
    private var goalCount = 0
    private var pendingGoalCount = 0
    private var pendingBossDamage = 0
    private var catchAttempts = 0
    private var throwCount = 0
    private var armorBreaksRemaining = 0
    private var missCount = 0
    private var perfectCatchStreak = 0
    private var rodeoWave = 0
    private var rodeoSeed = Int.random(in: 0..<LevelDefinition.all.count)
    private var activeRodeoTemplate: LevelDefinition?
    private var bossRushIndex = 0
    private var bossRushModifiers: Set<GameplayModifier> = []
    private var activeBossDefinition: LevelDefinition?
    private var mechanismCommittedProgress: [MechanismSequenceID: Int] = [:]
    private var isDraggingCatcher = false
    private var souvenirDropEmitted = false
    private var souvenirFound = false
    private var pendingSouvenirID: RooBallsSouvenirID?
    private var souvenirAwaitingReturn = false
    private var souvenirCapturedThisThrow = false
    private weak var activeSouvenirNode: SKNode?
    private var hasFinished = false
    private var hasConfiguredScene = false
    private var lastHUDUpdate: TimeInterval = -1
    private var lastTelegraphBeat = -1
    private var nextTrailParticleAt: TimeInterval = 0
    private var toastExpiresAt: TimeInterval = 0
    private var toastPriority = 0
    private var toastText = ""
    private var activeMicroPops = 0

    init(
        size: CGSize,
        level: LevelDefinition,
        run: GameRunDefinition,
        boomerangID: TourBoomerangID,
        boomerangStats: TourBoomerangStats,
        settings: GameSettings,
        collectedSouvenirs: Set<RooBallsSouvenirID>,
        roadBadgeCount: Int
    ) {
        self.level = level
        self.run = run
        self.boomerangID = boomerangID
        self.boomerangStats = boomerangStats
        self.settings = settings
        self.collectedSouvenirs = collectedSouvenirs
        self.roadBadgeCount = min(162, max(0, roadBadgeCount))
        feedback = GameFeedbackService(settings: settings)
        let catcherStart = CGPoint(
            x: size.width * 0.5,
            y: max(92, size.height * 0.12)
        )
        catchController = CatchController(
            playfield: CGRect(origin: .zero, size: size),
            catcherPosition: catcherStart,
            assistScale: CGFloat(boomerangStats.catchRadius / 26)
                * (settings.expandedCatchAssist ? 1.35 : 1)
        )
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = UIColor(hex: level.palette.skyTop)
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    override func didMove(to view: SKView) {
        guard !hasConfiguredScene else { return }
        hasConfiguredScene = true
        view.ignoresSiblingOrder = true
        view.preferredFramesPerSecond = 120
        view.isMultipleTouchEnabled = false
        anchorPoint = .zero
        configureScene()
        beginLevel()
        feedback.startMusic()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard oldSize != .zero else { return }
        catchController = CatchController(
            playfield: CGRect(origin: .zero, size: size),
            catcherPosition: CGPoint(
                x: min(size.width, max(0, catchController.catcherPosition.x)),
                y: playerPosition.y
            ),
            assistScale: CGFloat(boomerangStats.catchRadius / 26)
                * (settings.expandedCatchAssist ? 1.35 : 1)
        )
        visibilityOverlay.size = size
        rebuildBackground()
        boomerang.position = playerPosition
        updateCatcherPresentation()
    }

    private var playerPosition: CGPoint {
        CGPoint(x: size.width * 0.5, y: max(92, size.height * 0.12))
    }

    private var runDuration: TimeInterval? {
        run.duration
    }

    private var effectiveGoal: Int {
        Self.goal(for: level, run: run)
    }

    private var missLimit: Int? {
        run.missedCatchLimit
            ?? (activeModifiers.contains(.limitedMisses) ? 3 : nil)
    }

    private var activeModifiers: Set<GameplayModifier> {
        if run.kind == .bossRush {
            return bossRushModifiers
        }
        if run.kind == .rodeo {
            return activeRodeoTemplate?.modifiers ?? level.modifiers
        }
        return level.modifiers
    }

    private var activeGameplayTemplate: LevelDefinition {
        if run.kind == .bossRush, let activeBossDefinition {
            return activeBossDefinition
        }
        if run.kind == .rodeo, let activeRodeoTemplate {
            return activeRodeoTemplate
        }
        return level
    }

    static func goal(
        for level: LevelDefinition,
        run: GameRunDefinition
    ) -> Int {
        switch run.kind {
        case .campaign:
            return level.goal
        case let .stunt(id):
            return StuntCatalog.definition(for: id).goal
        case .rodeo:
            return 30
        case .bossRush:
            return 45
        }
    }

    private func configureScene() {
        removeAllChildren()
        addChild(worldNode)
        worldNode.addChild(sceneryNode)
        worldNode.addChild(critterLayer)
        worldNode.addChild(effectsLayer)
        visibilityOverlay.color = UIColor(hex: "#182326")
        visibilityOverlay.size = size
        visibilityOverlay.anchorPoint = .zero
        visibilityOverlay.position = .zero
        visibilityOverlay.alpha = 0
        visibilityOverlay.zPosition = 28
        worldNode.addChild(visibilityOverlay)

        aimGuide.strokeColor = UIColor.white.withAlphaComponent(0.66)
        aimGuide.lineWidth = 2
        aimGuide.glowWidth = 2
        aimGuide.zPosition = 30
        aimGuide.isHidden = true
        worldNode.addChild(aimGuide)

        configureBoomerang()
        worldNode.addChild(boomerang)
        configureCatcher()
        worldNode.addChild(catcherNode)

        catchRing.strokeColor = UIColor(hex: "#FFE09A")
        catchRing.lineWidth = 5
        catchRing.glowWidth = 5
        catchRing.zPosition = 40
        catchRing.isHidden = true
        worldNode.addChild(catchRing)

        let arrowPath = CGMutablePath()
        arrowPath.move(to: CGPoint(x: 0, y: 9))
        arrowPath.addLine(to: CGPoint(x: 14, y: 0))
        arrowPath.addLine(to: CGPoint(x: 0, y: -9))
        catchDirectionArrow.path = arrowPath
        catchDirectionArrow.fillColor = UIColor(hex: "#FFE09A")
        catchDirectionArrow.strokeColor = .clear
        catchDirectionArrow.zPosition = 41
        catchDirectionArrow.isHidden = true
        worldNode.addChild(catchDirectionArrow)

        toastContainer.zPosition = 60
        toastContainer.alpha = 0
        toastBackground.fillColor = UIColor(hex: "#1D1626").withAlphaComponent(0.88)
        toastBackground.strokeColor = UIColor.white.withAlphaComponent(0.14)
        toastBackground.lineWidth = 1
        toastLabel.fontColor = UIColor(hex: "#FFF6E0")
        toastLabel.verticalAlignmentMode = .center
        toastContainer.addChild(toastBackground)
        toastContainer.addChild(toastLabel)
        worldNode.addChild(toastContainer)

        bankPopLabel.fontSize = 17
        bankPopLabel.zPosition = 46
        bankPopLabel.alpha = 0
        worldNode.addChild(bankPopLabel)
        rebuildBackground()
    }

    private func configureBoomerang() {
        boomerang.removeAllChildren()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -32, y: 11))
        path.addLine(to: CGPoint(x: 0, y: -13))
        path.addLine(to: CGPoint(x: 32, y: 11))
        boomerang.path = path
        let hasMasterOpener = collectedSouvenirs.count >= 27
        let hasChromeBoomerang = roadBadgeCount >= 81
        boomerang.strokeColor = UIColor(
            hex: hasMasterOpener
                ? "#F2C94C"
                : hasChromeBoomerang
                    ? "#DCE7EE"
                    : boomerangID.gameAccentHex
        )
        boomerang.lineWidth = 11
        boomerang.lineCap = .round
        boomerang.lineJoin = .round
        boomerang.glowWidth = hasMasterOpener ? 6 : 1.5
        boomerang.zPosition = 35
        boomerang.position = playerPosition

        if hasMasterOpener {
            let opener = SKShapeNode(circleOfRadius: 8)
            opener.fillColor = .clear
            opener.strokeColor = UIColor(hex: "#FFF0A8")
            opener.lineWidth = 4
            opener.position = CGPoint(x: 0, y: -13)
            boomerang.addChild(opener)
        } else if collectedSouvenirs.count >= 18 {
            let charm = SKShapeNode(
                rectOf: CGSize(width: 10, height: 14),
                cornerRadius: 5
            )
            charm.name = "collectionCharm"
            charm.fillColor = UIColor(hex: "#C98A32")
            charm.strokeColor = UIColor(hex: "#FFE18A")
            charm.lineWidth = 1.5
            charm.position = CGPoint(x: -31, y: 20)
            boomerang.addChild(charm)
        }
    }

    private func configureCatcher() {
        catcherNode.removeAllChildren()
        let shadow = SKShapeNode(
            ellipseOf: CGSize(width: 74, height: 18)
        )
        shadow.fillColor = UIColor.black.withAlphaComponent(0.24)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -18)
        catcherNode.addChild(shadow)

        for side: CGFloat in [-1, 1] {
            let glove = SKShapeNode(
                rectOf: CGSize(width: 28, height: 24),
                cornerRadius: 10
            )
            glove.fillColor = UIColor(hex: "#D79B32")
            glove.strokeColor = UIColor(hex: "#FFE18A")
            glove.lineWidth = 2
            glove.position = CGPoint(x: side * 20, y: 2)
            glove.zRotation = side * 0.18
            catcherNode.addChild(glove)
        }

        let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        badge.text = "BONZO"
        badge.fontSize = 8
        badge.fontColor = UIColor(hex: "#FFF2CA")
        badge.verticalAlignmentMode = .center
        badge.position = CGPoint(x: 0, y: -8)
        catcherNode.addChild(badge)
        catcherNode.zPosition = 34
        updateCatcherPresentation()
    }

    private func updateCatcherPresentation() {
        catcherNode.position = catchController.catcherPosition
        catchRing.position = catchController.catcherPosition
    }

    private func rebuildBackground() {
        sceneryNode.removeAllChildren()
        let palette = level.palette

        let sky = SKSpriteNode(color: UIColor(hex: palette.skyTop), size: size)
        sky.anchorPoint = .zero
        sky.position = .zero
        sky.zPosition = -100
        sceneryNode.addChild(sky)

        let middle = SKSpriteNode(
            color: UIColor(hex: palette.skyBottom).withAlphaComponent(0.78),
            size: CGSize(width: size.width, height: size.height * 0.64)
        )
        middle.anchorPoint = .zero
        middle.position = .zero
        middle.zPosition = -99
        sceneryNode.addChild(middle)

        let glow = SKShapeNode(circleOfRadius: size.width * 0.1)
        glow.fillColor = UIColor(hex: palette.accent)
        glow.strokeColor = .clear
        glow.glowWidth = 18
        glow.position = CGPoint(
            x: size.width * (level.id.isMultiple(of: 2) ? 0.24 : 0.76),
            y: size.height * 0.8
        )
        glow.zPosition = -96
        sceneryNode.addChild(glow)

        let ridgePath = CGMutablePath()
        ridgePath.move(to: CGPoint(x: 0, y: size.height * 0.43))
        ridgePath.addCurve(
            to: CGPoint(x: size.width * 0.52, y: size.height * 0.51),
            control1: CGPoint(x: size.width * 0.17, y: size.height * 0.61),
            control2: CGPoint(x: size.width * 0.35, y: size.height * 0.4)
        )
        ridgePath.addCurve(
            to: CGPoint(x: size.width, y: size.height * 0.47),
            control1: CGPoint(x: size.width * 0.73, y: size.height * 0.63),
            control2: CGPoint(x: size.width * 0.86, y: size.height * 0.39)
        )
        ridgePath.addLine(to: CGPoint(x: size.width, y: 0))
        ridgePath.addLine(to: .zero)
        ridgePath.closeSubpath()
        let ridge = SKShapeNode(path: ridgePath)
        ridge.fillColor = UIColor(hex: palette.ground)
        ridge.strokeColor = .clear
        ridge.zPosition = -94
        sceneryNode.addChild(ridge)

        let ground = SKSpriteNode(
            color: UIColor(hex: palette.ground),
            size: CGSize(width: size.width, height: size.height * 0.44)
        )
        ground.anchorPoint = .zero
        ground.position = .zero
        ground.zPosition = -93
        sceneryNode.addChild(ground)

        for index in 0..<11 {
            let path = CGMutablePath()
            let y = size.height * (0.08 + CGFloat(index) * 0.033)
            path.move(to: CGPoint(x: size.width * 0.06, y: y))
            path.addQuadCurve(
                to: CGPoint(x: size.width * 0.94, y: y),
                control: CGPoint(x: size.width * 0.5, y: y + CGFloat(index % 3) * 3)
            )
            let line = SKShapeNode(path: path)
            line.strokeColor = UIColor(hex: palette.accent).withAlphaComponent(0.2)
            line.lineWidth = 1.4
            line.zPosition = -92
            sceneryNode.addChild(line)
        }

        addStageScenery()
    }

    private func addStageScenery() {
        switch level.region {
        case .redCentre:
            for point in [CGPoint(x: 0.08, y: 0.47), CGPoint(x: 0.89, y: 0.52)] {
                let mesa = SKShapeNode(rectOf: CGSize(width: 60, height: 220), cornerRadius: 10)
                mesa.fillColor = UIColor(hex: level.kind == .superMuscle ? "#2B2039" : "#70404C")
                mesa.strokeColor = .clear
                mesa.position = CGPoint(x: size.width * point.x, y: size.height * point.y)
                mesa.zPosition = -91
                sceneryNode.addChild(mesa)
            }
        case .eucalyptusEast:
            for point in [CGPoint(x: 0.1, y: 0.48), CGPoint(x: 0.9, y: 0.45)] {
                let trunkPath = CGMutablePath()
                trunkPath.move(to: .zero)
                trunkPath.addCurve(
                    to: CGPoint(x: 8, y: 150),
                    control1: CGPoint(x: -12, y: 48),
                    control2: CGPoint(x: 18, y: 104)
                )
                let tree = SKShapeNode(path: trunkPath)
                tree.strokeColor = UIColor(hex: "#263C3F")
                tree.lineWidth = 7
                tree.lineCap = .round
                tree.position = CGPoint(x: size.width * point.x, y: size.height * point.y)
                tree.zPosition = -90
                sceneryNode.addChild(tree)
            }
        case .wildWest:
            for index in 0..<22 {
                let grassPath = CGMutablePath()
                grassPath.move(to: .zero)
                grassPath.addQuadCurve(
                    to: CGPoint(
                        x: CGFloat(index.isMultiple(of: 2) ? 7 : -7),
                        y: 28
                    ),
                    control: CGPoint(
                        x: CGFloat(index.isMultiple(of: 3) ? -4 : 4),
                        y: 13
                    )
                )
                let grass = SKShapeNode(path: grassPath)
                grass.strokeColor = UIColor(hex: "#B8A26D").withAlphaComponent(0.68)
                grass.lineWidth = 3
                grass.position = CGPoint(
                    x: CGFloat(index) / 21 * size.width,
                    y: size.height * (0.2 + CGFloat(index % 4) * 0.06)
                )
                grass.zPosition = -89
                sceneryNode.addChild(grass)
            }
        case .tropicalNorth:
            for point in [CGPoint(x: 0.12, y: 0.39), CGPoint(x: 0.86, y: 0.34)] {
                let water = SKShapeNode(ellipseOf: CGSize(width: 84, height: 24))
                water.fillColor = UIColor(hex: "#1D5556").withAlphaComponent(0.78)
                water.strokeColor = UIColor(hex: "#8BC8A0").withAlphaComponent(0.38)
                water.lineWidth = 2
                water.position = CGPoint(
                    x: size.width * point.x,
                    y: size.height * point.y
                )
                water.zPosition = -90
                sceneryNode.addChild(water)
            }
        case .southernNight:
            for _ in 0..<18 {
                let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 1...2.5))
                star.fillColor = UIColor(hex: level.palette.accent)
                    .withAlphaComponent(CGFloat.random(in: 0.35...0.78))
                star.strokeColor = .clear
                star.position = CGPoint(
                    x: CGFloat.random(in: 12...(size.width - 12)),
                    y: CGFloat.random(in: size.height * 0.58...size.height * 0.9)
                )
                star.zPosition = -89
                sceneryNode.addChild(star)
            }
        }
    }

    private func beginLevel() {
        mode = .ready
        boomerang.position = playerPosition
        boomerang.zRotation = -0.24
        if activeModifiers.contains(.forcedFrenzy) {
            frenzyController = FrenzyController(charge: 100)
        }
        spawnInitialCritters()
        switch run.kind {
        case .campaign, .stunt:
            showToast(level.mechanic, duration: 1.0)
        default:
            break
        }
        publishHUD(force: true)
    }

    func setGameplayPaused(_ paused: Bool) {
        guard isPaused != paused else { return }
        if !paused {
            lastUpdateTime = 0
        }
        isPaused = paused
    }

    private func spawnInitialCritters() {
        switch run.kind {
        case .bossRush:
            spawnBossRushBoss()
        case .rodeo:
            spawnRodeoWave(force: true)
        case let .stunt(id):
            spawnStuntChallenge(id)
        default:
            if level.isBoss || level.archetype == .confidenceBoss {
                spawnBossChallenge(for: level)
            } else {
                let appearances = level.species.isEmpty
                    ? [SpeciesAppearance(level.featuredSpecies)]
                    : level.species
                let structured = hasStructuredMechanisms
                for (index, appearance) in appearances.prefix(3).enumerated() {
                    if structured, appearance.role == .mechanism {
                        let animal = appearance.species.rendererAnimal
                        spawnCritter(
                            species: appearance.species,
                            role: .protected,
                            kind: animal.rendererKind,
                            animal: animal,
                            archetype: .openHop,
                            x: 0.16 + CGFloat(index) * 0.12,
                            y: 0.32 + CGFloat(index % 2) * 0.06
                        )
                    } else {
                        spawnAppearance(
                            appearance,
                            carriesSouvenir: index == 0
                                && appearance.role == .opponent
                                && canSpawnSouvenirCarrier,
                            x: index == 0
                                ? 0.30
                                : 0.72 - CGFloat(index) * 0.12,
                            y: 0.43 + CGFloat(index % 2) * 0.08
                        )
                    }
                }
                if !appearances.contains(where: {
                    $0.role == .opponent || $0.role == .mechanism
                }), !structured {
                    spawnCritter(
                        species: level.featuredSpecies,
                        role: .mechanism,
                        kind: level.kind,
                        animal: level.animal,
                        archetype: level.archetype,
                        x: 0.5,
                        y: 0.43
                    )
                }
                addModifierActors(for: level)
            }
            spawnSouvenirRackIfNeeded()
        }
    }

    private var hasStructuredMechanisms: Bool {
        activeModifiers.contains(.orderedSwitches)
            || activeModifiers.contains(.vineGates)
            || activeModifiers.contains(.fruitBank)
            || activeModifiers.contains(.singleBank)
            || activeModifiers.contains(.inflatableTarget)
    }

    private func spawnStuntChallenge(_ id: StuntID) {
        let definition = StuntCatalog.definition(for: id)
        if id == .redCentreStarlightCatch
            || id == .actFivePerfectCatches {
            spawnPerfectStuntTarget(id)
            return
        }

        let actorCount = min(8, definition.goal)
        let positions = stuntArcPositions(count: actorCount)
        let species: [AustralianSpecies]
        if id == .actNineChaptersOneThrow {
            species = [
                .easternGreyKangaroo,
                .bareNosedWombat,
                .tasmanianDevil,
                .emu,
                .westernGreyKangaroo,
                .agileWallaby,
                .perentie,
                .southernCassowary,
            ]
        } else {
            species = Array(
                repeating: level.featuredSpecies,
                count: actorCount
            )
        }

        let sequence: MechanismSequenceID = switch id {
        case .queenslandVineGates:
            .vineGates
        case .queenslandRainforestDrums:
            .orderedSwitches
        case .topEndCrocBell:
            .fruitBank
        case .victoriaHeadwindBank:
            .singleBank
        default:
            .inflatableTargets
        }

        for index in 0..<actorCount {
            let requiredPass: BoomerangPass?
            if id == .nswDoubleReturn {
                requiredPass = .returning
            } else if id == .actNineChaptersOneThrow {
                requiredPass = index < 4 ? .outbound : .returning
            } else if id == .victoriaHeadwindBank
                        || id == .topEndCrocBell {
                requiredPass = index == 0 ? .outbound : .returning
            } else if id == .queenslandVineGates {
                requiredPass = .returning
            } else {
                requiredPass = nil
            }
            let actorSpecies = species[index]
            let label = stuntMechanismLabel(id: id, index: index)
            let position: CGPoint
            if id == .nswDoubleReturn {
                position = [
                    CGPoint(x: 0.70, y: 0.52),
                    CGPoint(x: 0.57, y: 0.38),
                ][index]
            } else if id == .queenslandVineGates {
                position = [
                    CGPoint(x: 0.75, y: 0.57),
                    CGPoint(x: 0.67, y: 0.47),
                    CGPoint(x: 0.55, y: 0.35),
                ][index]
            } else {
                position = positions[index]
            }
            spawnCritter(
                species: actorSpecies,
                role: .mechanism,
                kind: actorSpecies.rendererAnimal.rendererKind,
                animal: actorSpecies.rendererAnimal,
                archetype: id == .nswDoubleReturn
                    ? .packLeaderFeint
                    : .openHop,
                x: position.x,
                y: position.y,
                mechanismSequence: sequence,
                mechanismOrder: index,
                requiredPass: requiredPass,
                mechanismLabel: label
            )
        }

        switch id {
        case .victoriaPenguinGap:
            spawnProtectedStuntAnimal(
                .littlePenguin,
                x: 0.39,
                y: 0.34
            )
            spawnProtectedStuntAnimal(
                .littlePenguin,
                x: 0.61,
                y: 0.34
            )
        case .topEndCrocBell:
            spawnProtectedStuntAnimal(
                .saltwaterCrocodile,
                x: 0.32,
                y: 0.30
            )
        case .queenslandVineGates:
            spawnProtectedStuntAnimal(
                .bennettsTreeKangaroo,
                x: 0.20,
                y: 0.33
            )
        default:
            break
        }
    }

    private func spawnPerfectStuntTarget(_ id: StuntID) {
        guard critters.filter({
            !$0.isResolved
                && ($0.role == .opponent || $0.role == .mechanism)
        }).isEmpty else {
            return
        }
        let species: AustralianSpecies = id == .redCentreStarlightCatch
            ? .mala
            : .easternGreyKangaroo
        spawnCritter(
            species: species,
            role: .mechanism,
            kind: species.rendererAnimal.rendererKind,
            animal: species.rendererAnimal,
            archetype: .openHop,
            x: 0.64,
            y: 0.46,
            mechanismLabel: "PERFECT"
        )
    }

    private func spawnProtectedStuntAnimal(
        _ species: AustralianSpecies,
        x: CGFloat,
        y: CGFloat
    ) {
        let animal = species.rendererAnimal
        spawnCritter(
            species: species,
            role: .protected,
            kind: animal.rendererKind,
            animal: animal,
            archetype: .openHop,
            x: x,
            y: y
        )
    }

    private func stuntArcPositions(count: Int) -> [CGPoint] {
        let route = [
            CGPoint(x: 0.57, y: 0.36),
            CGPoint(x: 0.66, y: 0.44),
            CGPoint(x: 0.73, y: 0.52),
            CGPoint(x: 0.77, y: 0.59),
            CGPoint(x: 0.74, y: 0.56),
            CGPoint(x: 0.68, y: 0.48),
            CGPoint(x: 0.60, y: 0.40),
            CGPoint(x: 0.52, y: 0.34),
        ]
        return Array(route.prefix(max(0, min(8, count))))
    }

    private func stuntMechanismLabel(
        id: StuntID,
        index: Int
    ) -> String {
        switch id {
        case .victoriaHeadwindBank:
            index == 0 ? "鐵皮" : "回程牌"
        case .victoriaPenguinGap:
            "縫 \(index + 1)"
        case .tasmaniaDevilWheel:
            "輪靶 \(index + 1)"
        case .topEndCrocBell:
            index == 0 ? "浮標" : "銅鈴"
        case .queenslandVineGates:
            ["高門", "中門", "低門"][index]
        case .queenslandRainforestDrums:
            ["金鼓", "綠鼓", "紅鼓"][index]
        case .actNineChaptersOneThrow:
            "\(index + 1)／8"
        default:
            "靶 \(index + 1)"
        }
    }

    private func spawnBossChallenge(for definition: LevelDefinition) {
        activeBossDefinition = definition
        mechanismCommittedProgress[.bossPrelude] = 0
        let challenge = bossChallengePlan(for: definition)
        let bossRole: SpeciesRole = challenge.bodyIsProtected
            ? .protected
            : .opponent
        spawnCritter(
            species: definition.featuredSpecies,
            role: bossRole,
            kind: definition.kind == .superMuscle
                ? .superMuscle
                : .muscle,
            animal: definition.animal,
            archetype: .confidenceBoss,
            x: 0.5,
            y: 0.47
        )
        bossSpawned = true

        for actor in challenge.actors {
            spawnMechanismActor(actor)
        }
        if definition.modifiers.contains(.mirageDecoys) {
            for index in 0..<min(2, 8 - activeActorCount) {
                spawnCritter(
                    species: definition.featuredSpecies,
                    role: .hint,
                    kind: definition.kind,
                    animal: definition.animal,
                    archetype: .openHop,
                    x: index == 0 ? 0.18 : 0.82,
                    y: 0.38 + CGFloat(index) * 0.10
                )
                critters.last?.alpha = 0.42
            }
        }
        if !challenge.actors.isEmpty {
            showToast(challenge.title, color: "#FFE09A", duration: 1.6)
        }
    }

    private func bossChallengePlan(
        for definition: LevelDefinition
    ) -> BossChallengePlan {
        let chapter = definition.chapterIndex
        let specs: [(String, CGPoint, BoomerangPass?)]
        let protectedBody: Bool
        switch chapter {
        case 1:
            protectedBody = false
            specs = [
                ("頂點靶", .init(x: 0.68, y: 0.55), .outbound),
                ("拳套扣", .init(x: 0.59, y: 0.39), .returning),
            ]
        case 2:
            protectedBody = false
            specs = [
                ("土丘閘", .init(x: 0.63, y: 0.36), .outbound),
                ("背甲扣", .init(x: 0.68, y: 0.48), .returning),
            ]
        case 3:
            protectedBody = true
            specs = [
                ("輪靶 1", .init(x: 0.58, y: 0.36), .outbound),
                ("輪靶 2", .init(x: 0.67, y: 0.44), .outbound),
                ("輪靶 3", .init(x: 0.74, y: 0.54), .outbound),
                ("輪靶 4", .init(x: 0.67, y: 0.48), .returning),
                ("釋放扣", .init(x: 0.56, y: 0.36), .returning),
            ]
        case 4:
            protectedBody = false
            specs = [
                ("背帶 1", .init(x: 0.60, y: 0.38), .outbound),
                ("背帶 2", .init(x: 0.71, y: 0.51), .outbound),
                ("背帶 3", .init(x: 0.62, y: 0.42), .returning),
            ]
        case 5:
            protectedBody = false
            specs = [
                ("浪板 1", .init(x: 0.58, y: 0.35), .outbound),
                ("浪板 2", .init(x: 0.72, y: 0.48), .outbound),
                ("浪板 3", .init(x: 0.61, y: 0.39), .returning),
            ]
        case 6:
            protectedBody = true
            specs = [
                ("浮鎖 1", .init(x: 0.57, y: 0.35), .outbound),
                ("浮鎖 2", .init(x: 0.66, y: 0.43), .outbound),
                ("浮鎖 3", .init(x: 0.74, y: 0.53), .outbound),
                ("浮鎖 4", .init(x: 0.67, y: 0.47), .returning),
                ("銅鈴", .init(x: 0.55, y: 0.35), .returning),
            ]
        case 7:
            protectedBody = false
            specs = [
                ("岩甲 1", .init(x: 0.60, y: 0.38), .outbound),
                ("岩甲 2", .init(x: 0.72, y: 0.51), .outbound),
                ("尾壓牌", .init(x: 0.60, y: 0.39), .returning),
            ]
        case 8:
            protectedBody = true
            specs = [
                ("金鼓", .init(x: 0.57, y: 0.35), .outbound),
                ("綠鼓", .init(x: 0.66, y: 0.44), .outbound),
                ("紅鼓", .init(x: 0.74, y: 0.53), .outbound),
                ("競技閘", .init(x: 0.66, y: 0.46), .returning),
                ("終點牌", .init(x: 0.54, y: 0.35), .returning),
            ]
        default:
            protectedBody = false
            specs = []
        }
        let actors = specs.enumerated().map { index, spec in
            MechanismActorPlan(
                species: definition.featuredSpecies,
                label: spec.0,
                position: spec.1,
                sequence: .bossPrelude,
                order: index,
                requiredPass: spec.2
            )
        }
        return BossChallengePlan(
            title: chapter == 9
                ? "四階段總決賽"
                : "\(definition.chapter.name)・\(actors.count) 段機關",
            bodyIsProtected: protectedBody,
            actors: actors
        )
    }

    override func update(_ currentTime: TimeInterval) {
        guard !hasFinished else { return }
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }

        let rawDelta = max(0, currentTime - lastUpdateTime)
        let frameDelta = rawDelta > 0.25 ? 0 : rawDelta
        let motionDelta = min(frameDelta, 0.05)
        lastUpdateTime = currentTime
        clock += frameDelta

        if endingStarted == nil, let duration = runDuration {
            elapsed += frameDelta
            if elapsed >= duration {
                elapsed = duration
                endingStarted = clock
                clearPending = run.kind == .rodeo
                    ? (missLimit.map { missCount < $0 } ?? true)
                    : goalCount >= effectiveGoal
                if mode == .aiming {
                    mode = .ready
                    aimGuide.isHidden = true
                }
            }
        } else if endingStarted == nil {
            elapsed += frameDelta
        }

        if frenzyController.tick(frameDelta, isFlying: mode == .flying) {
            showToast("狂鏢收工", color: "#FFF0C9")
        }
        updateRunPhase()
        updateModifierPresentation()
        updateSpawning()
        updateCritters(delta: motionDelta)
        updateBoomerang(delta: motionDelta)
        updateToast()

        if let endingStarted,
           (mode == .ready && clock - endingStarted >= 0.95)
            || clock - endingStarted >= 2.1 {
            finishLevel(cleared: clearPending)
        }
        publishHUD()
    }

    private func updateSpawning() {
        guard endingStarted == nil else { return }

        guard clock >= nextSpawnAt else { return }
        guard !bossSpawned else { return }
        if case let .stunt(id) = run.kind {
            if isSingleThrowStunt {
                return
            }
            spawnPerfectStuntTarget(id)
            nextSpawnAt = clock + 0.5
            return
        }
        let activeCount = critters.filter {
            !$0.isResolved
                && ($0.role == .opponent || $0.role == .mechanism)
        }.count
        let template = activeGameplayTemplate
        let targetLimit = min(8, max(1, template.rules.maxActiveTargets))
        guard activeCount < targetLimit else {
            nextSpawnAt = clock + 0.5
            return
        }

        if run.kind == .rodeo {
            spawnRodeoWave(force: false)
        } else if hasStructuredMechanisms {
            addStructuredMechanismActors(for: template)
        } else {
            let appearance = template.species.filter {
                $0.role == .opponent || $0.role == .mechanism
            }.randomElement() ?? SpeciesAppearance(
                template.featuredSpecies,
                role: template.featuredSpecies.defaultRole == .opponent
                    ? .opponent
                    : .mechanism
            )
            spawnAppearance(
                appearance,
                carriesSouvenir: appearance.role == .opponent
                    && canSpawnSouvenirCarrier,
                archetype: template.archetype
            )
        }
        let interval = frenzyController.isActive
            ? 0.47
            : max(0.72, 1.45 - elapsed * 0.008)
        nextSpawnAt = clock + interval
    }

    private func spawnAppearance(
        _ appearance: SpeciesAppearance,
        carriesSouvenir: Bool = false,
        x normalizedX: CGFloat = CGFloat.random(in: 0.15...0.85),
        y normalizedY: CGFloat = CGFloat.random(in: 0.34...0.55),
        archetype: GameplayArchetype? = nil
    ) {
        let animal = appearance.species.rendererAnimal
        spawnCritter(
            species: appearance.species,
            role: appearance.role,
            kind: animal.rendererKind,
            animal: animal,
            archetype: archetype ?? activeGameplayTemplate.archetype,
            carriesSouvenir: carriesSouvenir,
            x: normalizedX,
            y: normalizedY
        )
    }

    private func spawnSouvenirRackIfNeeded() {
        guard
            canSpawnSouvenirCarrier,
            !critters.contains(where: { $0.carriesSouvenir })
        else {
            return
        }
        if critters.filter({ !$0.isResolved }).count >= 8,
           let expendable = critters.first(where: {
               $0.role == .hint || $0.role == .scenery
           }) {
            expendable.removeFromParent()
            critters.removeAll { $0 === expendable }
        }
        guard critters.filter({ !$0.isResolved }).count < 8 else { return }
        spawnCritter(
            species: level.featuredSpecies,
            role: .mechanism,
            kind: level.kind,
            animal: level.animal,
            archetype: .openHop,
            carriesSouvenir: true,
            x: 0.14,
            y: 0.34
        )
    }

    private func spawnCritter(
        species: AustralianSpecies,
        role: SpeciesRole,
        kind: CritterKind,
        animal: AustralianAnimal,
        archetype: GameplayArchetype,
        carriesSouvenir: Bool = false,
        x normalizedX: CGFloat = CGFloat.random(in: 0.15...0.85),
        y normalizedY: CGFloat = CGFloat.random(in: 0.34...0.55),
        mechanismSequence: MechanismSequenceID? = nil,
        mechanismOrder: Int? = nil,
        requiredPass: BoomerangPass? = nil,
        mechanismLabel: String? = nil
    ) {
        guard activeActorCount < 8 else { return }
        let node = CritterNode(
            id: nextCritterID,
            species: species,
            role: role,
            kind: kind,
            animal: animal,
            archetype: archetype,
            carriesSouvenir: carriesSouvenir,
            mechanismSequence: mechanismSequence,
            mechanismOrder: mechanismOrder,
            requiredPass: requiredPass,
            mechanismLabel: mechanismLabel
        )
        nextCritterID += 1
        node.position = CGPoint(x: size.width * normalizedX, y: size.height * normalizedY)
        node.baseY = node.position.y
        node.direction = role == .mechanism
            ? 1
            : (Bool.random() ? 1 : -1)
        node.xScale = node.direction * node.animal.baseScale
        node.yScale = node.animal.baseScale
        node.zPosition = 10 + node.position.y / max(1, size.height)
        node.beginBehavior(at: clock)
        if mechanismSequence != nil,
           !(mechanismSequence == .inflatableTargets
                && activeModifiers.contains(.horizontalScroll)) {
            node.moveSpeed = 0
        } else if activeModifiers.contains(.fixedTargets) {
            node.moveSpeed = 0
        } else if activeModifiers.contains(.horizontalScroll) {
            node.moveSpeed *= 1.6
        }
        critterLayer.addChild(node)
        critters.append(node)
    }

    private func updateCritters(delta: TimeInterval) {
        for critter in critters where !critter.isResolved {
            let frenzyScale = frenzyController.isActive ? 0.85 : 1
            let rodeoScale = run.kind == .rodeo
                ? 1 + Double(rodeoWave) * 0.12
                : 1
            let targetDelta = delta * frenzyScale * rodeoScale
            critter.updateBehavior(
                clock: clock,
                delta: targetDelta,
                sceneWidth: size.width
            )
            if activeModifiers.contains(.verticalTrack) {
                critter.position.y += sin(
                    clock * 1.8 + Double(critter.critterID)
                ) * 52
            }
            if activeModifiers.contains(.dynamicShadow) {
                critter.alpha = CGFloat(
                    0.58 + 0.42 * abs(sin(clock + Double(critter.critterID)))
                )
            }
        }
        critters.removeAll { $0.parent == nil }
    }

    private var activeActorCount: Int {
        critters.filter { $0.parent != nil }.count
    }

    private func addModifierActors(for template: LevelDefinition) {
        guard activeActorCount < 8 else { return }

        if activeModifiers.contains(.threeLaneChain) {
            let scoringCount = critters.filter {
                !$0.isResolved
                    && ($0.role == .opponent || $0.role == .mechanism)
            }.count
            if scoringCount < 3 {
                for index in scoringCount..<3 {
                    let role = template.featuredSpecies.defaultRole == .opponent
                        ? SpeciesRole.opponent
                        : .mechanism
                    spawnCritter(
                        species: template.featuredSpecies,
                        role: role,
                        kind: template.kind,
                        animal: template.animal,
                        archetype: template.archetype,
                        x: [0.24, 0.5, 0.76][index],
                        y: [0.36, 0.46, 0.56][index]
                    )
                }
            }
        }

        if hasStructuredMechanisms {
            addStructuredMechanismActors(for: template)
        }

        if activeModifiers.contains(.protectedLane),
           !critters.contains(where: { $0.role == .protected }),
           activeActorCount < 8 {
            let protectedSpecies = template.species.first {
                $0.role == .protected
            }?.species ?? .koala
            spawnCritter(
                species: protectedSpecies,
                role: .protected,
                kind: protectedSpecies.rendererAnimal.rendererKind,
                animal: protectedSpecies.rendererAnimal,
                archetype: .openHop,
                x: 0.52,
                y: 0.54
            )
        }

        if activeModifiers.contains(.mirageDecoys) {
            for index in 0..<min(2, 8 - activeActorCount) {
                let before = critters.count
                spawnCritter(
                    species: template.featuredSpecies,
                    role: .hint,
                    kind: template.kind,
                    animal: template.animal,
                    archetype: template.archetype,
                    x: index == 0 ? 0.18 : 0.82,
                    y: 0.37 + CGFloat(index) * 0.12
                )
                if critters.count > before {
                    critters.last?.alpha = 0.48
                }
            }
        }
    }

    private func addStructuredMechanismActors(
        for template: LevelDefinition
    ) {
        let structuredSequences: Set<MechanismSequenceID> = [
            .orderedSwitches,
            .vineGates,
            .fruitBank,
            .singleBank,
            .inflatableTargets,
        ]
        let hasActiveSequence = critters.contains { critter in
            guard
                !critter.isResolved,
                let sequence = critter.mechanismSequence
            else {
                return false
            }
            return structuredSequences.contains(sequence)
        }
        guard !hasActiveSequence else { return }

        let plans = structuredMechanismPlans(for: template)
        guard !plans.isEmpty else { return }
        let requiredSlots = plans.count
        guard activeActorCount + requiredSlots <= 8 else { return }
        for sequence in Set(plans.map(\.sequence)) {
            mechanismCommittedProgress[sequence] = 0
        }
        for plan in plans {
            spawnMechanismActor(plan)
        }
    }

    private func structuredMechanismPlans(
        for template: LevelDefinition
    ) -> [MechanismActorPlan] {
        var plans: [MechanismActorPlan] = []
        let species = template.featuredSpecies

        if activeModifiers.contains(.orderedSwitches) {
            let count = template.id == 36 ? 5 : 3
            let positions = [
                CGPoint(x: 0.57, y: 0.35),
                CGPoint(x: 0.66, y: 0.44),
                CGPoint(x: 0.74, y: 0.53),
                CGPoint(x: 0.66, y: 0.46),
                CGPoint(x: 0.54, y: 0.35),
            ]
            for index in 0..<count {
                plans.append(MechanismActorPlan(
                    species: species,
                    label: template.id == 34
                        ? "浮標 \(index + 1)"
                        : "開關 \(index + 1)",
                    position: positions[index],
                    sequence: .orderedSwitches,
                    order: index,
                    requiredPass: index < (count + 1) / 2
                        ? .outbound
                        : .returning
                ))
            }
        }

        if activeModifiers.contains(.vineGates) {
            let positions = [
                CGPoint(x: 0.75, y: 0.57),
                CGPoint(x: 0.67, y: 0.47),
                CGPoint(x: 0.55, y: 0.35),
            ]
            let labels = ["高門", "中門", "低門"]
            for index in positions.indices {
                plans.append(MechanismActorPlan(
                    species: species,
                    label: labels[index],
                    position: positions[index],
                    sequence: .vineGates,
                    order: index,
                    requiredPass: .returning
                ))
            }
        }

        if activeModifiers.contains(.fruitBank) {
            let labels = template.id == 47
                ? ["左果籃", "右果籃"]
                : ["果籃反彈", "回程終點"]
            let positions = [
                CGPoint(x: 0.67, y: 0.45),
                CGPoint(x: 0.57, y: 0.36),
            ]
            for index in positions.indices {
                plans.append(MechanismActorPlan(
                    species: species,
                    label: labels[index],
                    position: positions[index],
                    sequence: .fruitBank,
                    order: index,
                    requiredPass: index == 0 ? .outbound : .returning
                ))
            }
        } else if activeModifiers.contains(.singleBank) {
            let positions = [
                CGPoint(x: 0.64, y: 0.39),
                CGPoint(x: 0.58, y: 0.36),
            ]
            for index in positions.indices {
                plans.append(MechanismActorPlan(
                    species: species,
                    label: index == 0 ? "斜鐵皮" : "回程牌",
                    position: positions[index],
                    sequence: .singleBank,
                    order: index,
                    requiredPass: index == 0 ? .outbound : .returning
                ))
            }
        }

        if activeModifiers.contains(.inflatableTarget) {
            let route = stuntArcPositions(count: 4)
            let positions = [route[0], route[1], route[3], route[2]]
            for index in positions.indices {
                plans.append(MechanismActorPlan(
                    species: .muskyRatKangaroo,
                    label: "充氣蟾蜍 \(index + 1)",
                    position: positions[index],
                    sequence: .inflatableTargets,
                    order: index,
                    requiredPass: index < 2 ? .outbound : .returning
                ))
            }
        }
        return plans
    }

    private func spawnMechanismActor(_ plan: MechanismActorPlan) {
        let animal = plan.species.rendererAnimal
        spawnCritter(
            species: plan.species,
            role: .mechanism,
            kind: animal.rendererKind,
            animal: animal,
            archetype: .openHop,
            x: plan.position.x,
            y: plan.position.y,
            mechanismSequence: plan.sequence,
            mechanismOrder: plan.order,
            requiredPass: plan.requiredPass,
            mechanismLabel: plan.label
        )
    }

    private func updateModifierPresentation() {
        if activeModifiers.contains(.audioTelegraph) {
            let beat = Int(clock / 1.2)
            if beat != lastTelegraphBeat {
                lastTelegraphBeat = beat
                feedback.play(.aimArmed)
            }
        }

        if activeModifiers.contains(.fogSilhouette) {
            let pulse = 0.18 + 0.15 * (0.5 + 0.5 * sin(clock * 0.8))
            visibilityOverlay.alpha = CGFloat(pulse)
            critterLayer.alpha = 0.58
        } else if activeModifiers.contains(.forestOcclusion)
                    || activeModifiers.contains(.flockOcclusion) {
            visibilityOverlay.alpha = 0.12
            critterLayer.alpha = 0.82
        } else {
            visibilityOverlay.alpha = 0
            critterLayer.alpha = 1
        }

        if activeModifiers.contains(.nocturnalMarkers) {
            visibilityOverlay.alpha = max(visibilityOverlay.alpha, 0.2)
            catchRing.strokeColor = UIColor(hex: "#9BE7FF")
        } else {
            catchRing.strokeColor = UIColor(hex: "#FFE09A")
        }

        if activeModifiers.contains(.movingDeck)
            || activeModifiers.contains(.floatingPlatform) {
            critterLayer.position.y = sin(clock * 1.4) * 10
        } else if activeModifiers.contains(.waterLevel) {
            critterLayer.position.y = CGFloat(
                min(36, floor(elapsed / 12) * 8)
            )
        } else {
            critterLayer.position.y = 0
        }
    }

    private func updateRunPhase() {
        if run.kind == .rodeo {
            let nextWave = min(5, Int(elapsed / 30))
            if nextWave != rodeoWave, mode == .ready {
                rodeoWave = nextWave
                bossSpawned = false
                activeBossDefinition = nil
                mechanismCommittedProgress.removeAll()
                critters.forEach { $0.removeFromParent() }
                critters.removeAll()
                spawnRodeoWave(force: true)
                showToast(
                    "Rodeo 第 \(rodeoWave + 1) 波",
                    priority: 1,
                    color: "#FFE09A",
                    duration: 1.4
                )
            }
        } else if activeModifiers.contains(.relayWaves) {
            let wave = Int(elapsed / 18)
            if wave != rodeoWave {
                rodeoWave = wave
                nextSpawnAt = clock + 0.05
                throwWind = wave.isMultiple(of: 2)
                    ? size.width * 0.08
                    : -size.width * 0.08
            }
        }
    }

    private func spawnRodeoWave(force: Bool) {
        guard force || activeActorCount < 8 else {
            return
        }
        if force {
            let index = (rodeoSeed + rodeoWave * 13)
                % LevelDefinition.all.count
            let template = LevelDefinition.all[index]
            activeRodeoTemplate = template
            mechanismCommittedProgress.removeAll()
            if template.isBoss || template.archetype == .confidenceBoss {
                spawnBossChallenge(for: template)
                showToast("54 模板・\(template.name)", color: "#FFF0B0")
                return
            }

            let appearances = template.species.isEmpty
                ? [SpeciesAppearance(template.featuredSpecies)]
                : template.species
            for (index, appearance) in appearances.prefix(2).enumerated() {
                let animal = appearance.species.rendererAnimal
                if appearance.role == .opponent {
                    spawnAppearance(
                        appearance,
                        x: index == 0 ? 0.34 : 0.72,
                        y: 0.42 + CGFloat(index) * 0.08,
                        archetype: template.archetype
                    )
                } else {
                    spawnCritter(
                        species: appearance.species,
                        role: appearance.role == .scenery
                            ? .scenery
                            : .protected,
                        kind: animal.rendererKind,
                        animal: animal,
                        archetype: .openHop,
                        x: index == 0 ? 0.20 : 0.80,
                        y: 0.32 + CGFloat(index) * 0.05
                    )
                }
            }
            if !critters.contains(where: {
                !$0.isResolved
                    && ($0.role == .opponent || $0.role == .mechanism)
            }), !hasStructuredMechanisms {
                spawnCritter(
                    species: template.featuredSpecies,
                    role: .mechanism,
                    kind: template.kind,
                    animal: template.animal,
                    archetype: template.archetype,
                    x: 0.64,
                    y: 0.45,
                    mechanismLabel: "競技路牌"
                )
            }
            addModifierActors(for: template)
            showToast(
                "54 模板・\(template.id) \(template.name)",
                color: "#FFF0B0"
            )
            return
        }

        guard let template = activeRodeoTemplate else { return }
        if hasStructuredMechanisms {
            addStructuredMechanismActors(for: template)
            return
        }
        let appearance = template.species.filter {
            $0.role == .opponent || $0.role == .mechanism
        }.randomElement() ?? SpeciesAppearance(
            template.featuredSpecies,
            role: template.featuredSpecies.defaultRole == .opponent
                ? .opponent
                : .mechanism
        )
        if appearance.role == .opponent {
            spawnAppearance(
                appearance,
                archetype: template.archetype
            )
        } else {
            spawnCritter(
                species: appearance.species,
                role: .mechanism,
                kind: appearance.species.rendererAnimal.rendererKind,
                animal: appearance.species.rendererAnimal,
                archetype: template.archetype,
                mechanismLabel: "競技路牌"
            )
        }
    }

    private func spawnBossRushBoss() {
        let bossIDs = [6, 12, 18, 24, 30, 36, 42, 48, 54]
        guard bossRushIndex < bossIDs.count else {
            finishLevel(cleared: true)
            return
        }
        let definition = LevelDefinition.level(id: bossIDs[bossRushIndex])
            ?? level
        bossRushModifiers = definition.modifiers
        if bossRushModifiers.contains(.forcedFrenzy),
           !frenzyController.isActive,
           !frenzyController.isArmed {
            frenzyController = FrenzyController(charge: 100)
        }
        spawnBossChallenge(for: definition)
        showToast(
            "\(bossRushIndex + 1)／9・\(definition.name)",
            priority: 1,
            color: "#FFE09A",
            duration: 1.4
        )
    }

    private func advanceBossRush() {
        guard run.kind == .bossRush else { return }
        bossRushIndex += 1
        bossSpawned = false
        activeBossDefinition = nil
        mechanismCommittedProgress.removeAll()
        critters.forEach { $0.removeFromParent() }
        critters.removeAll()
        if bossRushIndex >= 9 {
            finishLevel(cleared: true)
        } else {
            spawnBossRushBoss()
        }
    }

    private func updateBoomerang(delta: TimeInterval) {
        switch mode {
        case .ready:
            boomerang.position = catchController.catcherPosition
            boomerang.zRotation = -0.24 + sin(clock * 4) * 0.025
        case .aiming:
            break
        case .flying:
            let previous = boomerang.position
            let progress = min(1, max(0, (clock - flightStarted) / flightDuration))
            currentFlightProgress = progress
            boomerang.position = boomerangPosition(progress: progress)
            emitRoadBadgeTrailIfNeeded()
            boomerang.zRotation += settings.reduceMotion
                ? CGFloat(delta * 3)
                : CGFloat(delta * 18)
            let pass: BoomerangPass = progress <= 0.5 ? .outbound : .returning
            collideBoomerang(from: previous, to: boomerang.position, pass: pass)
            if pass == .returning {
                collideSouvenir(from: previous, to: boomerang.position)
            }

            let secondsRemaining = flightDuration * (1 - progress)
            if pass == .returning, secondsRemaining <= 0.55 {
                let previewProgress = CGFloat(
                    1 - secondsRemaining / 0.55
                )
                let visibleCatchRadius = CGFloat(boomerangStats.catchRadius)
                    * (settings.expandedCatchAssist ? 1.35 : 1)
                catchRing.path = CGPath(
                    ellipseIn: CGRect(
                        x: -visibleCatchRadius,
                        y: -visibleCatchRadius,
                        width: visibleCatchRadius * 2,
                        height: visibleCatchRadius * 2
                    ),
                    transform: nil
                )
                updateCatcherPresentation()
                catchRing.isHidden = false
                catchRing.setScale(max(0.76, 1.32 - previewProgress * 0.56))
                updateCatchDirectionArrow()
            }

            if progress >= 1 {
                settleCatch()
            }
        case .catching:
            mode = .ready
        }
    }

    private func boomerangPosition(progress: Double) -> CGPoint {
        let p = CGFloat(progress)
        let wave = sin(.pi * p)
        let loop = sin(.pi * 2 * p)
        let returnBlend = pow(p, 6)
        let bankLift: CGFloat = bankArmedThisThrow
            ? sin(.pi * min(1, p * 1.6)) * size.height * 0.055
            : 0
        let fruitKick: CGFloat = bankArmedThisThrow
            && activeModifiers.contains(.fruitBank)
            ? sin(max(0, p - 0.25) * .pi * 1.7)
                * size.width * 0.055
            : 0
        let heatLift: CGFloat = activeModifiers.contains(.heatColumns)
            ? sin(p * .pi * 6) * size.height * 0.045 * wave
            : 0
        let waterLift: CGFloat = activeModifiers.contains(.waterSkip)
            ? abs(sin(p * .pi * 4)) * size.height * 0.025
            : 0
        let terrainLift: CGFloat = activeModifiers.contains(.terrainDeflection)
            ? max(0, sin((p - 0.14) * .pi * 2))
                * size.height * 0.045
            : 0
        let routeFloor: CGFloat = activeModifiers.contains(.lowRouteBlocked)
            || activeModifiers.contains(.waterLevel)
            ? size.height * (0.035 + CGFloat(min(3, Int(elapsed / 12))) * 0.012)
                * wave
            : 0
        return CGPoint(
            x: throwOrigin.x
                + throwSide * wave
                + throwCurve * loop
                + throwWind * wave * p
                + fruitKick
                + returnDrift * returnBlend,
            y: throwOrigin.y
                + throwPower * wave
                + sin(p * .pi * 4) * size.height * 0.008
                + bankLift
                + heatLift
                + waterLift
                + terrainLift
                + routeFloor
        )
    }

    private func emitRoadBadgeTrailIfNeeded() {
        guard roadBadgeCount >= 18, clock >= nextTrailParticleAt else {
            return
        }
        nextTrailParticleAt = clock + (settings.reduceMotion ? 0.12 : 0.055)

        let leaf = SKShapeNode(
            ellipseOf: CGSize(
                width: settings.reduceMotion ? 4 : 7,
                height: settings.reduceMotion ? 3 : 4
            )
        )
        leaf.fillColor = UIColor(hex: "#6FB48D").withAlphaComponent(0.9)
        leaf.strokeColor = .clear
        leaf.position = boomerang.position
        leaf.zPosition = boomerang.zPosition - 1
        effectsLayer.addChild(leaf)
        leaf.run(.sequence([
            .group([
                .moveBy(
                    x: CGFloat.random(in: -10...10),
                    y: CGFloat.random(in: -18 ... -8),
                    duration: 0.34
                ),
                .fadeOut(withDuration: 0.34),
                .scale(to: 0.35, duration: 0.34),
            ]),
            .removeFromParent(),
        ]))

        guard roadBadgeCount >= 45, !settings.reduceMotion else { return }
        let dust = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.5...3.2))
        dust.fillColor = UIColor(hex: "#C76442").withAlphaComponent(0.82)
        dust.strokeColor = .clear
        dust.position = CGPoint(
            x: boomerang.position.x + CGFloat.random(in: -7...7),
            y: boomerang.position.y + CGFloat.random(in: -4...4)
        )
        dust.zPosition = boomerang.zPosition - 2
        effectsLayer.addChild(dust)
        dust.run(.sequence([
            .group([
                .moveBy(x: -8, y: -12, duration: 0.42),
                .fadeOut(withDuration: 0.42),
                .scale(to: 0.2, duration: 0.42),
            ]),
            .removeFromParent(),
        ]))
    }

    private func collideBoomerang(
        from start: CGPoint,
        to end: CGPoint,
        pass: BoomerangPass
    ) {
        for critter in critters where !critter.isResolved {
            guard critter.pendingResolutionThrow == 0 else { continue }
            guard critter.role != .hint, critter.role != .scenery else {
                continue
            }
            guard critter.isHittable(pass: pass) else { continue }
            guard critter.requiredPass == nil
                    || critter.requiredPass == pass
            else {
                continue
            }
            guard isRhythmWindowOpen || critter.role == .protected else {
                continue
            }
            if activeModifiers.contains(.maximumPower),
               throwPower < size.height * 0.50 {
                continue
            }
            if activeModifiers.contains(.directionalShield),
               pass == .outbound,
               armorBreaksRemaining == 0 {
                continue
            }
            let key = "\(critter.critterID):\(pass.rawValue)"
            guard !hitKeys.contains(key) else { continue }
            let target = CGPoint(x: critter.position.x, y: critter.position.y + 17 * abs(critter.yScale))
            let controlBonus = pass == .returning
                ? CGFloat(max(0.72, boomerangStats.returnCurve))
                : 1
            let frenzyWeakpointWindow: CGFloat = frenzyController.isActive
                && (critter.isPrimed
                    || activeModifiers.contains(.apexWeakPoint))
                ? 1.25
                : 1
            let radius = critter.hitRadius
                * min(1.28, controlBonus)
                * frenzyWeakpointWindow
            guard distance(from: target, toSegmentStart: start, end: end) < radius else { continue }
            hitKeys.insert(key)
            if critter.role == .protected {
                handleProtectedContact(critter)
                continue
            }
            handleHit(critter, pass: pass)
        }
    }

    private func handleHit(_ critter: CritterNode, pass: BoomerangPass) {
        guard critter.role == .opponent || critter.role == .mechanism else {
            return
        }
        if critter.role == .mechanism,
           let sequence = critter.mechanismSequence,
           let order = critter.mechanismOrder {
            let wasEffective = handleSequencedMechanism(
                critter,
                sequence: sequence,
                order: order,
                pass: pass
            )
            guard wasEffective else { return }
            registerHit(
                targetID: "\(critter.critterID)",
                pass: pass,
                weakpoint: sequence == .bossPrelude
            )
            critter.reactToHit(intensity: sequence == .bossPrelude ? 1.2 : 1)
            shakeWorld(amount: sequence == .bossPrelude ? 4 : 3)
            burst(at: boomerang.position, large: sequence == .bossPrelude)
            frenzyController.addCharge(sequence == .bossPrelude ? 14 : 9)
            feedback.play(
                sequence == .bossPrelude ? .weakpoint : .hit,
                impact: sequence == .bossPrelude ? .heavy : .medium
            )
            return
        }
        if critter.role == .opponent,
           critter.archetype != .confidenceBoss,
           armorBreaksRemaining > 0,
           (activeModifiers.contains(.rearArmor)
                || activeModifiers.contains(.directionalShield)) {
            armorBreaksRemaining -= 1
            critter.hitPoints = max(1, critter.hitPoints - 1)
            critter.popCompetitionGear(reduceMotion: settings.reduceMotion)
            microPop("破甲", at: critter.position, color: "#D9F0FF")
        }
        let wasEffective: Bool

        switch critter.archetype {
        case .outboundFlipReturn,
             .wakeAndReturn,
             .curlAndUncurl,
             .openJawCounter:
            if critter.hitPoints > 1 {
                if pass == .outbound {
                    partialHit(critter)
                    wasEffective = true
                } else {
                    showToast(
                        critter.archetype.outboundHint,
                        color: "#FFD0B0"
                    )
                    wasEffective = false
                }
            } else if pass == .returning, critter.primedThrow == throwID {
                resolve(critter, pass: pass)
                wasEffective = true
            } else {
                wasEffective = false
            }
        case .muscleGuard:
            if pass == .outbound, !critter.isPrimed {
                if critter.behavior == .flex {
                    primeMuscleWeakBack(critter)
                } else {
                    partialHit(critter)
                }
                wasEffective = true
            } else if pass == .returning, critter.isPrimed, critter.primedThrow == throwID {
                resolve(critter, pass: pass)
                wasEffective = true
            } else {
                showToast("正面全是肌肉", color: "#FFD0B0")
                wasEffective = false
            }
        case .spinRecovery:
            if pass == .returning {
                if critter.hitPoints > 1 {
                    persistentHit(critter, label: "轉速 -1")
                } else {
                    resolve(critter, pass: pass)
                }
                wasEffective = true
            } else {
                showToast("等牠停下再收工", color: "#FFD0B0")
                wasEffective = false
            }
        case .packLeaderFeint, .laneCharge:
            if pass == .returning {
                resolve(critter, pass: pass)
                wasEffective = true
            } else {
                showToast("回程才算", color: "#FFD0B0")
                wasEffective = false
            }
        case .confidenceBoss:
            wasEffective = handleBossHit(critter, pass: pass)
        default:
            resolve(critter, pass: pass)
            wasEffective = true
        }

        guard wasEffective else { return }
        registerHit(
            targetID: "\(critter.critterID)",
            pass: pass,
            weakpoint: critter.isPrimed
                || critter.archetype == .confidenceBoss
                || activeModifiers.contains(.apexWeakPoint)
        )
        if pass == .outbound,
           critter.carriesSouvenir,
           pendingSouvenirID == nil {
            beginSouvenirDrop(from: critter)
        }
        critter.reactToHit(
            intensity: critter.archetype == .confidenceBoss ? 1.4 : 1
        )
        shakeWorld(
            amount: critter.archetype == .confidenceBoss ? 5 : 3
        )
        burst(at: boomerang.position, large: critter.kind == .superMuscle)
        frenzyController.addCharge(
            critter.archetype == .confidenceBoss ? 18 : 11
        )
        feedback.play(
            critter.isPrimed ? .weakpoint : .hit,
            impact: critter.kind == .superMuscle ? .heavy : .medium
        )
    }

    private func handleSequencedMechanism(
        _ critter: CritterNode,
        sequence: MechanismSequenceID,
        order: Int,
        pass: BoomerangPass
    ) -> Bool {
        let pendingCount = critters.filter {
            $0.mechanismSequence == sequence
                && $0.pendingResolutionThrow == throwID
        }.count
        let expected = mechanismCommittedProgress[sequence, default: 0]
            + pendingCount
        guard order == expected else {
            showToast(
                "順序不對・先找 \(expected + 1)",
                priority: 1,
                color: "#FFD0B0"
            )
            return false
        }

        resolve(
            critter,
            pass: pass,
            contributesGoal: sequence != .bossPrelude
        )
        if order == 0,
           sequence == .singleBank || sequence == .fruitBank {
            bankArmedThisThrow = true
            microPop(
                sequence == .fruitBank ? "果實反彈" : "鐵皮反彈",
                at: critter.position,
                color: "#FFE09A"
            )
        }
        if sequence == .bossPrelude, let boss = activeBoss {
            damageBoss(
                boss,
                label: critter.mechanismLabel ?? "機關 -1"
            )
        }
        return true
    }

    private func primeMuscleWeakBack(_ critter: CritterNode) {
        registerScoringTarget(critter)
        critter.isPrimed = true
        critter.primedThrow = throwID
        meaningfulHits += 1
        critter.showPrimed(highContrast: settings.highContrastWeakpoints)
    }

    private func partialHit(_ critter: CritterNode) {
        registerScoringTarget(critter)
        critter.hitPoints = max(1, critter.hitPoints - 1)
        critter.isPrimed = true
        critter.primedThrow = throwID
        meaningfulHits += 1
        critter.showPrimed(highContrast: settings.highContrastWeakpoints)
    }

    private func persistentHit(_ critter: CritterNode, label: String) {
        registerScoringTarget(critter)
        critter.hitPoints = max(1, critter.hitPoints - 1)
        meaningfulHits += 1
        microPop(label, at: critter.position)
    }

    private func resolve(
        _ critter: CritterNode,
        pass: BoomerangPass,
        contributesGoal: Bool = true
    ) {
        registerScoringTarget(critter)
        critter.pendingResolutionThrow = throwID
        meaningfulHits += 1
        if contributesGoal, critter.archetype != .confidenceBoss {
            pendingGoalCount += 1
        }
        if critter.role == .mechanism {
            critter.mechanismHitAnimation(reduceMotion: settings.reduceMotion)
        }
    }

    private func handleBossHit(
        _ boss: CritterNode,
        pass: BoomerangPass
    ) -> Bool {
        guard bossPrerequisitesRemaining == 0 else {
            showToast("先解章節機關", color: "#FFE1B3")
            return false
        }
        if boss.hitPoints >= 4 {
            if pass == .outbound {
                registerScoringTarget(boss)
                boss.isPrimed = true
                boss.primedThrow = throwID
                meaningfulHits += 1
                boss.showPrimed(highContrast: settings.highContrastWeakpoints)
                return true
            } else if boss.isPrimed, boss.primedThrow == throwID {
                registerScoringTarget(boss)
                damageBoss(boss, label: "自信 -1")
                return true
            }
        } else if boss.hitPoints >= 2 {
            if pass == .outbound {
                registerScoringTarget(boss)
                bossCatchPending = true
                meaningfulHits += 1
                showToast("牠回敬一球，滑過去接", priority: 1, color: "#FFC69F")
                return true
            }
        } else if goldenCatch {
            if pass == .outbound {
                registerScoringTarget(boss)
                boss.isPrimed = true
                boss.primedThrow = throwID
                meaningfulHits += 1
                boss.showPrimed(highContrast: settings.highContrastWeakpoints)
                showToast("最後姿勢打開", color: "#FFF09B")
                return true
            } else if boss.isPrimed, boss.primedThrow == throwID {
                registerScoringTarget(boss)
                goldenCatch = false
                damageBoss(boss, label: "自信歸零")
                return true
            }
        } else {
            showToast("先接住一支鏢充能", color: "#FFE1B3")
        }
        return false
    }

    private func registerScoringTarget(_ critter: CritterNode) {
        scoringTargetIDs.insert(critter.critterID)
        throwHitCount = scoringTargetIDs.count
        bestThrow = max(bestThrow, throwHitCount)
    }

    private func damageBoss(_ boss: CritterNode, label: String) {
        boss.hitPoints = max(0, boss.hitPoints - 1)
        boss.isPrimed = false
        boss.primedThrow = 0
        boss.clearPrimed()
        pendingGoalCount += 1
        pendingBossDamage += 1
        meaningfulHits += 1
        boss.updateConfidence()
        boss.popCompetitionGear(reduceMotion: settings.reduceMotion)
        microPop(
            label,
            at: CGPoint(x: boss.position.x, y: boss.position.y + 100),
            color: "#FFE08A"
        )
        if boss.hitPoints <= 0 {
            clearPending = true
        }
    }

    private var comboMultiplier: Double {
        1 + min(2, Double(throwLedger.combo) * 0.1)
    }

    func activateFrenzy() {
        guard frenzyController.activate() else { return }
        nextSpawnAt = clock + 0.1
        showToast("狂鏢啟動！", color: "#FFD46F")
        feedback.play(.frenzy, impact: .heavy)
        for _ in 0..<(settings.reduceMotion ? 8 : 28) {
            let particle = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...6))
            particle.fillColor = [UIColor(hex: "#FFC35F"), UIColor(hex: "#F28B4D")].randomElement() ?? .orange
            particle.strokeColor = .clear
            particle.position = CGPoint(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: size.height * 0.2...size.height * 0.8))
            particle.zPosition = 32
            effectsLayer.addChild(particle)
            particle.run(.sequence([
                .group([
                    .moveBy(x: CGFloat.random(in: 90...230), y: CGFloat.random(in: -40...35), duration: Double.random(in: 0.65...1.2)),
                    .fadeOut(withDuration: Double.random(in: 0.65...1.2))
                ]),
                .removeFromParent()
            ]))
        }
        publishHUD(force: true)
    }

    private func launchBoomerang() {
        guard mode == .aiming || mode == .ready else { return }
        guard endingStarted == nil, clock >= recoveryUntil else { return }

        throwID += 1
        throwCount += 1
        armorBreaksRemaining = max(0, boomerangStats.armorBreaksPerThrow)
        for critter in critters where !critter.isResolved && critter.isPrimed {
            critter.isPrimed = false
            critter.primedThrow = 0
            if critter.archetype.resetsTwoPassSetupOnNewThrow {
                critter.hitPoints = critter.maxHitPoints
            }
            critter.clearPrimed()
        }
        mode = .flying
        isThrowArmed = false
        currentFlightProgress = 0
        throwOrigin = catchController.catcherPosition
        flightStarted = clock
        let baseFlightDuration = min(
            1.12,
            max(0.9, 1.18 - Double(throwPower) * 0.00022)
        )
        let frenzySpeed = frenzyController.isActive ? 1.15 : 1
        flightDuration = baseFlightDuration
            / min(1.55, max(0.72, boomerangStats.flightSpeed * frenzySpeed))
        throwWind = activeModifiers.contains(.sideWind)
            ? CGFloat.random(in: -size.width * 0.13...size.width * 0.13)
            : 0
        bankArmedThisThrow = false
        let movingReturn = activeModifiers.contains(.movingCatchZone)
            || activeModifiers.contains(.movingDeck)
            || activeModifiers.contains(.floatingPlatform)
        returnDrift = movingReturn
            ? sin(clock * 1.7) * size.width * 0.22
            : throwWind * 0.38
        hitKeys.removeAll(keepingCapacity: true)
        scoringTargetIDs.removeAll(keepingCapacity: true)
        throwHitCount = 0
        meaningfulHits = 0
        aimGuide.isHidden = true
        catchRing.isHidden = true
        catchDirectionArrow.isHidden = true
        feedback.haptic(.light)
    }

    private func settleCatch() {
        guard mode == .flying else { return }
        catchAttempts += 1
        let outcome = effectiveCatchOutcome(
            boomerangPosition: boomerang.position
        )
        mode = .ready
        currentFlightProgress = 0
        boomerang.position = catchController.catcherPosition
        catchRing.isHidden = true
        catchDirectionArrow.isHidden = true
        let perfect = outcome == .perfect

        guard outcome != .missed else {
            handleMissedCatch()
            return
        }

        if let boss = activeBoss, bossCatchPending {
            bossCatchPending = false
            damageBoss(boss, label: perfect ? "完美接回敬" : "接住回敬")
            burst(at: boss.position, large: true)
        } else if let boss = activeBoss,
                  boss.hitPoints == 1,
                  !goldenCatch,
                  perfect {
            goldenCatch = true
            boomerang.strokeColor = UIColor(hex: "#FFD45F")
            boomerang.glowWidth = 8
            showToast("金色接鏢充能", color: "#FFF09B")
        }

        let settlement = throwLedger.commitCaughtThrow()
        if case .stunt(.actNineChaptersOneThrow) = run.kind,
           scoringTargetIDs.count >= 8 {
            // The spatial catch is the ninth and final part of this stunt.
            pendingGoalCount = max(pendingGoalCount, 8) + 1
        }
        goalCount = min(effectiveGoal, goalCount + pendingGoalCount)
        pendingGoalCount = 0
        finalizePendingCritters()
        bestCombo = max(bestCombo, settlement.combo)
        metrics.maxCombo = max(metrics.maxCombo, settlement.combo)

        if perfect, meaningfulHits > 0 {
            metrics.perfectCatches += 1
            perfectCatchStreak += 1
            let frenzyExtension = frenzyController.handlePerfectCatch()
            if frenzyExtension > 0,
               activeModifiers.contains(.perfectCatchExtension) {
                microPop(
                    "狂鏢 +0.5 秒",
                    at: catchController.catcherPosition,
                    color: "#FFF09B"
                )
            }
            for critter in critters
                where !critter.isResolved
                    && critter.archetype == .lanternReveal {
                critter.reveal(at: clock)
            }
            feedback.play(.catchPerfect, impact: .rigid)
        } else {
            perfectCatchStreak = 0
            feedback.play(
                perfect ? .catchPerfect : .catchNormal,
                impact: perfect ? .rigid : .soft
            )
        }
        if requiresPerfectCatchStreak {
            goalCount = min(effectiveGoal, perfectCatchStreak)
            if case .stunt(.actFivePerfectCatches) = run.kind,
               (!perfect || meaningfulHits == 0) {
                finishLevel(cleared: false)
                return
            }
        }

        if settlement.committedPoints > 0 {
            bankPop(
                perfect
                    ? "PERFECT +\(settlement.committedPoints)"
                    : "+\(settlement.committedPoints)",
                color: perfect ? "#FFE39A" : "#FFF2CF"
            )
            if perfect, collectedSouvenirs.count >= 3 {
                feedback.play(.souvenir, impact: .rigid)
            }
        }

        commitSouvenirIfEligible()
        let bossDefeated = finalizeCommittedBossDamage()
        pendingBossDamage = 0
        clearPending = goalCount >= effectiveGoal

        if case .stunt = run.kind, clearPending {
            finishLevel(cleared: true)
        } else if isSingleThrowStunt {
            finishLevel(cleared: false)
        } else if run.kind == .bossRush, bossDefeated {
            self.run(.sequence([
                .wait(forDuration: 0.9),
                .run { [weak self] in self?.advanceBossRush() },
            ]))
        } else if clearPending, case .campaign = run.kind {
            endingStarted = clock
        }
    }

    private func effectiveCatchOutcome(
        boomerangPosition: CGPoint
    ) -> CatchOutcome {
        let distance = hypot(
            boomerangPosition.x - catchController.catcherPosition.x,
            boomerangPosition.y - catchController.catcherPosition.y
        )
        let collectionAssist: CGFloat = settings.expandedCatchAssist
            ? 1.35
            : 1
        let normalRadius = CGFloat(boomerangStats.catchRadius)
            * collectionAssist
        let perfectRadius = CatchController.basePerfectRadius
            * CGFloat(boomerangStats.catchRadius / 26)
            * collectionAssist
        if distance <= perfectRadius { return .perfect }
        if distance <= normalRadius { return .caught }
        return .missed
    }

    private var activeBoss: CritterNode? {
        critters.first {
            !$0.isResolved && $0.archetype == .confidenceBoss
        }
    }

    private var bossPrerequisitesRemaining: Int {
        critters.filter {
            !$0.isResolved
                && $0.mechanismSequence == .bossPrelude
                && $0.pendingResolutionThrow == 0
        }.count
    }

    private var isSingleThrowStunt: Bool {
        switch run.kind {
        case .stunt(.redCentreStarlightCatch),
             .stunt(.actFivePerfectCatches):
            false
        case .stunt:
            true
        default:
            false
        }
    }

    private var requiresPerfectCatchStreak: Bool {
        switch run.kind {
        case .stunt(.redCentreStarlightCatch),
             .stunt(.actFivePerfectCatches):
            true
        default:
            false
        }
    }

    private var isRhythmWindowOpen: Bool {
        if case .stunt = run.kind {
            // Stunts compress the chapter idea into one solvable flight; their
            // ordered targets carry the timing test without a second random
            // global beat gate making the route impossible.
            return true
        }
        guard activeModifiers.contains(.rhythmWindow)
            || activeModifiers.contains(.rainRhythm)
        else {
            return true
        }
        return clock.truncatingRemainder(dividingBy: 1.2) < 0.42
    }

    private func registerHit(
        targetID: String,
        pass: BoomerangPass,
        weakpoint: Bool
    ) {
        let kind: ThrowHitKind
        if weakpoint {
            kind = .weakpoint
            metrics.weakpointHits += 1
        } else if pass == .returning {
            kind = .returning
        } else {
            kind = .outbound
        }
        if pass == .returning {
            metrics.returnHits += 1
        } else {
            metrics.outboundHits += 1
        }

        let award = throwLedger.recordHit(
            targetID: targetID,
            kind: kind
        )
        let comboBonusUnits = min(2, throwLedger.combo / 3)
        for _ in 0..<comboBonusUnits {
            _ = throwLedger.recordHit(targetID: "", kind: kind)
        }
        if weakpoint, activeBoss != nil {
            let phaseScoreUnits = max(2, level.chapterIndex + 1)
            for _ in 0..<phaseScoreUnits {
                _ = throwLedger.recordHit(
                    targetID: "",
                    kind: .weakpoint
                )
            }
        }
        if frenzyController.isActive {
            _ = throwLedger.recordHit(targetID: "", kind: kind)
            if award.distinctTargetBonus > 0 {
                _ = throwLedger.recordHit(targetID: "", kind: .outbound)
            }
        }
        throwHitCount = throwLedger.distinctTargetCount
        bestThrow = max(bestThrow, throwHitCount)
    }

    private func handleProtectedContact(_ critter: CritterNode) {
        metrics.protectedHits += 1
        _ = throwLedger.discardMissedThrow()
        pendingGoalCount = 0
        rollbackPendingBossDamage()
        rollbackPendingCritters()
        bankArmedThisThrow = false
        critter.safeDodge(reduceMotion: settings.reduceMotion)
        showToast(
            "保護動物安全閃過・連段中斷",
            priority: 2,
            color: "#9FE5C3"
        )
        feedback.play(.miss, impact: .soft)
        if case .stunt = run.kind {
            finishLevel(cleared: false)
        }
    }

    private func handleMissedCatch() {
        let settlement = throwLedger.discardMissedThrow()
        metrics.missedCatches += 1
        missCount += 1
        pendingGoalCount = 0
        clearPending = false
        rollbackPendingBossDamage()
        rollbackPendingCritters()
        frenzyController.handleMissedCatch()
        bossCatchPending = false
        goldenCatch = false
        recoveryUntil = clock + 0.85
        discardPendingSouvenir()
        if settings.slowMotionMissReplay, !settings.reduceMotion {
            worldNode.speed = 0.35
            run(.sequence([
                .wait(forDuration: 0.24),
                .run { [weak self] in
                    self?.worldNode.speed = 1
                },
            ]))
        }
        showToast(
            settlement.discardedPoints > 0
                ? "漏接・本鏢 \(settlement.discardedPoints) 分作廢"
                : "漏接・這鏢空手回來",
            priority: 2,
            color: "#FFC1A1"
        )
        feedback.play(.miss, impact: .soft)

        if case .stunt = run.kind {
            finishLevel(cleared: false)
        } else if let missLimit, missCount >= missLimit {
            finishLevel(cleared: false)
        }
    }

    @discardableResult
    private func finalizeCommittedBossDamage() -> Bool {
        guard
            pendingBossDamage > 0,
            let boss = activeBoss,
            boss.hitPoints <= 0
        else {
            return false
        }
        boss.isResolved = true
        boss.deflateAndSalute(reduceMotion: settings.reduceMotion)
        return true
    }

    private func rollbackPendingBossDamage() {
        guard pendingBossDamage > 0, let boss = activeBoss else {
            pendingBossDamage = 0
            return
        }
        boss.hitPoints = min(
            boss.maxHitPoints,
            boss.hitPoints + pendingBossDamage
        )
        boss.isResolved = false
        boss.updateConfidence()
        pendingBossDamage = 0
    }

    private func finalizePendingCritters() {
        for critter in critters
            where critter.pendingResolutionThrow == throwID {
            if let sequence = critter.mechanismSequence {
                mechanismCommittedProgress[sequence, default: 0] += 1
            }
            critter.pendingResolutionThrow = 0
            critter.isResolved = true
            if critter.role == .mechanism {
                critter.run(.sequence([
                    .fadeOut(withDuration: 0.3),
                    .removeFromParent(),
                ]))
            } else {
                critter.resolveAnimation(reduceMotion: settings.reduceMotion)
            }
        }
        nextSpawnAt = max(nextSpawnAt, clock + 0.38)
    }

    private func rollbackPendingCritters() {
        for critter in critters
            where critter.pendingResolutionThrow == throwID {
            critter.pendingResolutionThrow = 0
            critter.isResolved = false
            critter.hitPoints = critter.maxHitPoints
            critter.isPrimed = false
            critter.primedThrow = 0
            critter.clearPrimed()
        }
    }

    private var currentSouvenirDefinition: RooBallsSouvenirDefinition? {
        guard case .campaign = run.kind else { return nil }
        return RooBallsCollection.souvenir(forLevelID: level.id)
    }

    private var canSpawnSouvenirCarrier: Bool {
        guard
            level.souvenirSlot != nil,
            let souvenir = currentSouvenirDefinition
        else {
            return false
        }
        return !collectedSouvenirs.contains(souvenir.id)
            && !metrics.collectedCollectibleIDs.contains(souvenir.id.rawValue)
            && pendingSouvenirID == nil
    }

    private func beginSouvenirDrop(from critter: CritterNode) {
        guard
            canSpawnSouvenirCarrier,
            let souvenir = currentSouvenirDefinition
        else {
            return
        }
        critter.openSouvenirBuckle(reduceMotion: settings.reduceMotion)
        pendingSouvenirID = souvenir.id
        souvenirAwaitingReturn = true
        souvenirCapturedThisThrow = false
        souvenirDropEmitted = true
        activeSouvenirNode = emitRooBallsSouvenir(from: critter.position)
    }

    private func collideSouvenir(from start: CGPoint, to end: CGPoint) {
        guard
            souvenirAwaitingReturn,
            !souvenirCapturedThisThrow,
            let node = activeSouvenirNode,
            node.parent != nil,
            distance(
                from: node.position,
                toSegmentStart: start,
                end: end
            ) <= 46
        else {
            return
        }
        souvenirCapturedThisThrow = true
        souvenirAwaitingReturn = false
        node.removeAllActions()
        node.run(.sequence([
            .group([
                .move(to: boomerang.position, duration: 0.12),
                .scale(to: 0.55, duration: 0.12),
            ]),
            .run { [weak self, weak node] in
                guard let self, let node else { return }
                node.removeFromParent()
                node.position = CGPoint(x: 0, y: -18)
                node.setScale(0.45)
                self.boomerang.addChild(node)
            },
        ]))
        showToast("勾到開瓶器・接住才算", color: "#FFE08A")
    }

    private func commitSouvenirIfEligible() {
        guard
            case .campaign = run.kind,
            souvenirCapturedThisThrow,
            let id = pendingSouvenirID,
            !collectedSouvenirs.contains(id)
        else {
            discardPendingSouvenir()
            return
        }
        metrics.collectedCollectibleIDs.insert(id.rawValue)
        souvenirFound = true
        pendingSouvenirID = nil
        souvenirCapturedThisThrow = false
        souvenirAwaitingReturn = false
        activeSouvenirNode?.removeFromParent()
        activeSouvenirNode = nil
        showToast(
            "正宗澳洲紀念品到手！",
            priority: 1,
            color: "#FFF09B",
            duration: 1.4
        )
        feedback.play(.souvenir, impact: .rigid)
    }

    private func discardPendingSouvenir() {
        activeSouvenirNode?.removeFromParent()
        activeSouvenirNode = nil
        boomerang.children
            .filter { $0.name == "rooBallsSouvenir" }
            .forEach { $0.removeFromParent() }
        pendingSouvenirID = nil
        souvenirCapturedThisThrow = false
        souvenirAwaitingReturn = false
        souvenirDropEmitted = false
    }

    private func finishLevel(cleared: Bool) {
        guard !hasFinished else { return }
        hasFinished = true
        feedback.stopMusic()
        isPaused = true
        let finalScore = throwLedger.bankedScore
        metrics.catchRate = catchAttempts > 0
            ? Double(catchAttempts - metrics.missedCatches)
                / Double(catchAttempts)
            : 0
        metrics.maxCombo = max(metrics.maxCombo, bestCombo)
        let stars = level.stars(score: finalScore, cleared: cleared)
        let result = GameResult(
            levelID: level.id,
            score: finalScore,
            stars: stars,
            isCleared: cleared,
            bestCombo: bestCombo,
            bestThrow: bestThrow,
            goalCount: goalCount,
            metrics: metrics
        )
        gameDelegate?.gameScene(self, didFinish: result)
    }

    private func publishHUD(force: Bool = false) {
        guard force || clock - lastHUDUpdate >= 0.08 else { return }
        lastHUDUpdate = clock
        let remaining = runDuration.map {
            max(0, Int(ceil($0 - elapsed)))
        } ?? max(0, 9 - bossRushIndex)
        gameDelegate?.gameScene(
            self,
            didUpdate: GameHUDSnapshot(
                score: throwLedger.bankedScore,
                remaining: remaining,
                goalCount: goalCount,
                goal: effectiveGoal,
                catcherX: catchController.catcherPosition.x,
                comboMultiplier: comboMultiplier,
                fever: frenzyController.isActive
                    ? 100
                    : frenzyController.charge,
                isUrgent: runDuration != nil && remaining <= 10,
                souvenirFound: souvenirFound,
                frenzyReady: frenzyController.isArmed,
                frenzyActive: frenzyController.isActive
            )
        )
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !hasFinished else { return }
        let location = touch.location(in: self)
        if catchController.moveHorizontally(toward: location) {
            isDraggingCatcher = true
            updateCatcherPresentation()
            return
        }
        guard mode == .ready, endingStarted == nil, clock >= recoveryUntil else { return }
        aimStart = location
        aimPoint = aimStart
        aimStartedAt = clock
        isThrowArmed = false
        mode = .aiming
        aimGuide.isHidden = false
        updateAimGuide()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        if isDraggingCatcher {
            if mode == .ready,
               endingStarted == nil,
               clock >= recoveryUntil,
               location.y > catchController.movementBand.maxY + 20 {
                isDraggingCatcher = false
                aimStart = catchController.catcherPosition
                aimPoint = location
                aimStartedAt = clock
                mode = .aiming
                aimGuide.isHidden = false
                updateAimGuide()
            } else {
                _ = catchController.moveHorizontally(toward: location)
                updateCatcherPresentation()
            }
            return
        }
        guard mode == .aiming else { return }
        aimPoint = location
        updateAimGuide()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isDraggingCatcher {
            isDraggingCatcher = false
            return
        }
        guard mode == .aiming, let touch = touches.first else { return }
        aimPoint = touch.location(in: self)
        let dx = aimPoint.x - aimStart.x
        let dy = aimPoint.y - aimStart.y
        let distance = hypot(dx, dy)
        if distance >= 44, dy >= 20 {
            updateThrowParameters(dx: dx, dy: dy, distance: distance)
            launchBoomerang()
        } else {
            mode = .ready
            isThrowArmed = false
            aimGuide.isHidden = true
            showToast("往上拖遠一點，再放手", color: "#FFF0C9")
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        isDraggingCatcher = false
        if mode == .aiming {
            mode = .ready
            isThrowArmed = false
            aimGuide.isHidden = true
        }
    }

    private func updateThrowParameters(dx: CGFloat, dy: CGFloat, distance: CGFloat) {
        let range = CGFloat(min(1.2, max(0.78, boomerangStats.range)))
        throwPower = min(
            size.height * 0.62 * range,
            max(size.height * 0.26, (dy * 1.25 + distance * 0.22) * range)
        )
        throwSide = min(size.width * 0.42, max(-size.width * 0.42, dx * 2.15))
        if abs(dx) < 16 {
            throwCurve = 0
        } else {
            let sign: CGFloat = dx >= 0 ? 1 : -1
            throwCurve = sign * CGFloat(boomerangStats.returnCurve) * min(
                size.width * 0.17,
                max(
                    size.width * 0.055,
                    abs(dx) * 0.42 + size.width * 0.055
                )
            )
        }
    }

    private func updateAimGuide() {
        let dx = aimPoint.x - aimStart.x
        let dy = max(0, aimPoint.y - aimStart.y)
        let distance = hypot(dx, aimPoint.y - aimStart.y)
        let armed = distance >= 44 && dy >= 20
        if armed && !isThrowArmed {
            isThrowArmed = true
            feedback.play(.aimArmed, impact: .light)
        } else if !armed {
            isThrowArmed = false
        }
        aimGuide.strokeColor = armed
            ? UIColor(hex: level.palette.accent)
            : UIColor.white.withAlphaComponent(0.42)
        updateThrowParameters(dx: dx, dy: dy, distance: distance)
        throwOrigin = catchController.catcherPosition
        let trajectory = (0...36).map {
            boomerangPosition(progress: Double($0) / 36)
        }
        let preview = TrajectoryPreviewPolicy.preview(of: trajectory)
        let path = CGMutablePath()
        for (index, point) in preview.enumerated() {
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        aimGuide.path = path
        if activeModifiers.contains(.memoryPreview),
           clock - aimStartedAt > 0.4 {
            aimGuide.alpha = 0.08
        } else if activeModifiers.contains(.fogSilhouette) {
            aimGuide.alpha = 0.42
        } else if activeModifiers.contains(.routeGuidance) {
            aimGuide.alpha = 1
            aimGuide.glowWidth = 7
        } else {
            aimGuide.alpha = 1
            aimGuide.glowWidth = 2
        }
    }

    private func burst(at point: CGPoint, large: Bool) {
        let palette = ["#FFD36E", "#FFF2BD", "#E87445", "#7DC0A4"]
        let baseCount = large ? 24 : 14
        for index in 0..<(settings.reduceMotion ? max(6, baseCount / 3) : baseCount) {
            let radius = CGFloat.random(in: 2...(large ? 7 : 5))
            let node: SKShapeNode
            if collectedSouvenirs.count >= 9, index.isMultiple(of: 4) {
                node = SKShapeNode(circleOfRadius: radius * 1.5)
                node.fillColor = UIColor(hex: "#D6A83D")
                node.strokeColor = UIColor(hex: "#FFF0A8")
                node.lineWidth = 1.5
            } else if index.isMultiple(of: 3) {
                node = SKShapeNode(path: starPath(radius: radius * 1.7))
                node.fillColor = UIColor(hex: palette.randomElement() ?? "#FFD36E")
                node.strokeColor = .clear
            } else {
                node = SKShapeNode(circleOfRadius: radius)
                node.fillColor = UIColor(hex: palette.randomElement() ?? "#FFD36E")
                node.strokeColor = .clear
            }
            node.position = point
            node.zPosition = 38
            effectsLayer.addChild(node)
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 45...(large ? 250 : 180))
            let vector = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            node.run(.sequence([
                .group([
                    .moveBy(x: vector.dx * 0.55, y: vector.dy * 0.55, duration: 0.55),
                    .rotate(
                        byAngle: settings.reduceMotion
                            ? 0
                            : CGFloat.random(in: -3...3),
                        duration: 0.55
                    ),
                    .fadeOut(withDuration: 0.55)
                ]),
                .removeFromParent()
            ]))
        }
    }

    @discardableResult
    private func emitRooBallsSouvenir(from source: CGPoint) -> SKNode {
        let souvenir = SKNode()
        souvenir.name = "rooBallsSouvenir"
        souvenir.position = CGPoint(x: source.x + 28, y: source.y + 18)
        souvenir.zPosition = 48

        let pouch = SKShapeNode(
            rectOf: CGSize(width: 29, height: 36),
            cornerRadius: 13
        )
        pouch.fillColor = UIColor(hex: "#D79B32")
        pouch.strokeColor = UIColor(hex: "#FFE18A")
        pouch.lineWidth = 2
        souvenir.addChild(pouch)

        let opener = SKShapeNode(circleOfRadius: 7)
        opener.fillColor = .clear
        opener.strokeColor = UIColor(hex: "#E7E6E2")
        opener.lineWidth = 3
        opener.position = CGPoint(x: 0, y: 23)
        souvenir.addChild(opener)

        let tag = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        tag.text = "AU"
        tag.fontSize = 7
        tag.fontColor = UIColor(hex: "#2B2230")
        tag.position = CGPoint(x: 12, y: -1)
        tag.zRotation = -0.12
        souvenir.addChild(tag)

        effectsLayer.addChild(souvenir)
        souvenir.setScale(0.2)
        souvenir.run(.sequence([
            .group([
                .scale(to: 1.05, duration: 0.14),
                .moveBy(x: 8, y: 35, duration: 0.14),
                .rotate(byAngle: 0.18, duration: 0.14),
            ]),
            .group([
                .moveBy(x: 8, y: -17, duration: 0.12),
                .scale(to: 0.92, duration: 0.12),
            ]),
            .repeatForever(.sequence([
                .moveBy(x: 0, y: 3, duration: 0.28),
                .moveBy(x: 0, y: -3, duration: 0.28),
            ])),
        ]))
        feedback.play(.souvenir, impact: .rigid)
        return souvenir
    }

    private func shakeWorld(amount: CGFloat) {
        guard !settings.reduceMotion else { return }
        worldNode.removeAction(forKey: "hitShake")
        worldNode.position = .zero
        worldNode.run(
            .sequence([
                .moveBy(x: amount, y: -amount * 0.45, duration: 0.025),
                .moveBy(x: -amount * 1.7, y: amount * 0.8, duration: 0.035),
                .move(to: .zero, duration: 0.045),
            ]),
            withKey: "hitShake"
        )
    }

    /// Single semantic toast at a fixed position. At most one is visible;
    /// identical text extends the current toast, and lower-priority messages
    /// never replace a live higher-priority one.
    private func showToast(
        _ text: String,
        priority: Int = 0,
        color: String = "#FFF6E0",
        duration: TimeInterval = 1.1
    ) {
        let isActive = clock < toastExpiresAt && toastContainer.alpha > 0.01
        if isActive {
            if text == toastText {
                toastExpiresAt = clock + duration
                return
            }
            guard priority >= toastPriority else { return }
        }
        toastText = text
        toastPriority = priority
        toastExpiresAt = clock + duration

        toastLabel.text = text
        toastLabel.fontColor = UIColor(hex: color)
        toastLabel.fontSize = 15
        while toastLabel.frame.width > size.width - 76, toastLabel.fontSize > 11 {
            toastLabel.fontSize -= 1
        }
        let width = toastLabel.frame.width + 38
        let height: CGFloat = 38
        toastBackground.path = CGPath(
            roundedRect: CGRect(
                x: -width / 2,
                y: -height / 2,
                width: width,
                height: height
            ),
            cornerWidth: height / 2,
            cornerHeight: height / 2,
            transform: nil
        )
        toastContainer.position = CGPoint(
            x: size.width * 0.5,
            // A dedicated rail below the compact HUD stays clear of the
            // target band (roughly 30–65%) and the bottom catch controls.
            y: size.height * 0.82
        )
        toastContainer.removeAllActions()
        toastContainer.run(.fadeIn(withDuration: 0.12), withKey: "toastFade")
    }

    private func updateToast() {
        guard
            toastContainer.alpha > 0.9,
            clock >= toastExpiresAt,
            toastContainer.action(forKey: "toastFade") == nil
        else {
            return
        }
        toastContainer.run(
            .fadeOut(withDuration: 0.18),
            withKey: "toastFade"
        )
    }

    /// Tiny per-target feedback next to the point of impact. Clamped to the
    /// visible playfield above the catch band, capped at three at once.
    private func microPop(
        _ text: String,
        at point: CGPoint,
        color: String = "#FFE39A"
    ) {
        guard activeMicroPops < 3 else { return }
        activeMicroPops += 1
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 13
        label.fontColor = UIColor(hex: color)
        let horizontalInset: CGFloat = 12
        let availableWidth = max(1, size.width - horizontalInset * 2)
        while label.frame.width > availableWidth, label.fontSize > 9 {
            label.fontSize -= 1
        }
        let halfLabelWidth = min(
            availableWidth / 2,
            label.frame.width / 2
        )
        let minimumCenterX = horizontalInset + halfLabelWidth
        let maximumCenterX = size.width - horizontalInset - halfLabelWidth
        let clampedCenterX = maximumCenterX >= minimumCenterX
            ? min(maximumCenterX, max(minimumCenterX, point.x))
            : size.width * 0.5
        label.position = CGPoint(
            x: clampedCenterX,
            y: min(size.height - 120, max(size.height * 0.26, point.y + 42))
        )
        label.zPosition = 45
        effectsLayer.addChild(label)
        let rise: CGFloat = settings.reduceMotion ? 0 : 20
        label.run(.sequence([
            .group([
                .moveBy(x: 0, y: rise, duration: 0.5),
                .sequence([
                    .wait(forDuration: 0.28),
                    .fadeOut(withDuration: 0.22),
                ]),
            ]),
            .run { [weak self] in
                self?.activeMicroPops -= 1
            },
            .removeFromParent(),
        ]))
    }

    /// One summary per throw, anchored above Bonzo. Reuses a single node so a
    /// new settlement always replaces the previous one.
    private func bankPop(_ text: String, color: String) {
        bankPopLabel.removeAllActions()
        bankPopLabel.text = text
        bankPopLabel.fontColor = UIColor(hex: color)
        bankPopLabel.fontSize = 17
        let horizontalInset: CGFloat = 12
        let availableWidth = max(1, size.width - horizontalInset * 2)
        while bankPopLabel.frame.width > availableWidth,
              bankPopLabel.fontSize > 12 {
            bankPopLabel.fontSize -= 1
        }
        let halfLabelWidth = min(
            availableWidth / 2,
            bankPopLabel.frame.width / 2
        )
        let minimumCenterX = horizontalInset + halfLabelWidth
        let maximumCenterX = size.width - horizontalInset - halfLabelWidth
        let clampedCenterX = maximumCenterX >= minimumCenterX
            ? min(
                maximumCenterX,
                max(minimumCenterX, catchController.catcherPosition.x)
            )
            : size.width * 0.5
        bankPopLabel.alpha = 1
        bankPopLabel.position = CGPoint(
            x: clampedCenterX,
            y: catchController.catcherPosition.y + 66
        )
        let rise: CGFloat = settings.reduceMotion ? 0 : 26
        bankPopLabel.run(.sequence([
            .group([
                .moveBy(x: 0, y: rise, duration: 0.7),
                .sequence([
                    .wait(forDuration: 0.42),
                    .fadeOut(withDuration: 0.28),
                ]),
            ]),
        ]))
    }

    /// Points a small chevron from Bonzo toward where the boomerang will
    /// land, so the catch read works without any text.
    private func updateCatchDirectionArrow() {
        let catcher = catchController.catcherPosition
        let finalLanding = boomerangPosition(progress: 1)
        let offset = finalLanding.x - catcher.x
        guard abs(offset) > 64 else {
            catchDirectionArrow.isHidden = true
            return
        }
        catchDirectionArrow.isHidden = false
        catchDirectionArrow.xScale = offset > 0 ? 1 : -1
        let proposedX = catcher.x + (offset > 0 ? 52 : -52)
        catchDirectionArrow.position = CGPoint(
            x: min(size.width - 18, max(18, proposedX)),
            y: catcher.y
        )
    }

    private func distance(
        from point: CGPoint,
        toSegmentStart start: CGPoint,
        end: CGPoint
    ) -> CGFloat {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return hypot(point.x - start.x, point.y - start.y) }
        let projection = min(1, max(0, ((point.x - start.x) * dx + (point.y - start.y) * dy) / lengthSquared))
        let projected = CGPoint(x: start.x + projection * dx, y: start.y + projection * dy)
        return hypot(point.x - projected.x, point.y - projected.y)
    }

    private func starPath(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for point in 0..<10 {
            let r = point.isMultiple(of: 2) ? radius : radius * 0.42
            let angle = -.pi / 2 + CGFloat(point) * .pi / 5
            let coordinate = CGPoint(x: cos(angle) * r, y: sin(angle) * r)
            if point == 0 {
                path.move(to: coordinate)
            } else {
                path.addLine(to: coordinate)
            }
        }
        path.closeSubpath()
        return path
    }
}

private final class CritterNode: SKNode {
    enum Behavior {
        case idle
        case telegraph
        case sprint
        case landing
        case flex
    }

    let critterID: Int
    let species: AustralianSpecies
    let role: SpeciesRole
    let kind: CritterKind
    let animal: AustralianAnimal
    let archetype: GameplayArchetype
    let carriesSouvenir: Bool
    let mechanismSequence: MechanismSequenceID?
    let mechanismOrder: Int?
    let requiredPass: BoomerangPass?
    let mechanismLabel: String?
    let maxHitPoints: Int
    var hitPoints: Int
    var baseY: CGFloat = 0
    var direction: CGFloat = 1 {
        didSet { compensateTextMirroring() }
    }
    var moveSpeed: CGFloat
    var behavior: Behavior = .idle
    var behaviorStarted: TimeInterval = 0
    var isPrimed = false
    var primedThrow = 0
    var isResolved = false
    var pendingResolutionThrow = 0

    private let body = SKNode()
    private let statusLayer = SKNode()
    private var confidenceNodes: [SKShapeNode] = []
    private var primedRing: SKShapeNode?
    private var competitionGear: [SKNode] = []
    private weak var souvenirBuckle: SKNode?
    private var mirroredTextNodes: [SKLabelNode] = []

    /// Text nodes are children of a node whose xScale flips with movement
    /// direction; without a counter-flip, glyphs render mirrored.
    private func registerTextNode(_ label: SKLabelNode) {
        mirroredTextNodes.append(label)
        compensateTextMirroring()
    }

    private func compensateTextMirroring() {
        let flip: CGFloat = direction < 0 ? -1 : 1
        for label in mirroredTextNodes {
            label.xScale = flip
        }
    }

    init(
        id: Int,
        species: AustralianSpecies,
        role: SpeciesRole,
        kind: CritterKind,
        animal: AustralianAnimal,
        archetype: GameplayArchetype,
        carriesSouvenir: Bool,
        mechanismSequence: MechanismSequenceID?,
        mechanismOrder: Int?,
        requiredPass: BoomerangPass?,
        mechanismLabel: String?
    ) {
        critterID = id
        self.species = species
        self.role = role
        self.kind = kind
        self.animal = animal
        self.archetype = archetype
        self.carriesSouvenir = carriesSouvenir
        self.mechanismSequence = mechanismSequence
        self.mechanismOrder = mechanismOrder
        self.requiredPass = requiredPass
        self.mechanismLabel = mechanismLabel
        maxHitPoints = archetype.rules.hitsToComplete
        hitPoints = archetype.rules.hitsToComplete
        switch archetype.rules.targetMotion {
        case .crossingSprint:
            moveSpeed = CGFloat.random(in: 72...94)
        case .burrowLanding, .perchAndDive, .laneCharge, .spinRush:
            moveSpeed = CGFloat.random(in: 52...74)
        case .packFeint, .rollAndPause:
            moveSpeed = CGFloat.random(in: 38...58)
        default:
            moveSpeed = CGFloat.random(in: 11...25)
        }
        super.init()
        buildArt()
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    var hitRadius: CGFloat {
        role == .mechanism ? 44 : animal.hitRadius
    }

    func beginBehavior(at clock: TimeInterval) {
        behaviorStarted = clock
        switch archetype.rules.targetMotion {
        case .burrowLanding,
             .waterSurface,
             .packFeint,
             .rollAndPause,
             .perchAndDive,
             .laneCharge,
             .waterAmbush,
             .nocturnalPeek:
            behavior = .telegraph
            body.alpha = archetype == .lanternReveal ? 0.08 : 0.22
        case .crossingSprint, .spinRush:
            behavior = .sprint
        case .flexGuard, .bossArena:
            behavior = .flex
        default:
            behavior = .idle
        }
    }

    func updateBehavior(clock: TimeInterval, delta: TimeInterval, sceneWidth: CGFloat) {
        let age = clock - behaviorStarted
        let telegraph = archetype.rules.telegraphDuration
        switch archetype.rules.targetMotion {
        case .burrowLanding:
            if behavior == .telegraph, age >= telegraph {
                behavior = .sprint
                behaviorStarted = clock
                body.alpha = 1
            } else if behavior == .sprint {
                position.x += direction * moveSpeed * 3.2 * delta
                if age >= 0.9 {
                    behavior = .landing
                    behaviorStarted = clock
                    run(.sequence([
                        .scaleY(to: animal.baseScale * 0.86, duration: 0.08),
                        .scaleY(to: animal.baseScale, duration: 0.12),
                    ]))
                }
            } else if behavior == .landing, age >= 0.24 {
                behavior = .telegraph
                behaviorStarted = clock
                direction *= -1
                xScale = direction * animal.baseScale
                body.alpha = 0.18
            }
        case .waterSurface, .waterAmbush:
            if behavior == .telegraph, age >= telegraph {
                behavior = .landing
                behaviorStarted = clock
                body.alpha = 1
                body.run(.moveBy(x: 0, y: 12, duration: 0.16))
            } else if behavior == .landing, age >= 0.72 {
                behavior = .telegraph
                behaviorStarted = clock
                body.alpha = 0.18
                body.run(.moveBy(x: 0, y: -12, duration: 0.16))
            }
        case .crossingSprint:
            behavior = .sprint
            position.x += direction * moveSpeed * 2.7 * delta
        case .packFeint, .rollAndPause, .perchAndDive, .laneCharge:
            if behavior == .telegraph, age >= telegraph {
                behavior = .sprint
                behaviorStarted = clock
                body.alpha = 1
            } else if behavior == .sprint {
                position.x += direction * moveSpeed
                    * (archetype == .laneCharge ? 3.5 : 2.4)
                    * delta
                if age >= 0.62 {
                    behavior = .landing
                    behaviorStarted = clock
                }
            } else if behavior == .landing, age >= 0.42 {
                behavior = .telegraph
                behaviorStarted = clock
                direction *= -1
                xScale = direction * animal.baseScale
                body.alpha = 0.22
            }
        case .spinRush:
            if behavior == .sprint {
                position.x += direction * moveSpeed * 2.3 * delta
                body.zRotation += direction * delta * 9
                if age >= 0.72 {
                    behavior = .landing
                    behaviorStarted = clock
                    body.run(.rotate(toAngle: 0, duration: 0.14))
                }
            } else if behavior == .landing, age >= 0.54 {
                behavior = .sprint
                behaviorStarted = clock
                direction *= -1
                xScale = direction * animal.baseScale
            }
        case .nocturnalPeek:
            if behavior == .landing, age >= 1.15 {
                behavior = .telegraph
                behaviorStarted = clock
                body.alpha = 0.08
            }
        case .flexGuard:
            if behavior == .flex, age >= 0.65 {
                behavior = .idle
                behaviorStarted = clock
                body.run(.scale(to: 0.97, duration: 0.12))
            } else if behavior == .idle, age >= 0.72 {
                behavior = .flex
                behaviorStarted = clock
                body.run(.scale(to: 1.04, duration: 0.12))
            }
        case .bossArena:
            behavior = .flex
        default:
            if !isPrimed {
                position.x += direction * moveSpeed * delta
            }
        }

        let margin = min(sceneWidth * 0.28, 62 * abs(xScale))
        if position.x < margin || position.x > sceneWidth - margin {
            direction *= -1
            xScale = direction * animal.baseScale
            position.x = min(sceneWidth - margin, max(margin, position.x))
            if behavior != .sprint {
                behaviorStarted = clock
            }
        }
        if isPrimed {
            position.y = baseY
        } else {
            position.y = baseY
                + sin(clock * 2.5 + Double(critterID)) * 4 * abs(yScale)
        }
    }

    func reveal(at clock: TimeInterval) {
        guard archetype == .lanternReveal else { return }
        behavior = .landing
        behaviorStarted = clock
        body.alpha = 1
        body.run(.sequence([
            .scale(to: 1.12, duration: 0.12),
            .scale(to: 1, duration: 0.16),
        ]))
    }

    func isHittable(pass: BoomerangPass) -> Bool {
        switch archetype.rules.targetMotion {
        case .burrowLanding,
             .waterSurface,
             .spinRush,
             .laneCharge,
             .nocturnalPeek:
            behavior == .landing
        case .perchAndDive:
            behavior == .sprint || behavior == .landing
        case .crossingSprint:
            behavior == .sprint
        case .waterAmbush:
            behavior == .landing || isPrimed
        default:
            true
        }
    }

    func showPrimed(highContrast: Bool = false) {
        clearPrimed()
        let ring = SKShapeNode(
            circleOfRadius: archetype == .confidenceBoss ? 52 : 42
        )
        ring.strokeColor = UIColor(
            hex: highContrast ? "#00F5FF" : "#FFD778"
        )
        ring.lineWidth = highContrast ? 6 : 3
        ring.glowWidth = highContrast ? 10 : 4
        ring.zPosition = 20
        statusLayer.addChild(ring)
        ring.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.35, duration: 0.28),
            .fadeAlpha(to: 1, duration: 0.28)
        ])))
        primedRing = ring
        switch archetype {
        case .outboundFlipReturn:
            body.run(
                .rotate(
                    toAngle: .pi,
                    duration: 0.16,
                    shortestUnitArc: true
                ),
                withKey: "primedPose"
            )
        case .curlAndUncurl:
            body.run(
                .scaleY(to: 0.68, duration: 0.14),
                withKey: "primedPose"
            )
        case .wakeAndReturn:
            body.run(
                .sequence([
                    .moveBy(x: 0, y: 16, duration: 0.12),
                    .moveBy(x: 0, y: -8, duration: 0.12),
                ]),
                withKey: "primedPose"
            )
        case .openJawCounter:
            body.run(
                .rotate(
                    toAngle: -0.12,
                    duration: 0.12,
                    shortestUnitArc: true
                ),
                withKey: "primedPose"
            )
        default:
            break
        }
    }

    func clearPrimed() {
        primedRing?.removeFromParent()
        primedRing = nil
        switch archetype {
        case .outboundFlipReturn, .openJawCounter:
            body.removeAction(forKey: "primedPose")
            body.run(
                .rotate(
                    toAngle: 0,
                    duration: 0.12,
                    shortestUnitArc: true
                ),
                withKey: "primedPose"
            )
        case .curlAndUncurl:
            body.removeAction(forKey: "primedPose")
            body.run(.scaleY(to: 1, duration: 0.12), withKey: "primedPose")
        default:
            break
        }
    }

    func updateConfidence() {
        guard archetype == .confidenceBoss else { return }
        for (index, pip) in confidenceNodes.enumerated() {
            pip.fillColor = index < hitPoints
                ? UIColor(hex: "#FFD36E")
                : UIColor.white.withAlphaComponent(0.16)
        }
    }

    func reactToHit(intensity: CGFloat) {
        body.removeAction(forKey: "hitReaction")
        let recoil = min(1.5, max(0.8, intensity))
        body.run(
            .sequence([
                .group([
                    .scaleX(to: 1.08, duration: 0.035),
                    .scaleY(to: 0.88, duration: 0.035),
                    .moveBy(
                        x: -direction * 7 * recoil,
                        y: 3 * recoil,
                        duration: 0.035
                    ),
                ]),
                .group([
                    .scale(to: 1, duration: 0.10),
                    .moveBy(
                        x: direction * 7 * recoil,
                        y: -3 * recoil,
                        duration: 0.10
                    ),
                ]),
            ]),
            withKey: "hitReaction"
        )
    }

    func resolveAnimation(reduceMotion: Bool = false) {
        clearPrimed()
        drawDizzyEyes()
        let spin = reduceMotion
            ? 0
            : direction * CGFloat.random(in: 0.5...1.2)
        run(.sequence([
            .group([
                .rotate(byAngle: spin, duration: 0.72),
                .moveBy(x: direction * 45, y: 70, duration: 0.36),
                .sequence([
                    .wait(forDuration: 0.28),
                    .moveBy(x: direction * 16, y: -110, duration: 0.44)
                ]),
                .sequence([
                    .wait(forDuration: 0.35),
                    .fadeOut(withDuration: 0.5)
                ])
            ]),
            .removeFromParent()
        ]))
    }

    func safeDodge(reduceMotion: Bool) {
        body.removeAction(forKey: "safeDodge")
        let offset = direction * (reduceMotion ? 18 : 52)
        body.run(
            .sequence([
                .moveBy(x: offset, y: reduceMotion ? 0 : 18, duration: 0.12),
                .moveBy(x: -offset, y: reduceMotion ? 0 : -18, duration: 0.2),
            ]),
            withKey: "safeDodge"
        )
    }

    func mechanismHitAnimation(reduceMotion: Bool) {
        body.run(.sequence([
            .scale(to: 1.14, duration: 0.08),
            .scale(to: 1, duration: 0.12),
            .rotate(
                toAngle: reduceMotion ? 0 : 0.18,
                duration: 0.08,
                shortestUnitArc: true
            ),
            .rotate(toAngle: 0, duration: 0.12, shortestUnitArc: true),
        ]))
    }

    func openSouvenirBuckle(reduceMotion: Bool) {
        guard let souvenirBuckle else { return }
        souvenirBuckle.run(.group([
            .fadeOut(withDuration: 0.12),
            .moveBy(
                x: reduceMotion ? 4 : 18,
                y: reduceMotion ? 2 : 12,
                duration: 0.12
            ),
            .rotate(byAngle: reduceMotion ? 0 : 0.8, duration: 0.12),
        ]))
    }

    func popCompetitionGear(reduceMotion: Bool) {
        guard let piece = competitionGear.first(where: {
            $0.parent != nil
        }) else {
            return
        }
        piece.run(.sequence([
            .group([
                .moveBy(
                    x: direction * (reduceMotion ? 12 : 56),
                    y: reduceMotion ? 10 : 72,
                    duration: 0.34
                ),
                .rotate(
                    byAngle: reduceMotion ? 0 : direction * 2.4,
                    duration: 0.34
                ),
                .fadeOut(withDuration: 0.34),
            ]),
            .removeFromParent(),
        ]))
    }

    func deflateAndSalute(reduceMotion: Bool) {
        clearPrimed()
        competitionGear.forEach { gear in
            guard gear.parent != nil else { return }
            gear.run(.group([
                .moveBy(
                    x: direction * (reduceMotion ? 10 : 64),
                    y: reduceMotion ? 8 : 80,
                    duration: 0.42
                ),
                .rotate(
                    byAngle: reduceMotion ? 0 : direction * 2.8,
                    duration: 0.42
                ),
                .fadeOut(withDuration: 0.42),
            ]))
        }
        body.run(.group([
            .scaleX(to: 0.82, duration: 0.36),
            .scaleY(to: 0.68, duration: 0.36),
        ]))
        let salute = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        salute.text = "敬禮！"
        salute.fontSize = 18
        salute.fontColor = UIColor(hex: "#FFF0A8")
        salute.position = CGPoint(x: 0, y: 118)
        statusLayer.addChild(salute)
        registerTextNode(salute)
        salute.run(.sequence([
            .moveBy(x: 0, y: 14, duration: 0.5),
            .fadeOut(withDuration: 0.35),
        ]))
    }

    private func buildArt() {
        addChild(body)
        addChild(statusLayer)
        if role == .mechanism {
            buildMechanism()
        } else {
            switch animal {
            case .kangaroo, .wallaby, .muscleKangaroo, .superMuscleKangaroo:
                buildKangaroo()
            case .wombat:
                buildWombat()
            case .koala:
                buildKoala()
            case .platypus:
                buildPlatypus()
            case .emu, .kookaburra, .cassowary:
                buildBird()
            case .dingo:
                buildDingo()
            case .echidna:
                buildEchidna()
            case .quokka:
                buildQuokka()
            case .tasmanianDevil:
                buildTasmanianDevil()
            case .saltwaterCrocodile:
                buildCrocodile()
            case .possum:
                buildPossum()
            }
            if role == .opponent {
                buildCompetitionArmor()
            } else if role == .protected {
                buildProtectedSash()
            }
        }
        if carriesSouvenir {
            buildSouvenirSatchel()
        }
        if archetype == .confidenceBoss {
            buildConfidence()
        }
    }

    private func buildMechanism() {
        addShadow(width: 76, y: -32)
        let stand = SKShapeNode(
            rectOf: CGSize(width: 10, height: 72),
            cornerRadius: 4
        )
        stand.fillColor = UIColor(hex: "#6B4935")
        stand.strokeColor = UIColor(hex: "#3E2D29")
        stand.lineWidth = 2
        stand.position = CGPoint(x: 0, y: -2)
        body.addChild(stand)

        let target: SKShapeNode
        if species == .saltwaterCrocodile
            || species == .platypus
            || species == .tasmanianNativeHen {
            target = SKShapeNode(circleOfRadius: 25)
            target.fillColor = UIColor(hex: "#D3AE35")
            target.strokeColor = UIColor(hex: "#FFF0A8")
        } else if species == .southernCassowary
                    || species == .spectacledFlyingFox {
            target = SKShapeNode(
                rectOf: CGSize(width: 54, height: 40),
                cornerRadius: 12
            )
            target.fillColor = UIColor(hex: "#C86A3E")
            target.strokeColor = UIColor(hex: "#FFE2A0")
        } else {
            target = SKShapeNode(
                rectOf: CGSize(width: 50, height: 42),
                cornerRadius: 8
            )
            target.fillColor = UIColor(hex: "#3B8068")
            target.strokeColor = UIColor(hex: "#FFE08A")
        }
        target.lineWidth = 4
        target.position = CGPoint(x: 0, y: 36)
        body.addChild(target)

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = mechanismLabel
            ?? (species == .saltwaterCrocodile
                ? "浮標"
                : (species == .southernCassowary ? "果籃" : "競技靶"))
        label.fontSize = 9
        label.fontColor = UIColor(hex: "#FFF4D0")
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 34)
        body.addChild(label)
        registerTextNode(label)

        if let mechanismOrder {
            let orderBadge = SKShapeNode(circleOfRadius: 11)
            orderBadge.fillColor = UIColor(hex: "#263C3F")
            orderBadge.strokeColor = UIColor(hex: "#FFF0A8")
            orderBadge.lineWidth = 2
            orderBadge.position = CGPoint(x: 28, y: 60)
            body.addChild(orderBadge)

            let orderLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            orderLabel.text = "\(mechanismOrder + 1)"
            orderLabel.fontSize = 10
            orderLabel.fontColor = UIColor(hex: "#FFF0A8")
            orderLabel.verticalAlignmentMode = .center
            orderLabel.position = orderBadge.position
            body.addChild(orderLabel)
            registerTextNode(orderLabel)
        }
    }

    private func buildCompetitionArmor() {
        let plate = SKShapeNode(
            rectOf: CGSize(
                width: archetype == .confidenceBoss ? 76 : 48,
                height: archetype == .confidenceBoss ? 34 : 26
            ),
            cornerRadius: 9
        )
        plate.fillColor = UIColor(hex: "#315F68")
        plate.strokeColor = UIColor(hex: "#FFE08A")
        plate.lineWidth = 3
        plate.position = CGPoint(x: 0, y: 10)
        plate.zPosition = 18
        body.addChild(plate)
        competitionGear.append(plate)

        let belt = SKShapeNode(
            rectOf: CGSize(width: 74, height: 11),
            cornerRadius: 5
        )
        belt.fillColor = UIColor(hex: "#D3AE35")
        belt.strokeColor = UIColor(hex: "#FFF0A8")
        belt.lineWidth = 2
        belt.position = CGPoint(x: 0, y: -22)
        belt.zPosition = 18
        body.addChild(belt)
        competitionGear.append(belt)
    }

    private func buildProtectedSash() {
        let sash = SKShapeNode(
            rectOf: CGSize(width: 72, height: 10),
            cornerRadius: 5
        )
        sash.fillColor = UIColor(hex: "#4DAA7B")
        sash.strokeColor = UIColor(hex: "#BFF3D6")
        sash.lineWidth = 2
        sash.zRotation = -0.45
        sash.position = CGPoint(x: 0, y: 14)
        sash.zPosition = 18
        body.addChild(sash)

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = "SAFE"
        label.fontSize = 8
        label.fontColor = UIColor(hex: "#E9FFF2")
        label.position = CGPoint(x: 0, y: 42)
        label.zPosition = 19
        body.addChild(label)
        registerTextNode(label)
    }

    private func buildWombat() {
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 82, height: 18))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.2)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: -3, y: -26)
        body.addChild(shadow)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 84, height: 58))
        torso.fillColor = UIColor(hex: "#755746")
        torso.strokeColor = UIColor(hex: "#3D3131")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let head = SKShapeNode(ellipseOf: CGSize(width: 44, height: 36))
        head.fillColor = UIColor(hex: "#9B7760")
        head.strokeColor = UIColor(hex: "#3D3131")
        head.lineWidth = 2
        head.position = CGPoint(x: 34, y: 5)
        body.addChild(head)

        for x in [23.0, 41.0] {
            let ear = SKShapeNode(circleOfRadius: 7)
            ear.fillColor = UIColor(hex: "#6C4B40")
            ear.strokeColor = UIColor(hex: "#3D3131")
            ear.position = CGPoint(x: x, y: 20)
            body.addChild(ear)
        }
        addEyes(to: body, y: 8, spacing: 11, parentOffsetX: 30)
        let nose = SKShapeNode(ellipseOf: CGSize(width: 10, height: 7))
        nose.fillColor = UIColor(hex: "#2D292B")
        nose.strokeColor = .clear
        nose.position = CGPoint(x: 51, y: 3)
        body.addChild(nose)
    }

    private func buildKoala() {
        addShadow(width: 72, y: -31)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 54, height: 68))
        torso.fillColor = UIColor(hex: "#7C8586")
        torso.strokeColor = UIColor(hex: "#384448")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let belly = SKShapeNode(ellipseOf: CGSize(width: 34, height: 47))
        belly.fillColor = UIColor(hex: "#B8BEBA")
        belly.strokeColor = .clear
        belly.position = CGPoint(x: 3, y: -4)
        body.addChild(belly)

        let head = SKShapeNode(ellipseOf: CGSize(width: 58, height: 50))
        head.fillColor = UIColor(hex: "#929B9A")
        head.strokeColor = UIColor(hex: "#384448")
        head.lineWidth = 2.5
        head.position = CGPoint(x: 2, y: 43)
        body.addChild(head)

        for side: CGFloat in [-1, 1] {
            let ear = SKShapeNode(circleOfRadius: 17)
            ear.fillColor = UIColor(hex: "#727C7D")
            ear.strokeColor = UIColor(hex: "#C7CFCA")
            ear.lineWidth = 4
            ear.position = CGPoint(x: side * 25, y: 47)
            body.addChild(ear)
        }

        addEyes(to: body, y: 48, spacing: 18, parentOffsetX: 1)
        let nose = SKShapeNode(ellipseOf: CGSize(width: 16, height: 21))
        nose.fillColor = UIColor(hex: "#24282B")
        nose.strokeColor = .clear
        nose.position = CGPoint(x: 2, y: 37)
        body.addChild(nose)
    }

    private func buildPlatypus() {
        addShadow(width: 92, y: -25)

        let tail = SKShapeNode(ellipseOf: CGSize(width: 48, height: 25))
        tail.fillColor = UIColor(hex: "#7A583E")
        tail.strokeColor = UIColor(hex: "#3E3330")
        tail.lineWidth = 2
        tail.position = CGPoint(x: -45, y: -4)
        tail.zRotation = -0.28
        body.addChild(tail)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 88, height: 48))
        torso.fillColor = UIColor(hex: "#765845")
        torso.strokeColor = UIColor(hex: "#3E3330")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let head = SKShapeNode(ellipseOf: CGSize(width: 43, height: 35))
        head.fillColor = UIColor(hex: "#86654C")
        head.strokeColor = UIColor(hex: "#3E3330")
        head.lineWidth = 2
        head.position = CGPoint(x: 35, y: 8)
        body.addChild(head)

        let bill = SKShapeNode(ellipseOf: CGSize(width: 39, height: 16))
        bill.fillColor = UIColor(hex: "#D49A58")
        bill.strokeColor = UIColor(hex: "#714E37")
        bill.lineWidth = 1.5
        bill.position = CGPoint(x: 57, y: 4)
        body.addChild(bill)

        addEyes(to: body, y: 15, spacing: 10, parentOffsetX: 35)
        for side: CGFloat in [-1, 1] {
            let foot = SKShapeNode(ellipseOf: CGSize(width: 17, height: 7))
            foot.fillColor = UIColor(hex: "#D49A58")
            foot.strokeColor = .clear
            foot.position = CGPoint(x: side * 19, y: -22)
            body.addChild(foot)
        }
    }

    private func buildBird() {
        if animal == .kookaburra {
            addShadow(width: 66, y: -30)

            let tail = SKShapeNode(rectOf: CGSize(width: 42, height: 13), cornerRadius: 6)
            tail.fillColor = UIColor(hex: "#315C73")
            tail.strokeColor = .clear
            tail.position = CGPoint(x: -35, y: -4)
            tail.zRotation = -0.18
            body.addChild(tail)

            let torso = SKShapeNode(ellipseOf: CGSize(width: 58, height: 46))
            torso.fillColor = UIColor(hex: "#EEE2C7")
            torso.strokeColor = UIColor(hex: "#4A3E38")
            torso.lineWidth = 2.5
            body.addChild(torso)

            let wing = SKShapeNode(ellipseOf: CGSize(width: 39, height: 25))
            wing.fillColor = UIColor(hex: "#5B8DA0")
            wing.strokeColor = UIColor(hex: "#365869")
            wing.lineWidth = 2
            wing.position = CGPoint(x: -6, y: 1)
            body.addChild(wing)

            let head = SKShapeNode(circleOfRadius: 22)
            head.fillColor = UIColor(hex: "#F2E7CD")
            head.strokeColor = UIColor(hex: "#4A3E38")
            head.lineWidth = 2.5
            head.position = CGPoint(x: 27, y: 20)
            body.addChild(head)

            let beak = SKShapeNode(path: trianglePath(
                width: 34,
                height: 12,
                pointsRight: true
            ))
            beak.fillColor = UIColor(hex: "#D5A04F")
            beak.strokeColor = UIColor(hex: "#5E4634")
            beak.lineWidth = 1.5
            beak.position = CGPoint(x: 45, y: 16)
            body.addChild(beak)

            addEyes(to: body, y: 24, spacing: 8, parentOffsetX: 28)
        } else {
            let isCassowary = animal == .cassowary
            addShadow(width: 68, y: -56)

            let torso = SKShapeNode(ellipseOf: CGSize(width: 48, height: 65))
            torso.fillColor = UIColor(
                hex: isCassowary ? "#263438" : "#7A6451"
            )
            torso.strokeColor = UIColor(hex: "#342F30")
            torso.lineWidth = 2.5
            torso.position = CGPoint(x: -3, y: 5)
            body.addChild(torso)

            let neckPath = CGMutablePath()
            neckPath.move(to: CGPoint(x: 9, y: 25))
            neckPath.addCurve(
                to: CGPoint(x: 18, y: 77),
                control1: CGPoint(x: 25, y: 39),
                control2: CGPoint(x: 4, y: 60)
            )
            let neck = SKShapeNode(path: neckPath)
            neck.strokeColor = UIColor(
                hex: isCassowary ? "#3F9DB4" : "#8A735C"
            )
            neck.lineWidth = 13
            neck.lineCap = .round
            body.addChild(neck)

            let head = SKShapeNode(ellipseOf: CGSize(width: 28, height: 24))
            head.fillColor = UIColor(
                hex: isCassowary ? "#4BA6BC" : "#89745D"
            )
            head.strokeColor = UIColor(hex: "#342F30")
            head.lineWidth = 2
            head.position = CGPoint(x: 20, y: 80)
            body.addChild(head)

            let beak = SKShapeNode(path: trianglePath(
                width: 29,
                height: 10,
                pointsRight: true
            ))
            beak.fillColor = UIColor(hex: "#C59A56")
            beak.strokeColor = .clear
            beak.position = CGPoint(x: 34, y: 77)
            body.addChild(beak)

            if isCassowary {
                let casque = SKShapeNode(path: trianglePath(
                    width: 17,
                    height: 25,
                    pointsRight: false
                ))
                casque.fillColor = UIColor(hex: "#B89A54")
                casque.strokeColor = UIColor(hex: "#4C4335")
                casque.position = CGPoint(x: 16, y: 96)
                casque.zRotation = 0.24
                body.addChild(casque)

                let wattle = SKShapeNode(ellipseOf: CGSize(width: 9, height: 25))
                wattle.fillColor = UIColor(hex: "#D94F45")
                wattle.strokeColor = .clear
                wattle.position = CGPoint(x: 14, y: 59)
                body.addChild(wattle)
            }

            for side: CGFloat in [-1, 1] {
                let legPath = CGMutablePath()
                legPath.move(to: CGPoint(x: side * 10, y: -23))
                legPath.addLine(to: CGPoint(x: side * 13, y: -55))
                legPath.addLine(to: CGPoint(x: side * 24, y: -57))
                let leg = SKShapeNode(path: legPath)
                leg.strokeColor = UIColor(hex: "#C49B61")
                leg.lineWidth = 5
                leg.lineCap = .round
                body.addChild(leg)
            }

            addEyes(to: body, y: 83, spacing: 7, parentOffsetX: 21)
        }
    }

    private func buildDingo() {
        addShadow(width: 86, y: -29)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -34, y: 1))
        tailPath.addQuadCurve(
            to: CGPoint(x: -70, y: 22),
            control: CGPoint(x: -60, y: -7)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = UIColor(hex: "#C27A43")
        tail.lineWidth = 10
        tail.lineCap = .round
        body.addChild(tail)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 78, height: 42))
        torso.fillColor = UIColor(hex: "#C98249")
        torso.strokeColor = UIColor(hex: "#633F31")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let head = SKShapeNode(ellipseOf: CGSize(width: 43, height: 39))
        head.fillColor = UIColor(hex: "#D58A4E")
        head.strokeColor = UIColor(hex: "#633F31")
        head.lineWidth = 2
        head.position = CGPoint(x: 35, y: 18)
        body.addChild(head)

        for side: CGFloat in [-1, 1] {
            let ear = SKShapeNode(path: trianglePath(
                width: 15,
                height: 27,
                pointsRight: false
            ))
            ear.fillColor = UIColor(hex: "#B86C42")
            ear.strokeColor = UIColor(hex: "#633F31")
            ear.position = CGPoint(x: 33 + side * 12, y: 43)
            body.addChild(ear)
        }

        let snout = SKShapeNode(ellipseOf: CGSize(width: 27, height: 14))
        snout.fillColor = UIColor(hex: "#E0A66F")
        snout.strokeColor = .clear
        snout.position = CGPoint(x: 54, y: 13)
        body.addChild(snout)

        addEyes(to: body, y: 24, spacing: 11, parentOffsetX: 36)
        addFourLegs(color: "#8E5538", topY: -13, bottomY: -35)

        let bandana = SKShapeNode(path: trianglePath(
            width: 25,
            height: 20,
            pointsRight: false
        ))
        bandana.fillColor = UIColor(hex: "#4D8A75")
        bandana.strokeColor = .clear
        bandana.position = CGPoint(x: 18, y: 2)
        bandana.zRotation = .pi
        body.addChild(bandana)
    }

    private func buildEchidna() {
        addShadow(width: 83, y: -26)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 82, height: 54))
        torso.fillColor = UIColor(hex: "#765844")
        torso.strokeColor = UIColor(hex: "#40332F")
        torso.lineWidth = 2.5
        body.addChild(torso)

        for index in 0..<9 {
            let spinePath = CGMutablePath()
            let x = CGFloat(index - 4) * 8
            spinePath.move(to: CGPoint(x: x, y: 14))
            spinePath.addLine(
                to: CGPoint(
                    x: x + CGFloat(index.isMultiple(of: 2) ? -6 : 6),
                    y: 38 + CGFloat(index % 3) * 3
                )
            )
            let spine = SKShapeNode(path: spinePath)
            spine.strokeColor = UIColor(hex: "#E0C590")
            spine.lineWidth = 4
            spine.lineCap = .round
            body.addChild(spine)
        }

        let snoutPath = CGMutablePath()
        snoutPath.move(to: CGPoint(x: 29, y: 8))
        snoutPath.addQuadCurve(
            to: CGPoint(x: 66, y: 2),
            control: CGPoint(x: 49, y: 14)
        )
        let snout = SKShapeNode(path: snoutPath)
        snout.strokeColor = UIColor(hex: "#9A7255")
        snout.lineWidth = 10
        snout.lineCap = .round
        body.addChild(snout)

        addEyes(to: body, y: 12, spacing: 8, parentOffsetX: 28)
    }

    private func buildQuokka() {
        addShadow(width: 62, y: -28)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 54, height: 63))
        torso.fillColor = UIColor(hex: "#9A7255")
        torso.strokeColor = UIColor(hex: "#4E3A32")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let head = SKShapeNode(circleOfRadius: 25)
        head.fillColor = UIColor(hex: "#A77C5B")
        head.strokeColor = UIColor(hex: "#4E3A32")
        head.lineWidth = 2.5
        head.position = CGPoint(x: 2, y: 38)
        body.addChild(head)

        for side: CGFloat in [-1, 1] {
            let ear = SKShapeNode(circleOfRadius: 8)
            ear.fillColor = UIColor(hex: "#8B644D")
            ear.strokeColor = UIColor(hex: "#4E3A32")
            ear.position = CGPoint(x: 2 + side * 18, y: 57)
            body.addChild(ear)
        }

        addEyes(to: body, y: 44, spacing: 14, parentOffsetX: 2)
        let smilePath = CGMutablePath()
        smilePath.move(to: CGPoint(x: -7, y: 31))
        smilePath.addQuadCurve(
            to: CGPoint(x: 11, y: 31),
            control: CGPoint(x: 2, y: 23)
        )
        let smile = SKShapeNode(path: smilePath)
        smile.strokeColor = UIColor(hex: "#3F2E2C")
        smile.lineWidth = 2
        smile.lineCap = .round
        body.addChild(smile)
    }

    private func buildTasmanianDevil() {
        addShadow(width: 80, y: -28)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 72, height: 55))
        torso.fillColor = UIColor(hex: "#25262B")
        torso.strokeColor = UIColor(hex: "#0F1114")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let stripe = SKShapeNode(rectOf: CGSize(width: 12, height: 51), cornerRadius: 6)
        stripe.fillColor = UIColor(hex: "#E5DCCB")
        stripe.strokeColor = .clear
        stripe.position = CGPoint(x: -13, y: 1)
        stripe.zRotation = 0.2
        body.addChild(stripe)

        let head = SKShapeNode(ellipseOf: CGSize(width: 47, height: 40))
        head.fillColor = UIColor(hex: "#2F3035")
        head.strokeColor = UIColor(hex: "#0F1114")
        head.lineWidth = 2
        head.position = CGPoint(x: 32, y: 12)
        body.addChild(head)

        for side: CGFloat in [-1, 1] {
            let ear = SKShapeNode(circleOfRadius: 8)
            ear.fillColor = UIColor(hex: "#B95651")
            ear.strokeColor = UIColor(hex: "#16171A")
            ear.position = CGPoint(x: 28 + side * 14, y: 31)
            body.addChild(ear)
        }

        let mouth = SKShapeNode(ellipseOf: CGSize(width: 28, height: 13))
        mouth.fillColor = UIColor(hex: "#C65B55")
        mouth.strokeColor = UIColor(hex: "#F0D9BC")
        mouth.lineWidth = 1.5
        mouth.position = CGPoint(x: 48, y: 5)
        body.addChild(mouth)

        addEyes(to: body, y: 17, spacing: 11, parentOffsetX: 33)
        addFourLegs(color: "#191A1D", topY: -15, bottomY: -34)
    }

    private func buildCrocodile() {
        addShadow(width: 112, y: -22)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -34, y: 0))
        tailPath.addQuadCurve(
            to: CGPoint(x: -82, y: -9),
            control: CGPoint(x: -63, y: 18)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = UIColor(hex: "#4F744B")
        tail.lineWidth = 18
        tail.lineCap = .round
        body.addChild(tail)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 91, height: 38))
        torso.fillColor = UIColor(hex: "#587D51")
        torso.strokeColor = UIColor(hex: "#28422F")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let jaw = SKShapeNode(rectOf: CGSize(width: 58, height: 24), cornerRadius: 9)
        jaw.fillColor = UIColor(hex: "#668B5B")
        jaw.strokeColor = UIColor(hex: "#28422F")
        jaw.lineWidth = 2.5
        jaw.position = CGPoint(x: 50, y: 5)
        body.addChild(jaw)

        for index in 0..<5 {
            let tooth = SKShapeNode(path: trianglePath(
                width: 6,
                height: 8,
                pointsRight: false
            ))
            tooth.fillColor = UIColor(hex: "#FFF1CE")
            tooth.strokeColor = .clear
            tooth.position = CGPoint(
                x: 34 + CGFloat(index) * 9,
                y: -5
            )
            tooth.zRotation = .pi
            body.addChild(tooth)
        }

        addEyes(to: body, y: 17, spacing: 14, parentOffsetX: 32)
    }

    private func buildPossum() {
        addShadow(width: 70, y: -28)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -22, y: -5))
        tailPath.addCurve(
            to: CGPoint(x: -62, y: 35),
            control1: CGPoint(x: -68, y: -18),
            control2: CGPoint(x: -78, y: 38)
        )
        tailPath.addCurve(
            to: CGPoint(x: -43, y: 48),
            control1: CGPoint(x: -56, y: 49),
            control2: CGPoint(x: -45, y: 55)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = UIColor(hex: "#8E8C8F")
        tail.lineWidth = 8
        tail.lineCap = .round
        body.addChild(tail)

        let torso = SKShapeNode(ellipseOf: CGSize(width: 61, height: 61))
        torso.fillColor = UIColor(hex: "#76777C")
        torso.strokeColor = UIColor(hex: "#35373D")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let head = SKShapeNode(ellipseOf: CGSize(width: 43, height: 38))
        head.fillColor = UIColor(hex: "#88898E")
        head.strokeColor = UIColor(hex: "#35373D")
        head.lineWidth = 2
        head.position = CGPoint(x: 28, y: 20)
        body.addChild(head)

        for side: CGFloat in [-1, 1] {
            let ear = SKShapeNode(circleOfRadius: 10)
            ear.fillColor = UIColor(hex: "#C58E91")
            ear.strokeColor = UIColor(hex: "#4E454B")
            ear.position = CGPoint(x: 27 + side * 16, y: 38)
            body.addChild(ear)
        }

        let snout = SKShapeNode(ellipseOf: CGSize(width: 24, height: 13))
        snout.fillColor = UIColor(hex: "#B99B99")
        snout.strokeColor = .clear
        snout.position = CGPoint(x: 47, y: 14)
        body.addChild(snout)

        addEyes(to: body, y: 25, spacing: 11, parentOffsetX: 29)
    }

    private func addShadow(width: CGFloat, y: CGFloat) {
        let shadow = SKShapeNode(
            ellipseOf: CGSize(width: width, height: 17)
        )
        shadow.fillColor = UIColor.black.withAlphaComponent(0.20)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: -2, y: y)
        body.addChild(shadow)
    }

    private func addFourLegs(
        color: String,
        topY: CGFloat,
        bottomY: CGFloat
    ) {
        for side: CGFloat in [-1, 1] {
            let legPath = CGMutablePath()
            legPath.move(to: CGPoint(x: side * 22, y: topY))
            legPath.addLine(to: CGPoint(x: side * 24, y: bottomY))
            legPath.addLine(to: CGPoint(x: side * 34, y: bottomY - 2))
            let leg = SKShapeNode(path: legPath)
            leg.strokeColor = UIColor(hex: color)
            leg.lineWidth = 5
            leg.lineCap = .round
            body.addChild(leg)
        }
    }

    private func trianglePath(
        width: CGFloat,
        height: CGFloat,
        pointsRight: Bool
    ) -> CGPath {
        let path = CGMutablePath()
        if pointsRight {
            path.move(to: CGPoint(x: -width / 2, y: -height / 2))
            path.addLine(to: CGPoint(x: width / 2, y: 0))
            path.addLine(to: CGPoint(x: -width / 2, y: height / 2))
        } else {
            path.move(to: CGPoint(x: -width / 2, y: -height / 2))
            path.addLine(to: CGPoint(x: 0, y: height / 2))
            path.addLine(to: CGPoint(x: width / 2, y: -height / 2))
        }
        path.closeSubpath()
        return path
    }

    private func buildSouvenirSatchel() {
        let strapPath = CGMutablePath()
        strapPath.move(to: CGPoint(x: -23, y: 40))
        strapPath.addLine(to: CGPoint(x: 25, y: -17))
        let strap = SKShapeNode(path: strapPath)
        strap.strokeColor = UIColor(hex: "#E0B84F")
        strap.lineWidth = 4
        strap.zPosition = 15
        body.addChild(strap)

        let bag = SKShapeNode(
            rectOf: CGSize(width: 34, height: 27),
            cornerRadius: 7
        )
        bag.fillColor = UIColor(hex: "#2F785A")
        bag.strokeColor = UIColor(hex: "#F1C84F")
        bag.lineWidth = 2
        bag.position = CGPoint(x: 25, y: -17)
        bag.zPosition = 16
        body.addChild(bag)

        let buckle = SKShapeNode(
            rectOf: CGSize(width: 9, height: 7),
            cornerRadius: 2
        )
        buckle.fillColor = UIColor(hex: "#E7E6E2")
        buckle.strokeColor = UIColor(hex: "#5A4938")
        buckle.lineWidth = 1
        buckle.position = CGPoint(x: 25, y: -10)
        buckle.zPosition = 18
        body.addChild(buckle)
        souvenirBuckle = buckle

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = "SOUV."
        label.fontSize = 5.5
        label.fontColor = UIColor(hex: "#FFF2C4")
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 25, y: -17)
        label.zPosition = 17
        body.addChild(label)
        registerTextNode(label)
    }

    private func buildKangaroo() {
        let muscle = kind == .muscle || kind == .superMuscle
        let shadow = SKShapeNode(ellipseOf: CGSize(width: muscle ? 88 : 66, height: 17))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.2)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -42)
        body.addChild(shadow)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -16, y: -5))
        tailPath.addQuadCurve(to: CGPoint(x: -72, y: -38), control: CGPoint(x: -54, y: -6))
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = UIColor(hex: "#A75E47")
        tail.lineWidth = muscle ? 10 : 7
        tail.lineCap = .round
        body.addChild(tail)

        let torso = SKShapeNode(ellipseOf: CGSize(width: muscle ? 64 : 50, height: muscle ? 80 : 72))
        torso.fillColor = UIColor(hex: kind == .wallaby ? "#BD7654" : "#A95F47")
        torso.strokeColor = UIColor(hex: "#633638")
        torso.lineWidth = 2.5
        body.addChild(torso)

        let belly = SKShapeNode(ellipseOf: CGSize(width: muscle ? 34 : 27, height: 48))
        belly.fillColor = UIColor(hex: "#D69A6A")
        belly.strokeColor = .clear
        belly.position = CGPoint(x: 7, y: -5)
        body.addChild(belly)

        let head = SKShapeNode(ellipseOf: CGSize(width: muscle ? 48 : 41, height: 38))
        head.fillColor = UIColor(hex: "#AD644D")
        head.strokeColor = UIColor(hex: "#633638")
        head.lineWidth = 2.5
        head.position = CGPoint(x: 2, y: 49)
        body.addChild(head)

        for x in [-8.0, 14.0] {
            let earPath = CGMutablePath()
            earPath.move(to: CGPoint(x: x - 6, y: 65))
            earPath.addQuadCurve(to: CGPoint(x: x + 5, y: 103), control: CGPoint(x: x - 3, y: 91))
            earPath.addQuadCurve(to: CGPoint(x: x + 10, y: 65), control: CGPoint(x: x + 15, y: 84))
            earPath.closeSubpath()
            let ear = SKShapeNode(path: earPath)
            ear.fillColor = UIColor(hex: "#B86D52")
            ear.strokeColor = UIColor(hex: "#633638")
            ear.lineWidth = 2
            body.addChild(ear)
        }

        addEyes(to: body, y: 52, spacing: 13, parentOffsetX: 1)
        let snout = SKShapeNode(ellipseOf: CGSize(width: 26, height: 17))
        snout.fillColor = UIColor(hex: "#D89568")
        snout.strokeColor = .clear
        snout.position = CGPoint(x: 9, y: 45)
        body.addChild(snout)

        for side: CGFloat in [-1, 1] {
            let legPath = CGMutablePath()
            legPath.move(to: CGPoint(x: side * 10, y: -28))
            legPath.addLine(to: CGPoint(x: side * 16, y: -52))
            legPath.addLine(to: CGPoint(x: side * 29, y: -55))
            let leg = SKShapeNode(path: legPath)
            leg.strokeColor = UIColor(hex: "#633638")
            leg.lineWidth = muscle ? 8 : 6
            leg.lineCap = .round
            body.addChild(leg)
        }

        if muscle {
            for side: CGFloat in [-1, 1] {
                let bicep = SKShapeNode(circleOfRadius: kind == .superMuscle ? 20 : 16)
                bicep.fillColor = UIColor(hex: "#A95F47")
                bicep.strokeColor = UIColor(hex: "#633638")
                bicep.lineWidth = 2.5
                bicep.position = CGPoint(x: side * 34, y: 14)
                body.addChild(bicep)
            }
        } else {
            for side: CGFloat in [-1, 1] {
                let armPath = CGMutablePath()
                armPath.move(to: CGPoint(x: side * 15, y: 15))
                armPath.addQuadCurve(to: CGPoint(x: side * 21, y: -4), control: CGPoint(x: side * 29, y: 7))
                let arm = SKShapeNode(path: armPath)
                arm.strokeColor = UIColor(hex: "#8F4C42")
                arm.lineWidth = 6
                arm.lineCap = .round
                body.addChild(arm)
            }
        }

        if kind == .superMuscle {
            let belt = SKShapeNode(rectOf: CGSize(width: 58, height: 15), cornerRadius: 4)
            belt.fillColor = UIColor(hex: "#F5C55D")
            belt.strokeColor = .clear
            belt.position = CGPoint(x: 0, y: -15)
            body.addChild(belt)

            let headband = SKShapeNode(rectOf: CGSize(width: 45, height: 7), cornerRadius: 2)
            headband.fillColor = UIColor(hex: "#F05F50")
            headband.strokeColor = .clear
            headband.position = CGPoint(x: 0, y: 64)
            body.addChild(headband)
        }
    }

    private func buildConfidence() {
        let title = SKLabelNode(fontNamed: "AvenirNext-Bold")
        title.text = "自信"
        title.fontSize = 10
        title.fontColor = UIColor.white.withAlphaComponent(0.75)
        title.position = CGPoint(x: 0, y: 130)
        statusLayer.addChild(title)
        registerTextNode(title)
        for index in 0..<5 {
            let pip = SKShapeNode(rectOf: CGSize(width: 15, height: 8), cornerRadius: 4)
            pip.fillColor = UIColor(hex: "#FFD36E")
            pip.strokeColor = .clear
            pip.position = CGPoint(x: CGFloat(index - 2) * 19, y: 118)
            statusLayer.addChild(pip)
            confidenceNodes.append(pip)
        }
    }

    private func addEyes(to parent: SKNode, y: CGFloat, spacing: CGFloat, parentOffsetX: CGFloat) {
        for side: CGFloat in [-1, 1] {
            let eye = SKShapeNode(circleOfRadius: 2.5)
            eye.name = "eye"
            eye.fillColor = UIColor(hex: "#2B1E27")
            eye.strokeColor = .clear
            eye.position = CGPoint(x: parentOffsetX + side * spacing / 2, y: y)
            parent.addChild(eye)
        }
    }

    private func drawDizzyEyes() {
        body.enumerateChildNodes(withName: "eye") { node, _ in
            node.removeFromParent()
        }
        for side: CGFloat in [-1, 1] {
            let path = CGMutablePath()
            let center = CGPoint(
                x: animal.dizzyEyeOffsetX + side * 5,
                y: animal.dizzyEyeY
            )
            path.move(to: CGPoint(x: center.x - 3, y: center.y - 3))
            path.addLine(to: CGPoint(x: center.x + 3, y: center.y + 3))
            path.move(to: CGPoint(x: center.x + 3, y: center.y - 3))
            path.addLine(to: CGPoint(x: center.x - 3, y: center.y + 3))
            let eye = SKShapeNode(path: path)
            eye.strokeColor = UIColor(hex: "#FFF0B6")
            eye.lineWidth = 2
            body.addChild(eye)
        }
    }
}

private extension GameplayArchetype {
    var requiresPerfectCatchForClear: Bool {
        self == .perfectCatchChain || self == .lanternReveal
    }

    var resetsTwoPassSetupOnNewThrow: Bool {
        switch self {
        case .outboundFlipReturn,
             .wakeAndReturn,
             .curlAndUncurl,
             .openJawCounter,
             .muscleGuard:
            true
        default:
            false
        }
    }

    var outboundHint: String {
        switch self {
        case .outboundFlipReturn: "先用去程翻面"
        case .wakeAndReturn: "先用去程叫醒"
        case .curlAndUncurl: "先用去程縮刺"
        case .openJawCounter: "先用去程開嘴"
        default: "先完成去程"
        }
    }
}

private extension AustralianAnimal {
    var rendererKind: CritterKind {
        switch self {
        case .kangaroo: .kangaroo
        case .wombat, .platypus, .saltwaterCrocodile: .wombat
        case .muscleKangaroo, .dingo, .cassowary: .muscle
        case .superMuscleKangaroo: .superMuscle
        case .wallaby, .koala, .emu, .echidna, .kookaburra, .quokka,
             .tasmanianDevil, .possum: .wallaby
        }
    }

    var baseScale: CGFloat {
        switch self {
        case .kangaroo: 0.9
        case .wombat: 0.92
        case .wallaby: 0.72
        case .muscleKangaroo: 1.08
        case .superMuscleKangaroo: 1.38
        case .koala: 0.82
        case .platypus: 0.88
        case .emu: 0.86
        case .dingo: 0.88
        case .echidna: 0.82
        case .kookaburra: 0.78
        case .quokka: 0.72
        case .tasmanianDevil: 0.90
        case .cassowary: 0.94
        case .saltwaterCrocodile: 0.82
        case .possum: 0.80
        }
    }

    var hitRadius: CGFloat {
        switch self {
        case .superMuscleKangaroo: 82
        case .cassowary, .emu: 46
        case .saltwaterCrocodile: 50
        case .wombat, .dingo, .tasmanianDevil: 40
        case .wallaby, .quokka, .kookaburra: 34
        default: 38
        }
    }

    var dizzyEyeOffsetX: CGFloat {
        switch self {
        case .wombat: 30
        case .platypus: 35
        case .emu, .cassowary: 21
        case .kookaburra: 28
        case .dingo: 36
        case .echidna: 28
        case .tasmanianDevil: 33
        case .saltwaterCrocodile: 32
        case .possum: 29
        default: 1
        }
    }

    var dizzyEyeY: CGFloat {
        switch self {
        case .wombat: 8
        case .koala: 48
        case .platypus: 15
        case .emu, .cassowary: 83
        case .kookaburra: 24
        case .dingo: 24
        case .echidna: 12
        case .quokka: 44
        case .tasmanianDevil: 17
        case .saltwaterCrocodile: 17
        case .possum: 25
        default: 52
        }
    }
}

private extension AustralianSpecies {
    var rendererAnimal: AustralianAnimal {
        switch self {
        case .easternGreyKangaroo, .redKangaroo, .westernGreyKangaroo:
            .kangaroo
        case .swampWallaby, .brushTailedRockWallaby, .tasmanianPademelon,
             .tammarWallaby, .agileWallaby, .bennettsTreeKangaroo,
             .muskyRatKangaroo:
            .wallaby
        case .bareNosedWombat, .southernHairyNosedWombat,
             .australianSeaLion:
            .wombat
        case .koala:
            .koala
        case .platypus:
            .platypus
        case .kookaburra, .gangGangCockatoo, .littlePenguin,
             .magpieGoose, .brolga, .wedgeTailedEagle,
             .spectacledFlyingFox, .australianGreenTreeFrog:
            .kookaburra
        case .shortBeakedEchidna, .frillNeckLizard, .thornyDevil,
             .perentie:
            .echidna
        case .leadbeatersPossum, .spottedTailQuoll, .easternQuoll,
             .northernQuoll, .greaterBilby, .numbat, .woylie, .quenda,
             .chuditch, .spinifexHoppingMouse, .mala:
            .possum
        case .tasmanianDevil:
            .tasmanianDevil
        case .tasmanianNativeHen, .emu, .malleefowl:
            .emu
        case .quokka:
            .quokka
        case .saltwaterCrocodile:
            .saltwaterCrocodile
        case .southernCassowary:
            .cassowary
        }
    }
}

private extension TourBoomerangID {
    var gameAccentHex: String {
        switch self {
        case .redgumClassic: "#D99B57"
        case .hooktail: "#72B49B"
        case .ironbark: "#B9C1C8"
        }
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var integer: UInt64 = 0
        Scanner(string: value).scanHexInt64(&integer)
        let red, green, blue, alpha: UInt64
        switch value.count {
        case 3:
            (red, green, blue, alpha) = (
                (integer >> 8) * 17,
                (integer >> 4 & 0xF) * 17,
                (integer & 0xF) * 17,
                255
            )
        case 8:
            (red, green, blue, alpha) = (
                integer >> 24,
                integer >> 16 & 0xFF,
                integer >> 8 & 0xFF,
                integer & 0xFF
            )
        default:
            (red, green, blue, alpha) = (
                integer >> 16,
                integer >> 8 & 0xFF,
                integer & 0xFF,
                255
            )
        }
        self.init(
            red: CGFloat(red) / 255,
            green: CGFloat(green) / 255,
            blue: CGFloat(blue) / 255,
            alpha: CGFloat(alpha) / 255
        )
    }
}
