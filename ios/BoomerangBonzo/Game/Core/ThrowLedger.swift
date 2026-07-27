import Foundation

enum BoomerangPass: String, Equatable, Sendable {
    case outbound
    case returning
}

enum ThrowHitKind: Equatable, Sendable {
    case outbound
    case returning
    case weakpoint

    var basePoints: Int {
        switch self {
        case .outbound:
            100
        case .returning:
            150
        case .weakpoint:
            200
        }
    }
}

struct ThrowHitAward: Equatable, Sendable {
    let basePoints: Int
    let distinctTargetBonus: Int
    let totalPoints: Int
    let distinctTargetCount: Int
    let isNewDistinctTarget: Bool
}

enum ThrowSettlementOutcome: Equatable, Sendable {
    case caught
    case missed
}

struct ThrowSettlement: Equatable, Sendable {
    let outcome: ThrowSettlementOutcome
    let committedPoints: Int
    let discardedPoints: Int
    let bankedScore: Int
    let combo: Int
}

/// Owns the score transaction for one throw at a time.
///
/// Hits enter `pendingScore`. A catch commits that pending score to
/// `bankedScore`; a miss discards it and resets the combo.
struct ThrowLedger: Equatable, Sendable {
    static let distinctTargetBonus = 100
    static let firstBonusTargetOrdinal = 3

    private(set) var bankedScore: Int
    private(set) var pendingScore: Int
    private(set) var combo: Int
    private(set) var distinctTargetCount: Int

    private var distinctTargetIDs: Set<String>

    init(
        bankedScore: Int = 0,
        combo: Int = 0
    ) {
        self.bankedScore = max(0, bankedScore)
        pendingScore = 0
        self.combo = max(0, combo)
        distinctTargetCount = 0
        distinctTargetIDs = []
    }

    @discardableResult
    mutating func recordHit(
        targetID: String,
        kind: ThrowHitKind
    ) -> ThrowHitAward {
        let normalizedID = targetID.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let isNewDistinctTarget: Bool

        if normalizedID.isEmpty {
            isNewDistinctTarget = false
        } else {
            isNewDistinctTarget = distinctTargetIDs.insert(normalizedID).inserted
            distinctTargetCount = distinctTargetIDs.count
        }

        let bonus = isNewDistinctTarget
            && distinctTargetCount >= Self.firstBonusTargetOrdinal
            ? Self.distinctTargetBonus
            : 0
        let total = saturatingAdd(kind.basePoints, bonus)
        pendingScore = saturatingAdd(pendingScore, total)

        return ThrowHitAward(
            basePoints: kind.basePoints,
            distinctTargetBonus: bonus,
            totalPoints: total,
            distinctTargetCount: distinctTargetCount,
            isNewDistinctTarget: isNewDistinctTarget
        )
    }

    @discardableResult
    mutating func commitCaughtThrow() -> ThrowSettlement {
        let committed = pendingScore
        bankedScore = saturatingAdd(bankedScore, committed)
        if committed > 0 {
            combo = saturatingAdd(combo, 1)
        }
        resetThrow()

        return ThrowSettlement(
            outcome: .caught,
            committedPoints: committed,
            discardedPoints: 0,
            bankedScore: bankedScore,
            combo: combo
        )
    }

    @discardableResult
    mutating func discardMissedThrow() -> ThrowSettlement {
        let discarded = pendingScore
        combo = 0
        resetThrow()

        return ThrowSettlement(
            outcome: .missed,
            committedPoints: 0,
            discardedPoints: discarded,
            bankedScore: bankedScore,
            combo: combo
        )
    }

    private mutating func resetThrow() {
        pendingScore = 0
        distinctTargetIDs.removeAll(keepingCapacity: true)
        distinctTargetCount = 0
    }

    private func saturatingAdd(_ left: Int, _ right: Int) -> Int {
        guard right > 0 else { return left }
        return left > Int.max - right ? Int.max : left + right
    }
}
