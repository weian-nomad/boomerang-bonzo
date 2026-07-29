import Foundation

enum RoadBadgeKind: String, Codable, CaseIterable, Hashable, Sendable {
    case completion
    case technique
    case mastery

    static func grandfathered(fromStars stars: Int) -> Set<RoadBadgeKind> {
        switch min(3, max(0, stars)) {
        case 3:
            [.completion, .technique, .mastery]
        case 2:
            [.completion, .technique]
        case 1:
            [.completion]
        default:
            []
        }
    }
}

enum RoadBadgeCosmeticID: String, Codable, CaseIterable, Sendable {
    case eucalyptusTrail
    case redDustParticles
    case chromeBoomerang
    case nightTourMap
    case trueBonzoFrame
}

struct RoadBadgeCosmeticDefinition: Identifiable, Equatable, Sendable {
    let id: RoadBadgeCosmeticID
    let threshold: Int
    let name: String
}

enum RoadBadgeCosmeticCatalog {
    static let all: [RoadBadgeCosmeticDefinition] = [
        RoadBadgeCosmeticDefinition(
            id: .eucalyptusTrail,
            threshold: 18,
            name: "桉樹綠尾跡"
        ),
        RoadBadgeCosmeticDefinition(
            id: .redDustParticles,
            threshold: 45,
            name: "紅土粒子"
        ),
        RoadBadgeCosmeticDefinition(
            id: .chromeBoomerang,
            threshold: 81,
            name: "鍍鉻鏢"
        ),
        RoadBadgeCosmeticDefinition(
            id: .nightTourMap,
            threshold: 120,
            name: "夜間巡迴地圖"
        ),
        RoadBadgeCosmeticDefinition(
            id: .trueBonzoFrame,
            threshold: 162,
            name: "True Bonzo 金框"
        ),
    ]
}

struct LevelRecord: Codable, Equatable, Sendable {
    var bestScore: Int
    var stars: Int
    var clears: Int
    var earnedBadges: Set<RoadBadgeKind>
    var bestMetrics: RunMetrics

    init(
        bestScore: Int = 0,
        stars: Int = 0,
        clears: Int = 0,
        earnedBadges: Set<RoadBadgeKind>? = nil,
        bestMetrics: RunMetrics = RunMetrics()
    ) {
        self.bestScore = bestScore
        self.stars = stars
        self.clears = clears
        self.earnedBadges = earnedBadges
            ?? RoadBadgeKind.grandfathered(fromStars: stars)
        self.bestMetrics = bestMetrics
    }

    private enum CodingKeys: String, CodingKey {
        case bestScore
        case stars
        case clears
        case earnedBadges
        case bestMetrics
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bestScore = try container.decodeIfPresent(Int.self, forKey: .bestScore) ?? 0
        stars = try container.decodeIfPresent(Int.self, forKey: .stars) ?? 0
        clears = try container.decodeIfPresent(Int.self, forKey: .clears) ?? 0
        earnedBadges = try container.decodeIfPresent(
            Set<RoadBadgeKind>.self,
            forKey: .earnedBadges
        ) ?? RoadBadgeKind.grandfathered(fromStars: stars)
        bestMetrics = try container.decodeIfPresent(
            RunMetrics.self,
            forKey: .bestMetrics
        ) ?? RunMetrics()
    }

    var isCompleted: Bool {
        clears > 0 || stars > 0 || earnedBadges.contains(.completion)
    }

    func merged(with other: LevelRecord) -> LevelRecord {
        LevelRecord(
            bestScore: max(bestScore, other.bestScore),
            stars: max(stars, other.stars),
            clears: clears > Int.max - other.clears
                ? Int.max
                : clears + other.clears,
            earnedBadges: earnedBadges.union(other.earnedBadges),
            bestMetrics: bestMetrics.mergedBest(with: other.bestMetrics)
        )
    }
}

struct CampaignProgress: Codable, Equatable, Sendable {
    static let schemaVersion = 3
    static let levelsPerChapter = 6

    var version: Int
    var records: [Int: LevelRecord]

    init(
        version: Int = CampaignProgress.schemaVersion,
        records: [Int: LevelRecord] = [:]
    ) {
        self.version = version
        self.records = records
    }

    func record(for levelID: Int) -> LevelRecord {
        records[levelID] ?? LevelRecord()
    }

    var earnedBadgeCount: Int {
        min(
            LevelDefinition.all.count * RoadBadgeKind.allCases.count,
            LevelDefinition.all.reduce(into: 0) { total, level in
                total += record(for: level.id).earnedBadges.count
            }
        )
    }

    var unlockedCosmetics: Set<RoadBadgeCosmeticID> {
        Set(
            RoadBadgeCosmeticCatalog.all.compactMap { cosmetic in
                earnedBadgeCount >= cosmetic.threshold
                    ? cosmetic.id
                    : nil
            }
        )
    }

    func isUnlocked(levelID: Int) -> Bool {
        guard LevelDefinition.level(id: levelID) != nil else { return false }
        if levelID == LevelDefinition.all.first?.id { return true }

        let zeroBasedIndex = levelID - 1
        let positionInChapter = zeroBasedIndex % CampaignProgress
            .levelsPerChapter
        if positionInChapter == 0 {
            let previousChapterBossID = levelID - 1
            return record(for: previousChapterBossID).isCompleted
        }

        let chapterFirstLevelID = levelID - positionInChapter
        if chapterFirstLevelID > 1 {
            let previousChapterBossID = chapterFirstLevelID - 1
            guard record(for: previousChapterBossID).isCompleted else {
                return false
            }
        }
        return record(for: levelID - 1).isCompleted
    }

