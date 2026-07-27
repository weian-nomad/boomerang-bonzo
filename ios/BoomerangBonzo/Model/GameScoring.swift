import Foundation

enum BoomerangPass: String, Codable, Sendable {
    case outbound
    case returning

    var multiplier: Double {
        switch self {
        case .outbound: 1
        case .returning: 1.25
        }
    }
}

enum ComboTier: Int, CaseIterable, Sendable {
    case steady
    case warm
    case hot
    case ridiculous

    var multiplier: Double {
        switch self {
        case .steady: 1
        case .warm: 1.25
        case .hot: 1.5
        case .ridiculous: 2
        }
    }
}

enum GameScoring {
    static let partialHitPoints = 25
    static let multiTargetBonus = 40
    static let feverMultiplier = 1.5
    static let catchBasePoints = 35
    static let perfectCatchBasePoints = 70
    static let bossConfidencePoints = 1_500

    static func comboTier(for combo: Int) -> ComboTier {
        switch max(0, combo) {
        case 0 ... 2: .steady
        case 3 ... 5: .warm
        case 6 ... 8: .hot
        default: .ridiculous
        }
    }

    static func completionBasePoints(for kind: CritterKind) -> Int {
        switch kind {
        case .wombat, .wallaby: 400
        case .muscle: 800
        case .superMuscle: bossConfidencePoints
        case .kangaroo: 100
        }
    }

    static func completionPoints(
        kind: CritterKind,
        pass: BoomerangPass,
        combo: Int,
        isFever: Bool,
        distinctTargetsHit: Int
    ) -> Int {
        let base = Double(completionBasePoints(for: kind)) * pass.multiplier
        let additionalTargets = max(0, distinctTargetsHit - 1)
        let multi = Double(additionalTargets * multiTargetBonus)
        let comboMultiplier = comboTier(for: combo).multiplier
        let fever = isFever ? feverMultiplier : 1
        return Int(((base + multi) * comboMultiplier * fever).rounded())
    }

    static func partialPoints(combo: Int) -> Int {
        Int((
            Double(partialHitPoints) * comboTier(for: combo).multiplier
        ).rounded())
    }

    static func bossPoints(combo: Int, isFever: Bool) -> Int {
        let fever = isFever ? feverMultiplier : 1
        return Int((
            Double(bossConfidencePoints)
                * comboTier(for: combo).multiplier
                * fever
        ).rounded())
    }

    static func catchPoints(
        combo: Int,
        didHitDuringThrow: Bool,
        isPerfect: Bool
    ) -> Int {
        guard didHitDuringThrow else { return 0 }
        let base = isPerfect ? perfectCatchBasePoints : catchBasePoints
        return Int((Double(base) * comboTier(for: combo).multiplier).rounded())
    }
}
