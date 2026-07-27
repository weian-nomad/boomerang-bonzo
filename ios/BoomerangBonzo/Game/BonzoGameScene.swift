import SpriteKit
import UIKit

struct GameHUDSnapshot: Equatable {
    var score = 0
    var remaining = 0
    var goalCount = 0
    var goal = 1
    var comboMultiplier = 1.0
    var fever = 0.0
    var hint = "往上拖，放手丟"
    var isUrgent = false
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
    private let worldNode = SKNode()
    private let sceneryNode = SKNode()
    private let critterLayer = SKNode()
    private let effectsLayer = SKNode()
    private let aimGuide = SKShapeNode()
    private let boomerang = SKShapeNode()
    private let catchRing = SKShapeNode(circleOfRadius: 42)
    private let catchLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")

    private var mode: BoomerangMode = .ready
    private var critters: [CritterNode] = []
    private var lastUpdateTime: TimeInterval = 0
    private var clock: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var nextSpawnAt: TimeInterval = 0.3
    private var nextCritterID = 1
    private var throwID = 0
    private var flightStarted: TimeInterval = 0
    private var flightDuration: TimeInterval = 1.05
    private var catchStarted: TimeInterval = 0
    private var recoveryUntil: TimeInterval = 0
    private var endingStarted: TimeInterval?
    private var clearPending = false
    private var bossSpawned = false
    private var bossCatchPending = false
    private var goldenCatch = false
    private var aimStart = CGPoint.zero
    private var aimPoint = CGPoint.zero
    private var throwPower: CGFloat = 360
    private var throwSide: CGFloat = 0
    private var throwCurve: CGFloat = 54
    private var hitKeys: Set<String> = []
    private var scoringTargetIDs: Set<Int> = []
    private var throwHitCount = 0
    private var meaningfulHits = 0
    private var score = 0
    private var combo = 0
    private var bestCombo = 0
    private var bestThrow = 0
    private var fever = 0.0
    private var feverUntil: TimeInterval = 0
    private var goalCount = 0
    private var hasFinished = false
    private var hasConfiguredScene = false
    private var lastHUDUpdate: TimeInterval = -1

    init(size: CGSize, level: LevelDefinition) {
        self.level = level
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
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard oldSize != .zero else { return }
        rebuildBackground()
        boomerang.position = playerPosition
        catchRing.position = playerPosition
        catchLabel.position = CGPoint(x: playerPosition.x, y: playerPosition.y - 66)
    }

    private var playerPosition: CGPoint {
        CGPoint(x: size.width * 0.5, y: max(92, size.height * 0.12))
    }

    private var isFeverActive: Bool {
        clock < feverUntil
    }

    private func configureScene() {
        removeAllChildren()
        addChild(worldNode)
        worldNode.addChild(sceneryNode)
        worldNode.addChild(critterLayer)
        worldNode.addChild(effectsLayer)

        aimGuide.strokeColor = UIColor.white.withAlphaComponent(0.66)
        aimGuide.lineWidth = 2
        aimGuide.glowWidth = 2
        aimGuide.zPosition = 30
        aimGuide.isHidden = true
        worldNode.addChild(aimGuide)

        configureBoomerang()
        worldNode.addChild(boomerang)

        catchRing.strokeColor = UIColor(hex: "#FFE09A")
        catchRing.lineWidth = 5
        catchRing.glowWidth = 5
        catchRing.zPosition = 40
        catchRing.isHidden = true
        worldNode.addChild(catchRing)

        catchLabel.text = "點一下接鏢"
        catchLabel.fontSize = 13
        catchLabel.fontColor = UIColor(hex: "#FFF9EF")
        catchLabel.zPosition = 41
        catchLabel.isHidden = true
        worldNode.addChild(catchLabel)
        rebuildBackground()
    }