    @discardableResult
    mutating func recordResult(
        levelID: Int,
        score: Int,
        cleared: Bool,
        metrics: RunMetrics = RunMetrics(),
        earnedBadges: Set<RoadBadgeKind> = []
    ) -> Int {
        guard
            cleared,
            let level = LevelDefinition.level(id: levelID)
        else {
            return 0
        }

        let safeScore = max(0, score)
        let earnedStars = level.stars(score: safeScore, cleared: true)
        let previous = record(for: levelID)
        var updatedBadges = previous.earnedBadges.union(earnedBadges)
        updatedBadges.insert(.completion)
        records[levelID] = LevelRecord(
            bestScore: max(previous.bestScore, safeScore),
            stars: max(previous.stars, earnedStars),
            clears: previous.clears == Int.max
                ? Int.max
                : previous.clears + 1,
            earnedBadges: updatedBadges,
            bestMetrics: previous.bestMetrics.mergedBest(
                with: metrics.sanitized()
            )
        )
        return earnedStars
    }

    @discardableResult
    mutating func recordResult(
        _ result: GameResult,
        earnedBadges: Set<RoadBadgeKind> = []
    ) -> Int {
        recordResult(
            levelID: result.levelID,
            score: result.score,
            cleared: result.isCleared,
            metrics: result.metrics,
            earnedBadges: earnedBadges
        )
    }

    private enum CodingKeys: String, CodingKey {
        case version
        case records
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 0

        if let stringRecords = try? container.decode(
            [String: LevelRecord].self,
            forKey: .records
        ) {
            records = Dictionary(
                uniqueKeysWithValues: stringRecords.compactMap { key, value in
                    guard let levelID = Int(key) else { return nil }
                    return (levelID, value)
                }
            )
        } else {
            records = (
                try? container.decode([Int: LevelRecord].self, forKey: .records)
            ) ?? [:]
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        let stringRecords = Dictionary(
            uniqueKeysWithValues: records.map { (String($0.key), $0.value) }
        )
        try container.encode(stringRecords, forKey: .records)
    }

    fileprivate func sanitized() -> CampaignProgress {
        var cleanRecords: [Int: LevelRecord] = [:]

        for (levelID, record) in records {
            guard LevelDefinition.level(id: levelID) != nil else { continue }
            let bestScore = max(0, record.bestScore)
            let clears = max(0, record.clears)
            let clampedStars = min(3, max(0, record.stars))
            var badges = record.earnedBadges
            if clears > 0 || clampedStars > 0 || !badges.isEmpty {
                badges.insert(.completion)
            }
            let stars = max(clampedStars, badges.count)

            cleanRecords[levelID] = LevelRecord(
                bestScore: bestScore,
                stars: stars,
                clears: max(clears, badges.isEmpty ? 0 : 1),
                earnedBadges: badges,
                bestMetrics: record.bestMetrics.sanitized()
            )
        }

        return CampaignProgress(records: cleanRecords)
    }

    fileprivate func migratedFromV2() -> CampaignProgress {
        var migratedRecords: [Int: LevelRecord] = [:]

        for (legacyLevelID, legacyRecord) in records {
            let destinationLevelID = legacyLevelID == 5 ? 6 : legacyLevelID
            let grandfathered = LevelRecord(
                bestScore: legacyRecord.bestScore,
                stars: legacyRecord.stars,
                clears: legacyRecord.clears,
                earnedBadges: legacyRecord.earnedBadges.union(
                    RoadBadgeKind.grandfathered(
                        fromStars: legacyRecord.stars
                    )
                ),
                bestMetrics: legacyRecord.bestMetrics
            )
            if let existing = migratedRecords[destinationLevelID] {
                migratedRecords[destinationLevelID] = existing.merged(
                    with: grandfathered
                )
            } else {
                migratedRecords[destinationLevelID] = grandfathered
            }

            if legacyLevelID == 5, legacyRecord.isCompleted {
                let bridgeRecord = LevelRecord(
                    bestScore: 0,
                    stars: 1,
                    clears: 1,
                    earnedBadges: [.completion]
                )
                if let existing = migratedRecords[5] {
                    migratedRecords[5] = existing.merged(with: bridgeRecord)
                } else {
                    migratedRecords[5] = bridgeRecord
                }
            }
        }

        return CampaignProgress(records: migratedRecords).sanitized()
    }
}

struct CampaignProgressStore {
    static let storageKey = "boomerang_campaign_v3"
    static let legacyV2StorageKey = "boomerang_campaign_v2"

    private let userDefaults: UserDefaults
    private let key: String
    private let legacyV2Key: String

    init(
        userDefaults: UserDefaults = .standard,
        key: String = CampaignProgressStore.storageKey,
        legacyV2Key: String = CampaignProgressStore.legacyV2StorageKey
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.legacyV2Key = legacyV2Key
    }

    func load() -> CampaignProgress {
        if
            let data = userDefaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(CampaignProgress.self, from: data),
            decoded.version == CampaignProgress.schemaVersion
        {
            return decoded.sanitized()
        }

        guard
            let legacyData = userDefaults.data(forKey: legacyV2Key),
            let legacy = try? JSONDecoder().decode(
                CampaignProgress.self,
                from: legacyData
            ),
            legacy.version == 2
        else {
            return CampaignProgress()
        }

        let migrated = legacy.migratedFromV2()
        save(migrated)
        return migrated
    }

    func save(_ progress: CampaignProgress) {
        let normalized = progress.sanitized()
        guard let data = try? JSONEncoder().encode(normalized) else { return }
        userDefaults.set(data, forKey: key)
    }
}
