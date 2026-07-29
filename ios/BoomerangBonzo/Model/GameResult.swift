import Foundation

struct RunMetrics: Codable, Equatable, Sendable {
    var outboundHits: Int
    var returnHits: Int
    var weakpointHits: Int
    var perfectCatches: Int
    var missedCatches: Int
    var protectedHits: Int
    var maxCombo: Int
    var catchRate: Double
    var collectedCollectibleIDs: Set<String>

    init(
        outboundHits: Int = 0,
        returnHits: Int = 0,
        weakpointHits: Int = 0,
        perfectCatches: Int = 0,
        missedCatches: Int = 0,
        protectedHits: Int = 0,
        maxCombo: Int = 0,
        catchRate: Double = 0,
        collectedCollectibleIDs: Set<String> = []
    ) {
        self.outboundHits = outboundHits
        self.returnHits = returnHits
        self.weakpointHits = weakpointHits
        self.perfectCatches = perfectCatches
        self.missedCatches = missedCatches
        self.protectedHits = protectedHits
        self.maxCombo = maxCombo
        self.catchRate = catchRate
        self.collectedCollectibleIDs = collectedCollectibleIDs
    }

    private enum CodingKeys: String, CodingKey {
        case outboundHits
        case returnHits
        case weakpointHits
        case perfectCatches
        case missedCatches
        case protectedHits
        case maxCombo
        case catchRate
        case collectedCollectibleIDs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        outboundHits = try container.decodeIfPresent(
            Int.self,
            forKey: .outboundHits
        ) ?? 0
        returnHits = try container.decodeIfPresent(
            Int.self,
            forKey: .returnHits
        ) ?? 0
        weakpointHits = try container.decodeIfPresent(
            Int.self,
            forKey: .weakpointHits
        ) ?? 0
        perfectCatches = try container.decodeIfPresent(
            Int.self,
            forKey: .perfectCatches
        ) ?? 0
        missedCatches = try container.decodeIfPresent(
            Int.self,
            forKey: .missedCatches
        ) ?? 0
        protectedHits = try container.decodeIfPresent(
            Int.self,
            forKey: .protectedHits
        ) ?? 0
        maxCombo = try container.decodeIfPresent(
            Int.self,
            forKey: .maxCombo
        ) ?? 0
        catchRate = try container.decodeIfPresent(
            Double.self,
            forKey: .catchRate
        ) ?? 0
        collectedCollectibleIDs = try container.decodeIfPresent(
            Set<String>.self,
            forKey: .collectedCollectibleIDs
        ) ?? []
    }

    func mergedBest(with other: RunMetrics) -> RunMetrics {
        RunMetrics(
            outboundHits: max(outboundHits, other.outboundHits),
            returnHits: max(returnHits, other.returnHits),
            weakpointHits: max(weakpointHits, other.weakpointHits),
            perfectCatches: max(perfectCatches, other.perfectCatches),
            missedCatches: max(missedCatches, other.missedCatches),
            protectedHits: max(protectedHits, other.protectedHits),
            maxCombo: max(maxCombo, other.maxCombo),
            catchRate: max(catchRate, other.catchRate),
            collectedCollectibleIDs: collectedCollectibleIDs
                .union(other.collectedCollectibleIDs)
        )
    }

    func sanitized() -> RunMetrics {
        RunMetrics(
            outboundHits: max(0, outboundHits),
            returnHits: max(0, returnHits),
            weakpointHits: max(0, weakpointHits),
            perfectCatches: max(0, perfectCatches),
            missedCatches: max(0, missedCatches),
            protectedHits: max(0, protectedHits),
            maxCombo: max(0, maxCombo),
            catchRate: catchRate.isFinite
                ? min(1, max(0, catchRate))
                : 0,
            collectedCollectibleIDs: Set(
                collectedCollectibleIDs.compactMap { rawID in
                    let id = rawID.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                    return id.isEmpty ? nil : id
                }
            )
        )
    }
}

struct GameResult: Equatable, Sendable {
    let levelID: Int
    let score: Int
    let stars: Int
    let isCleared: Bool
    let bestCombo: Int
    let bestThrow: Int
    let goalCount: Int
    let metrics: RunMetrics

    init(
        levelID: Int,
        score: Int,
        stars: Int,
        isCleared: Bool,
        bestCombo: Int,
        bestThrow: Int,
        goalCount: Int,
        metrics: RunMetrics? = nil
    ) {
        self.levelID = levelID
        self.score = score
        self.stars = stars
        self.isCleared = isCleared
        self.bestCombo = bestCombo
        self.bestThrow = bestThrow
        self.goalCount = goalCount
        var resolvedMetrics = metrics ?? RunMetrics()
        resolvedMetrics.maxCombo = max(
            resolvedMetrics.maxCombo,
            max(0, bestCombo)
        )
        self.metrics = resolvedMetrics.sanitized()
    }
}
