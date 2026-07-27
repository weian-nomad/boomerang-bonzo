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

    static func comboTier(for combo: Int) -> ComboTier {
        switch max(0, combo) {
        case 0 ... 2: .steady
        case 3 ... 5: .warm
        case 6 ... 8: .hot
        default: .ridiculous
        }
    }

    static func hitPoints(
        basePoints: Int,
        pass: BoomerangPass,
        combo: Int,
        isFever: Bool,
        targetsHit: Int = 1,
        isPartial: Bool = false
    ) -> Int {
        let base = isPartial ? partialHitPoints : max(0, basePoints)
        let comboMultiplier = comboTier(for: combo).multiplier
        let fever = isFever ? feverMultiplier : 1
        let multiplied = Double(base) * pass.multiplier * comboMultiplier * fever
        let extraTargets = max(0, targetsHit - 1)
        return Int(multiplied.rounded()) + extraTargets * multiTargetBonus
    }

    static func catchPoints(
        combo: Int,
        didHitDuringThrow: Bool,
        isPerfect: Bool
    ) -> Int {
        guard didHitDuringThrow else { return 0 }
        let base = isPerfect ? 160 : 80
        return Int((Double(base) * comboTier(for: combo).multiplier).rounded())
    }
}