    private func configureBoomerang() {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -32, y: 11))
        path.addLine(to: CGPoint(x: 0, y: -13))
        path.addLine(to: CGPoint(x: 32, y: 11))
        boomerang.path = path
        boomerang.strokeColor = UIColor(hex: "#E2A35D")
        boomerang.lineWidth = 11
        boomerang.lineCap = .round
        boomerang.lineJoin = .round
        boomerang.glowWidth = 1.5
        boomerang.zPosition = 35
        boomerang.position = playerPosition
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
        switch level.kind {
        case .wombat:
            for point in [CGPoint(x: 0.12, y: 0.39), CGPoint(x: 0.86, y: 0.34)] {
                let burrow = SKShapeNode(ellipseOf: CGSize(width: 60, height: 22))
                burrow.fillColor = UIColor(hex: "#243A37")
                burrow.strokeColor = .clear
                burrow.position = CGPoint(x: size.width * point.x, y: size.height * point.y)
                burrow.zPosition = -90
                sceneryNode.addChild(burrow)
            }
        case .wallaby:
            for index in 0..<22 {
                let grassPath = CGMutablePath()
                grassPath.move(to: .zero)
                grassPath.addQuadCurve(
                    to: CGPoint(x: CGFloat(index.isMultiple(of: 2) ? 7 : -7), y: 28),
                    control: CGPoint(x: CGFloat(index.isMultiple(of: 3) ? -4 : 4), y: 13)
                )
                let grass = SKShapeNode(path: grassPath)
                grass.strokeColor = UIColor(hex: "#839A65").withAlphaComponent(0.72)
                grass.lineWidth = 3
                grass.position = CGPoint(
                    x: CGFloat(index) / 21 * size.width,
                    y: size.height * (0.2 + CGFloat(index % 4) * 0.06)
                )
                grass.zPosition = -89
                sceneryNode.addChild(grass)
            }
        case .muscle, .superMuscle:
            for point in [CGPoint(x: 0.08, y: 0.47), CGPoint(x: 0.89, y: 0.52)] {
                let mesa = SKShapeNode(rectOf: CGSize(width: 60, height: 220), cornerRadius: 10)
                mesa.fillColor = UIColor(hex: level.kind == .superMuscle ? "#2B2039" : "#70404C")
                mesa.strokeColor = .clear
                mesa.position = CGPoint(x: size.width * point.x, y: size.height * point.y)
                mesa.zPosition = -91
                sceneryNode.addChild(mesa)
            }
        default:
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
        }
    }

    private func beginLevel() {
        mode = .ready
        boomerang.position = playerPosition
        boomerang.zRotation = -0.24
        spawnInitialCritters()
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
        if level.kind == .superMuscle {
            spawnCritter(kind: .kangaroo, x: 0.27, y: 0.42)
            spawnCritter(kind: .wallaby, x: 0.72, y: 0.5)
        } else {
            spawnCritter(kind: level.kind, x: 0.28, y: 0.43)
            spawnCritter(kind: level.kind, x: 0.7, y: 0.5)
            if level.kind == .wallaby {
                spawnCritter(kind: .wallaby, x: 0.5, y: 0.35)
            }
        }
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

        if endingStarted == nil {
            elapsed += frameDelta
            if elapsed >= level.duration {
                elapsed = level.duration
                endingStarted = clock
                if mode == .aiming {
                    mode = .ready
                    aimGuide.isHidden = true
                }
            }
        }

        updateSpawning()
        updateCritters(delta: motionDelta)
        updateBoomerang(delta: motionDelta)
        updateCatchWindow()

        if let endingStarted,
           mode == .ready || clock - endingStarted >= 2.1 {
            finishLevel(cleared: clearPending)
        }
        publishHUD()
    }

    private func updateSpawning() {
        guard endingStarted == nil else { return }

        if level.kind == .superMuscle, !bossSpawned, elapsed >= 12 {
            bossSpawned = true
            let support = critters.first(where: { !$0.isResolved })
            for critter in critters where critter !== support {
                critter.removeFromParent()
            }
            critters = support.map { [$0] } ?? []
            spawnCritter(kind: .superMuscle, x: 0.5, y: 0.47)
            floatLabel("那坨肌肉來了", at: CGPoint(x: size.width * 0.5, y: size.height * 0.72), color: "#FFE09A")
            impact(.heavy)
            return
        }

        guard clock >= nextSpawnAt else { return }
        guard !(level.kind == .superMuscle && bossSpawned) else { return }
        let activeCount = critters.filter { !$0.isResolved }.count
        guard activeCount < 7 else {
            nextSpawnAt = clock + 0.5
            return
        }

        let kind: CritterKind
        if level.kind == .superMuscle {
            kind = [.kangaroo, .wombat, .wallaby].randomElement() ?? .kangaroo
        } else {
            kind = level.kind
        }
        spawnCritter(kind: kind)
        let interval = isFeverActive ? 0.47 : max(0.72, 1.45 - elapsed * 0.008)
        nextSpawnAt = clock + interval
    }

    private func spawnCritter(
        kind: CritterKind,
        x normalizedX: CGFloat = CGFloat.random(in: 0.15...0.85),
        y normalizedY: CGFloat = CGFloat.random(in: 0.34...0.55)
    ) {
        let node = CritterNode(id: nextCritterID, kind: kind)
        nextCritterID += 1
        node.position = CGPoint(x: size.width * normalizedX, y: size.height * normalizedY)
        node.baseY = node.position.y
        node.direction = Bool.random() ? 1 : -1
        node.xScale = node.direction * node.kind.baseScale
        node.yScale = node.kind.baseScale
        node.zPosition = 10 + node.position.y / max(1, size.height)
        node.beginBehavior(at: clock)
        critterLayer.addChild(node)
        critters.append(node)
    }

    private func updateCritters(delta: TimeInterval) {
        for critter in critters where !critter.isResolved {
            critter.updateBehavior(clock: clock, delta: delta, sceneWidth: size.width)
        }
        critters.removeAll { $0.parent == nil }
    }

    private func updateBoomerang(delta: TimeInterval) {
        switch mode {
        case .ready:
            boomerang.position = playerPosition
            boomerang.zRotation = -0.24 + sin(clock * 4) * 0.025
        case .aiming:
            break
        case .flying:
            let previous = boomerang.position
            let progress = min(1, max(0, (clock - flightStarted) / flightDuration))
            boomerang.position = boomerangPosition(progress: progress)
            boomerang.zRotation += CGFloat(delta * 18)
            let pass: BoomerangPass = progress <= 0.5 ? .outbound : .returning
            collideBoomerang(from: previous, to: boomerang.position, pass: pass)
            if progress >= 1 {
                mode = .catching
                catchStarted = clock
                boomerang.position = playerPosition
                catchRing.position = playerPosition
                catchRing.isHidden = false
                catchRing.setScale(1)
                catchLabel.position = CGPoint(x: playerPosition.x, y: playerPosition.y - 66)
                catchLabel.text = bossCatchPending ? "接住回敬" : "點一下接鏢"
                catchLabel.isHidden = false
                if meaningfulHits == 0 {
                    floatLabel("空氣：滿分", at: CGPoint(x: playerPosition.x, y: playerPosition.y + 72), color: "#FFD5B5")
                }
            }
        case .catching:
            boomerang.position = CGPoint(
                x: playerPosition.x,
                y: playerPosition.y + sin((clock - catchStarted) * 20) * 4
            )
            boomerang.zRotation += CGFloat(delta * 8)
            let remaining = max(0, 1 - (clock - catchStarted) / 0.7)
            catchRing.path = CGPath(
                ellipseIn: CGRect(x: -42 * remaining, y: -42 * remaining, width: 84 * remaining, height: 84 * remaining),
                transform: nil
            )
        }
    }

    private func updateCatchWindow() {
        guard mode == .catching, clock - catchStarted > 0.7 else { return }
        mode = .ready
        combo = 0
        fever = max(0, fever - 25)
        recoveryUntil = clock + 0.65
        bossCatchPending = false
        catchRing.isHidden = true
        catchLabel.isHidden = true
        floatLabel("漏接，手先冷靜", at: CGPoint(x: playerPosition.x, y: playerPosition.y + 75), color: "#FFC1A1")
        impact(.soft)
        if clearPending {
            finishLevel(cleared: true)
        }
    }

    private func boomerangPosition(progress: Double) -> CGPoint {
        let p = CGFloat(progress)
        let wave = sin(.pi * p)
        let loop = sin(.pi * 2 * p)
        return CGPoint(
            x: size.width * 0.5 + throwSide * wave + throwCurve * loop,
            y: playerPosition.y + throwPower * wave + sin(p * .pi * 4) * size.height * 0.008
        )
    }

    private func collideBoomerang(
        from start: CGPoint,
        to end: CGPoint,
        pass: BoomerangPass
    ) {
        for critter in critters where !critter.isResolved {
            guard critter.kind != .wallaby || critter.behavior == .landing else { continue }
            let key = "\(critter.critterID):\(pass.rawValue)"
            guard !hitKeys.contains(key) else { continue }
            let target = CGPoint(x: critter.position.x, y: critter.position.y + 17 * abs(critter.yScale))
            let radius = critter.hitRadius
            guard distance(from: target, toSegmentStart: start, end: end) < radius else { continue }
            hitKeys.insert(key)
            handleHit(critter, pass: pass)
        }
    }

    private func handleHit(_ critter: CritterNode, pass: BoomerangPass) {
        let wasEffective: Bool

        switch critter.kind {
        case .wombat:
            if critter.hitPoints > 1 {
                if pass == .outbound {
                    partialHit(critter, label: "翻肚裝傻")
                    wasEffective = true
                } else {
                    floatLabel("先用去程翻面", at: critter.position, color: "#FFD0B0")
                    wasEffective = false
                }
            } else if pass == .returning, critter.primedThrow == throwID {
                resolve(critter, pass: pass)
                wasEffective = true
            } else {
                wasEffective = false
            }
        case .muscle:
            if pass == .outbound, !critter.isPrimed {
                if critter.behavior == .flex {
                    primeMuscleWeakBack(critter)
                } else {
                    partialHit(critter, label: "笑場露餡")
                }
                wasEffective = true
            } else if pass == .returning, critter.isPrimed, critter.primedThrow == throwID {
                resolve(critter, pass: pass)
                wasEffective = true
            } else {
                floatLabel("正面全是肌肉", at: critter.position, color: "#FFD0B0")
                wasEffective = false
            }
        case .superMuscle:
            wasEffective = handleBossHit(critter, pass: pass)
        default:
            resolve(critter, pass: pass)
            wasEffective = true
        }

        guard wasEffective else { return }
        burst(at: boomerang.position, large: critter.kind == .superMuscle)
        fever = min(100, fever + 11)
        triggerFeverIfNeeded()
        impact(critter.kind == .superMuscle ? .heavy : .medium)
    }

    private func primeMuscleWeakBack(_ critter: CritterNode) {
        registerScoringTarget(critter)
        critter.isPrimed = true
        critter.primedThrow = throwID
        meaningfulHits += 1
        critter.showPrimed()
        floatLabel(
            "正面擋住，背後空了",
            at: critter.position,
            color: "#FFE39A"
        )
    }

    private func partialHit(_ critter: CritterNode, label: String) {
        registerScoringTarget(critter)
        critter.hitPoints = max(1, critter.hitPoints - 1)
        critter.isPrimed = true
        critter.primedThrow = throwID
        meaningfulHits += 1
        let points = GameScoring.partialPoints(combo: combo)
        score += points
        critter.showPrimed()
        floatLabel("\(label) +\(points)", at: critter.position, color: "#FFE39A")
    }

    private func resolve(_ critter: CritterNode, pass: BoomerangPass) {
        registerScoringTarget(critter)
        critter.isResolved = true
        meaningfulHits += 1
        if level.kind != .superMuscle {
            goalCount = min(level.goal, goalCount + 1)
            if goalCount >= level.goal {
                clearPending = true
                endingStarted = clock
            }
        }

        let points = GameScoring.completionPoints(
            kind: critter.kind,
            pass: pass,
            combo: combo,
            isFever: isFeverActive,
            distinctTargetsHit: throwHitCount
        )
        score += points
        floatLabel(
            pass == .returning ? "回程收工 +\(points)" : "轉圈圈 +\(points)",
            at: critter.position,
            color: pass == .returning ? "#FFE08A" : "#FFF2CA"
        )
        critter.resolveAnimation()
    }

    private func handleBossHit(
        _ boss: CritterNode,
        pass: BoomerangPass
    ) -> Bool {
        if boss.hitPoints >= 4 {
            if pass == .outbound {
                registerScoringTarget(boss)
                boss.isPrimed = true
                boss.primedThrow = throwID
                meaningfulHits += 1
                boss.showPrimed()
                floatLabel("背後空了", at: boss.position, color: "#FFE09A")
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
                floatLabel("牠回敬一球", at: boss.position, color: "#FFC69F")
                return true
            }
        } else if goldenCatch {
            if pass == .outbound {
                registerScoringTarget(boss)
                boss.isPrimed = true
                boss.primedThrow = throwID
                meaningfulHits += 1
                boss.showPrimed()
                floatLabel("最後姿勢打開", at: boss.position, color: "#FFF09B")
                return true
            } else if boss.isPrimed, boss.primedThrow == throwID {
                registerScoringTarget(boss)
                goldenCatch = false
                damageBoss(boss, label: "自信歸零")
                return true
            }
        } else {
            floatLabel("先接住一支鏢", at: boss.position, color: "#FFE1B3")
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
        goalCount = min(level.goal, goalCount + 1)
        score += GameScoring.bossPoints(
            combo: combo,
            isFever: isFeverActive
        )
        meaningfulHits += 1
        boss.updateConfidence()
        floatLabel(label, at: CGPoint(x: boss.position.x, y: boss.position.y + 115), color: "#FFE08A")
        if boss.hitPoints <= 0 {
            boss.isResolved = true
            boss.resolveAnimation()
            clearPending = true
            endingStarted = clock
        }
    }

    private var comboMultiplier: Double {
        GameScoring.comboTier(for: combo).multiplier
    }

    private func triggerFeverIfNeeded() {
        guard fever >= 100, !isFeverActive else { return }
        fever = 0
        feverUntil = clock + 6
        nextSpawnAt = clock + 0.1
        floatLabel("沙塵暴！", at: CGPoint(x: size.width * 0.5, y: size.height * 0.7), color: "#FFD46F")
        for _ in 0..<28 {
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
    }

    private func launchBoomerang() {
        guard mode == .aiming || mode == .ready else { return }
        guard endingStarted == nil, clock >= recoveryUntil else { return }

        throwID += 1
        for critter in critters where !critter.isResolved && critter.isPrimed {
            critter.isPrimed = false
            critter.primedThrow = 0
            if critter.kind == .wombat || critter.kind == .muscle {
                critter.hitPoints = critter.maxHitPoints
                critter.clearPrimed()
            }
        }
        mode = .flying
        flightStarted = clock
        flightDuration = isFeverActive ? 0.85 : min(1.12, max(0.9, 1.18 - Double(throwPower) * 0.00022))
        hitKeys.removeAll(keepingCapacity: true)
        scoringTargetIDs.removeAll(keepingCapacity: true)
        throwHitCount = 0
        meaningfulHits = 0
        aimGuide.isHidden = true
        impact(.light)
    }

    private func catchBoomerang() {
        guard mode == .catching else { return }
        let perfect = clock - catchStarted <= 0.38
        mode = .ready
        boomerang.position = playerPosition
        catchRing.isHidden = true
        catchLabel.isHidden = true

        if let boss = critters.first(where: { $0.kind == .superMuscle && !$0.isResolved }),
           bossCatchPending {
            bossCatchPending = false
            damageBoss(boss, label: perfect ? "完美接回敬" : "接住了")
            burst(at: boss.position, large: true)
        } else if let boss = critters.first(where: { $0.kind == .superMuscle && !$0.isResolved }),
                  boss.hitPoints == 1,
                  !goldenCatch {
            goldenCatch = true
            boomerang.strokeColor = UIColor(hex: "#FFD45F")
            boomerang.glowWidth = 8
            floatLabel("金色接鏢充能", at: CGPoint(x: playerPosition.x, y: playerPosition.y + 80), color: "#FFF09B")
        }

        if meaningfulHits > 0 {
            combo += 1
            bestCombo = max(bestCombo, combo)
            fever = min(100, fever + (perfect ? 18 : 9))
            let bonus = GameScoring.catchPoints(
                combo: combo,
                didHitDuringThrow: true,
                isPerfect: perfect
            )
            score += bonus
            floatLabel(
                perfect ? "完美接鏢 +\(bonus)" : "接住 +\(bonus)",
                at: CGPoint(x: playerPosition.x, y: playerPosition.y + 74),
                color: perfect ? "#FFE39A" : "#FFF2CF"
            )
        }
        triggerFeverIfNeeded()
        impact(perfect ? .rigid : .soft)
        if clearPending {
            finishLevel(cleared: true)
        }
    }

    private func finishLevel(cleared: Bool) {
        guard !hasFinished else { return }
        hasFinished = true
        isPaused = true
        let stars = level.stars(score: score, cleared: cleared)
        let result = GameResult(
            levelID: level.id,
            score: score,
            stars: stars,
            isCleared: cleared,
            bestCombo: bestCombo,
            bestThrow: bestThrow,
            goalCount: goalCount
        )
        gameDelegate?.gameScene(self, didFinish: result)
    }

    private func publishHUD(force: Bool = false) {
        guard force || clock - lastHUDUpdate >= 0.08 else { return }
        lastHUDUpdate = clock
        let remaining = max(0, Int(ceil(level.duration - elapsed)))
        let hint: String
        if recoveryUntil > clock {
            hint = "手先冷靜"
        } else if mode == .catching {
            hint = bossCatchPending ? "接住回敬" : "點一下接鏢"
        } else if level.kind == .superMuscle, bossSpawned {
            hint = bossHint
        } else {
            hint = level.mechanic
        }
        gameDelegate?.gameScene(
            self,
            didUpdate: GameHUDSnapshot(
                score: score,
                remaining: remaining,
                goalCount: goalCount,
                goal: level.goal,
                comboMultiplier: comboMultiplier,
                fever: isFeverActive ? 100 : fever,
                hint: hint,
                isUrgent: remaining <= 10
            )
        )
    }

    private var bossHint: String {
        guard let boss = critters.first(where: { $0.kind == .superMuscle && !$0.isResolved }) else {
            return "頭目正在整理肌肉"
        }
        if boss.hitPoints >= 4 {
            return "去程開姿勢，回程繞背"
        }
        if boss.hitPoints >= 2 {
            return "碰到後，接住回敬"
        }
        return goldenCatch ? "金鏢去程開姿勢，回程收工" : "先接住一支鏢充能"
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !hasFinished else { return }
        if mode == .catching {
            catchBoomerang()
            return
        }
        guard mode == .ready, endingStarted == nil, clock >= recoveryUntil else { return }
        aimStart = touch.location(in: self)
        aimPoint = aimStart
        mode = .aiming
        aimGuide.isHidden = false
        updateAimGuide()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard mode == .aiming, let touch = touches.first else { return }
        aimPoint = touch.location(in: self)
        updateAimGuide()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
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
            aimGuide.isHidden = true
            floatLabel("往上拖，再放手", at: CGPoint(x: playerPosition.x, y: playerPosition.y + 70), color: "#FFF0C9")
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if mode == .aiming {
            mode = .ready
            aimGuide.isHidden = true
        }
    }

    private func updateThrowParameters(dx: CGFloat, dy: CGFloat, distance: CGFloat) {
        throwPower = min(size.height * 0.62, max(size.height * 0.26, dy * 1.25 + distance * 0.22))
        throwSide = min(size.width * 0.42, max(-size.width * 0.42, dx * 2.15))
        let sign: CGFloat = dx >= 0 ? 1 : -1
        throwCurve = sign * min(size.width * 0.17, max(size.width * 0.055, abs(dx) * 0.42 + size.width * 0.055))
    }

    private func updateAimGuide() {
        let dx = aimPoint.x - aimStart.x
        let dy = max(0, aimPoint.y - aimStart.y)
        let distance = hypot(dx, aimPoint.y - aimStart.y)
        updateThrowParameters(dx: dx, dy: dy, distance: distance)
        let path = CGMutablePath()
        for index in 0...28 {
            let point = boomerangPosition(progress: Double(index) / 28)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        aimGuide.path = path
    }

    private func burst(at point: CGPoint, large: Bool) {
        let palette = ["#FFD36E", "#FFF2BD", "#E87445", "#7DC0A4"]
        for index in 0..<(large ? 24 : 14) {
            let radius = CGFloat.random(in: 2...(large ? 7 : 5))
            let node: SKShapeNode
            if index.isMultiple(of: 3) {
                node = SKShapeNode(path: starPath(radius: radius * 1.7))
            } else {
                node = SKShapeNode(circleOfRadius: radius)
            }
            node.fillColor = UIColor(hex: palette.randomElement() ?? "#FFD36E")
            node.strokeColor = .clear
            node.position = point
            node.zPosition = 38
            effectsLayer.addChild(node)
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 45...(large ? 250 : 180))
            let vector = CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
            node.run(.sequence([
                .group([
                    .moveBy(x: vector.dx * 0.55, y: vector.dy * 0.55, duration: 0.55),
                    .rotate(byAngle: CGFloat.random(in: -3...3), duration: 0.55),
                    .fadeOut(withDuration: 0.55)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func floatLabel(_ text: String, at point: CGPoint, color: String) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = min(23, max(16, size.width * 0.045))
        label.fontColor = UIColor(hex: color)
        label.position = CGPoint(x: point.x, y: point.y + 70)
        label.zPosition = 45
        effectsLayer.addChild(label)
        label.run(.sequence([
            .group([
                .moveBy(x: 0, y: 36, duration: 0.85),
                .fadeOut(withDuration: 0.85)
            ]),
            .removeFromParent()
        ]))
    }

    private func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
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
    let kind: CritterKind
    let maxHitPoints: Int
    var hitPoints: Int
    var baseY: CGFloat = 0
    var direction: CGFloat = 1
    var moveSpeed: CGFloat
    var behavior: Behavior = .idle
    var behaviorStarted: TimeInterval = 0
    var isPrimed = false
    var primedThrow = 0
    var isResolved = false

    private let body = SKNode()
    private let statusLayer = SKNode()
    private var confidenceNodes: [SKShapeNode] = []
    private var primedRing: SKShapeNode?

    init(id: Int, kind: CritterKind) {
        critterID = id
        self.kind = kind
        maxHitPoints = kind.hitPoints
        hitPoints = kind.hitPoints
        moveSpeed = kind == .wallaby ? CGFloat.random(in: 54...72) : CGFloat.random(in: 11...25)
        super.init()
        buildArt()
    }

    required init?(coder aDecoder: NSCoder) {
        nil
    }

    var hitRadius: CGFloat {
        switch kind {
        case .superMuscle: return 82
        case .wombat: return 38
        case .wallaby: return 34
        default: return 37
        }
    }

    func beginBehavior(at clock: TimeInterval) {
        behaviorStarted = clock
        switch kind {
        case .wallaby:
            behavior = .telegraph
            body.alpha = 0.18
        case .muscle, .superMuscle:
            behavior = .flex
        default:
            behavior = .idle
        }
    }

    func updateBehavior(clock: TimeInterval, delta: TimeInterval, sceneWidth: CGFloat) {
        let age = clock - behaviorStarted
        switch kind {
        case .wallaby:
            if behavior == .telegraph, age >= 0.38 {
                behavior = .sprint
                behaviorStarted = clock
                body.alpha = 1
            } else if behavior == .sprint {
                position.x += direction * moveSpeed * 3.2 * delta
                if age >= 0.9 {
                    behavior = .landing
                    behaviorStarted = clock
                    run(.sequence([.scaleY(to: kind.baseScale * 0.86, duration: 0.08), .scaleY(to: kind.baseScale, duration: 0.12)]))
                }
            } else if behavior == .landing, age >= 0.24 {
                behavior = .telegraph
                behaviorStarted = clock
                direction *= -1
                xScale = direction * kind.baseScale
                body.alpha = 0.18
            }
        case .muscle:
            if behavior == .flex, age >= 0.65 {
                behavior = .idle
                behaviorStarted = clock
                body.run(.scale(to: 0.97, duration: 0.12))
            } else if behavior == .idle, age >= 0.72 {
                behavior = .flex
                behaviorStarted = clock
                body.run(.scale(to: 1.04, duration: 0.12))
            }
        case .superMuscle:
            behavior = .flex
        default:
            if !(kind == .wombat && isPrimed) {
                position.x += direction * moveSpeed * delta
            }
        }

        let margin = min(sceneWidth * 0.28, 62 * abs(xScale))
        if position.x < margin || position.x > sceneWidth - margin {
            direction *= -1
            xScale = direction * kind.baseScale
            position.x = min(sceneWidth - margin, max(margin, position.x))
            if kind != .wallaby || behavior != .sprint {
                behaviorStarted = clock
            }
        }
        if kind == .wombat, isPrimed {
            position.y = baseY
        } else {
            position.y = baseY
                + sin(clock * 2.5 + Double(critterID)) * 4 * abs(yScale)
        }
    }

    func showPrimed() {
        clearPrimed()
        let ring = SKShapeNode(circleOfRadius: kind == .superMuscle ? 52 : 42)
        ring.strokeColor = UIColor(hex: "#FFD778")
        ring.lineWidth = 3
        ring.glowWidth = 4
        ring.zPosition = 20
        statusLayer.addChild(ring)
        ring.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.35, duration: 0.28),
            .fadeAlpha(to: 1, duration: 0.28)
        ])))
        primedRing = ring
        if kind == .wombat {
            body.run(
                .rotate(
                    toAngle: .pi,
                    duration: 0.16,
                    shortestUnitArc: true
                ),
                withKey: "primedPose"
            )
        }
    }

    func clearPrimed() {
        primedRing?.removeFromParent()
        primedRing = nil
        if kind == .wombat {
            body.removeAction(forKey: "primedPose")
            body.run(
                .rotate(
                    toAngle: 0,
                    duration: 0.12,
                    shortestUnitArc: true
                ),
                withKey: "primedPose"
            )
        }
    }

    func updateConfidence() {
        guard kind == .superMuscle else { return }
        for (index, pip) in confidenceNodes.enumerated() {
            pip.fillColor = index < hitPoints
                ? UIColor(hex: "#FFD36E")
                : UIColor.white.withAlphaComponent(0.16)
        }
    }

    func resolveAnimation() {
        clearPrimed()
        drawDizzyEyes()
        let spin = direction * CGFloat.random(in: 0.5...1.2)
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

    private func buildArt() {
        addChild(body)
        addChild(statusLayer)
        if kind == .wombat {
            buildWombat()
        } else {
            buildKangaroo()
        }
        if kind == .superMuscle {
            buildConfidence()
        }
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
            let center = CGPoint(x: side * 7, y: kind == .wombat ? 8 : 52)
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

private extension CritterKind {
    var hitPoints: Int {
        switch self {
        case .wombat, .muscle: return 2
        case .superMuscle: return 5
        default: return 1
        }
    }

    var baseScale: CGFloat {
        switch self {
        case .wombat: return 0.92
        case .wallaby: return 0.72
        case .muscle: return 1.08
        case .superMuscle: return 1.38
        case .kangaroo: return 0.9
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
