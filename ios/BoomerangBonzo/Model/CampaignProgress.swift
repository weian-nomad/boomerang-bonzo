import Foundation

struct LevelRecord: Codable, Equatable, Sendable {
    var bestScore: Int
    var stars: Int
    var clears: Int

    init(bestScore: Int = 0, stars: Int = 0, clears: Int = 0) {
        self.bestScore = bestScore
        self.stars = stars
        self.clears = clears
    }

    private enum CodingKeys: String, CodingKey {
        case bestScore
        case stars
        case clears
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        bestScore = try container.decodeIfPresent(Int.self, forKey: .bestScore) ?? 0
        stars = try container.decodeIfPresent(Int.self, forKey: .stars) ?? 0
        clears = try container.decodeIfPresent(Int.self, forKey: .clears) ?? 0
    }
}

struct CampaignProgress: Codable, Equatable, Sendable {
    static let schemaVersion = 2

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

    func isUnlocked(levelID: Int) -> Bool {
        guard LevelDefinition.level(id: levelID) != nil else { return false }
        if levelID == LevelDefinition.all.first?.id { return true }
        return record(for: levelID - 1).stars > 0
    }

    @discardableResult
    mutating func recordResult(levelID: Int, score: Int, cleared: Bool) -> Int {
        guard
            cleared,
            let level = LevelDefinition.level(id: levelID)
        else {
            return 0
        }

        let safeScore = max(0, score)
        let earnedStars = level.stars(score: safeScore, cleared: true)
        let previous = record(for: levelID)
        records[levelID] = LevelRecord(
            bestScore: max(previous.bestScore, safeScore),
            stars: max(previous.stars, earnedStars),
            clears: previous.clears + 1
        )
        return earnedStars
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
            guard let level = LevelDefinition.level(id: levelID) else { continue }
            let bestScore = max(0, record.bestScore)
            let clears = max(0, record.clears)
            let clampedStars = min(3, max(0, record.stars))
            let starsFromScore = clears > 0
                ? level.stars(score: bestScore, cleared: true)
                : 0
            let stars = max(clampedStars, starsFromScore)

            cleanRecords[levelID] = LevelRecord(
                bestScore: bestScore,
                stars: stars,
                clears: max(clears, stars > 0 ? 1 : 0)
            )
        }

        return CampaignProgress(records: cleanRecords)
    }
}

struct CampaignProgressStore {
    static let storageKey = "boomerang_campaign_v2"

    private let userDefaults: UserDefaults
    private let key: String

    init(
        userDefaults: UserDefaults = .standard,
        key: String = CampaignProgressStore.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    func load() -> CampaignProgress {
        guard
            let data = userDefaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(CampaignProgress.self, from: data),
            decoded.version == CampaignProgress.schemaVersion
        else {
            return CampaignProgress()
        }

        return decoded.sanitized()
    }

    func save(_ progress: CampaignProgress) {
        let normalized = progress.sanitized()
        guard let data = try? JSONEncoder().encode(normalized) else { return }
        userDefaults.set(data, forKey: key)
    }
}
