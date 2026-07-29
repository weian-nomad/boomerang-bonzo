import Foundation

enum TourBoomerangID: String, Codable, CaseIterable, Sendable {
    case redgumClassic
    case hooktail
    case ironbark

    var displayName: String {
        switch self {
        case .redgumClassic: "Redgum Classic"
        case .hooktail: "Hooktail"
        case .ironbark: "Ironbark"
        }
    }

    var unlockChapter: Int {
        switch self {
        case .redgumClassic: 0
        case .hooktail: 3
        case .ironbark: 6
        }
    }
}

struct TourBoomerangStats: Codable, Equatable, Sendable {
    let flightSpeed: Double
    let returnCurve: Double
    let range: Double
    let catchRadius: Double
    let armorBreaksPerThrow: Int
}

struct TourBoomerangDefinition: Identifiable, Equatable, Sendable {
    let id: TourBoomerangID
    let summary: String
    let stats: TourBoomerangStats
}

enum TourBoomerangCatalog {
    static let all: [TourBoomerangDefinition] = [
        TourBoomerangDefinition(
            id: .redgumClassic,
            summary: "標準速度、標準曲線。沒有驚喜，也沒有藉口。",
            stats: TourBoomerangStats(
                flightSpeed: 1,
                returnCurve: 1,
                range: 1,
                catchRadius: 26,
                armorBreaksPerThrow: 0
            )
        ),
        TourBoomerangDefinition(
            id: .hooktail,
            summary: "回程多彎 35%，射程少 10%。專門繞過不想面對你的東西。",
            stats: TourBoomerangStats(
                flightSpeed: 1,
                returnCurve: 1.35,
                range: 0.9,
                catchRadius: 23,
                armorBreaksPerThrow: 0
            )
        ),
        TourBoomerangDefinition(
            id: .ironbark,
            summary: "快 10%，每鏢破一次護甲。轉彎這件事交給別支。",
            stats: TourBoomerangStats(
                flightSpeed: 1.1,
                returnCurve: 0.8,
                range: 1,
                catchRadius: 20,
                armorBreaksPerThrow: 1
            )
        ),
    ]

    static func definition(
        for id: TourBoomerangID
    ) -> TourBoomerangDefinition {
        all.first { $0.id == id } ?? all[0]
    }
}

enum RooBallsSouvenirID: String, Codable, CaseIterable, Identifiable, Sendable {
    case harbour
    case gumleaf
    case blueMist
    case oceanRoad
    case rainTin
    case alpine
    case devil
    case ferry
    case aurora
    case saltPan
    case emu
    case coast
    case quokka
    case jarrah
    case sunset
    case billabong
    case monsoon
    case lockjaw
    case redDust
    case starlight
    case roadhouse
    case rainforest
    case cassowary
    case reef
    case goldAndGreen
    case allStar
    case champion

    var id: String { rawValue }
}

struct RooBallsSouvenirDefinition: Identifiable, Equatable, Sendable {
    let id: RooBallsSouvenirID
    let chapter: Int
    let levelID: Int
    let tag: String
    let enamelHex: String
    let strapHex: String
}

enum RooBallsCollection {
    static let all: [RooBallsSouvenirDefinition] = {
        let chapterTags: [[(RooBallsSouvenirID, String)]] = [
            [(.harbour, "Harbour"), (.gumleaf, "Gumleaf"), (.blueMist, "Blue Mist")],
            [(.oceanRoad, "Ocean Road"), (.rainTin, "Rain Tin"), (.alpine, "Alpine")],
            [(.devil, "Devil"), (.ferry, "Ferry"), (.aurora, "Aurora")],
            [(.saltPan, "Salt Pan"), (.emu, "Emu"), (.coast, "Coast")],
            [(.quokka, "Quokka"), (.jarrah, "Jarrah"), (.sunset, "Sunset")],
            [(.billabong, "Billabong"), (.monsoon, "Monsoon"), (.lockjaw, "Lockjaw")],
            [(.redDust, "Red Dust"), (.starlight, "Starlight"), (.roadhouse, "Roadhouse")],
            [(.rainforest, "Rainforest"), (.cassowary, "Cassowary"), (.reef, "Reef")],
            [(.goldAndGreen, "Gold & Green"), (.allStar, "All-Star"), (.champion, "Champion")],
        ]
        let enamel = [
            "#4E94B8", "#708A54", "#8B85B8",
            "#2B7892", "#687C8F", "#A9C7D8",
            "#A73D45", "#466E8A", "#7A72A8",
            "#D8C9A5", "#59433A", "#3D88A5",
            "#4CB7A1", "#8A5335", "#E57746",
            "#2D8870", "#55768F", "#80603A",
            "#B34832", "#324E80", "#C78943",
            "#317B58", "#36504B", "#36A6A8",
            "#D3AE35", "#CF9A2D", "#E7C34B",
        ]
        let straps = [
            "#163B55", "#31533F", "#534D75",
            "#183F4C", "#434F59", "#59717C",
            "#59232A", "#253E50", "#3F3A61",
            "#6B5534", "#30241E", "#1F5369",
            "#246658", "#52311F", "#7A3821",
            "#1D5144", "#344A58", "#493722",
            "#67271B", "#202E50", "#684724",
            "#17432F", "#253A36", "#1B5B5E",
            "#5A4817", "#5F4213", "#6E5416",
        ]

        return chapterTags.enumerated().flatMap { chapterIndex, tags in
            tags.enumerated().map { tagIndex, item in
                let flatIndex = chapterIndex * 3 + tagIndex
                return RooBallsSouvenirDefinition(
                    id: item.0,
                    chapter: chapterIndex + 1,
                    levelID: chapterIndex * 6 + [2, 4, 6][tagIndex],
                    tag: item.1,
                    enamelHex: enamel[flatIndex],
                    strapHex: straps[flatIndex]
                )
            }
        }
    }()

    static func souvenir(
        forLevelID levelID: Int
    ) -> RooBallsSouvenirDefinition? {
        all.first { $0.levelID == levelID }
    }
}

struct BonusRunRecord: Codable, Equatable, Sendable {
    var completed: Bool
    var bestScore: Int
    var bestCombo: Int
    var bestCatchRate: Double

    init(
        completed: Bool = false,
        bestScore: Int = 0,
        bestCombo: Int = 0,
        bestCatchRate: Double = 0
    ) {
        self.completed = completed
        self.bestScore = bestScore
        self.bestCombo = bestCombo
        self.bestCatchRate = bestCatchRate
    }

    private enum CodingKeys: String, CodingKey {
        case completed
        case bestScore
        case bestCombo
        case bestCatchRate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        completed = try container.decodeIfPresent(
            Bool.self,
            forKey: .completed
        ) ?? false
        bestScore = try container.decodeIfPresent(
            Int.self,
            forKey: .bestScore
        ) ?? 0
        bestCombo = try container.decodeIfPresent(
            Int.self,
            forKey: .bestCombo
        ) ?? 0
        bestCatchRate = try container.decodeIfPresent(
            Double.self,
            forKey: .bestCatchRate
        ) ?? 0
    }
}

struct PlayerProfile: Codable, Equatable, Sendable {
    static let schemaVersion = 1

    var version: Int
    var collectedSouvenirs: Set<RooBallsSouvenirID>
    var equippedBoomerang: TourBoomerangID
    var stuntRecords: [String: BonusRunRecord]
    var rodeoRecord: BonusRunRecord
    var bossRushRecord: BonusRunRecord

    init(
        version: Int = PlayerProfile.schemaVersion,
        collectedSouvenirs: Set<RooBallsSouvenirID> = [],
        equippedBoomerang: TourBoomerangID = .redgumClassic,
        stuntRecords: [String: BonusRunRecord] = [:],
        rodeoRecord: BonusRunRecord = BonusRunRecord(),
        bossRushRecord: BonusRunRecord = BonusRunRecord()
    ) {
        self.version = version
        self.collectedSouvenirs = collectedSouvenirs
        self.equippedBoomerang = equippedBoomerang
        self.stuntRecords = stuntRecords
        self.rodeoRecord = rodeoRecord
        self.bossRushRecord = bossRushRecord
    }

    var souvenirCount: Int {
        collectedSouvenirs.count
    }

    mutating func collect(_ id: RooBallsSouvenirID) -> Bool {
        collectedSouvenirs.insert(id).inserted
    }

    func isBoomerangUnlocked(
        _ id: TourBoomerangID,
        campaign: CampaignProgress
    ) -> Bool {
        let chapter = id.unlockChapter
        guard chapter > 0 else { return true }
        return campaign.record(for: chapter * 6).stars > 0
    }

    mutating func equip(
        _ id: TourBoomerangID,
        campaign: CampaignProgress
    ) -> Bool {
        guard isBoomerangUnlocked(id, campaign: campaign) else { return false }
        equippedBoomerang = id
        return true
    }

    private enum CodingKeys: String, CodingKey {
        case version
        case collectedSouvenirs
        case equippedBoomerang
        case stuntRecords
        case rodeoRecord
        case bossRushRecord
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 0
        collectedSouvenirs = try container.decodeIfPresent(
            Set<RooBallsSouvenirID>.self,
            forKey: .collectedSouvenirs
        ) ?? []
        equippedBoomerang = try container.decodeIfPresent(
            TourBoomerangID.self,
            forKey: .equippedBoomerang
        ) ?? .redgumClassic
        stuntRecords = try container.decodeIfPresent(
            [String: BonusRunRecord].self,
            forKey: .stuntRecords
        ) ?? [:]
        rodeoRecord = try container.decodeIfPresent(
            BonusRunRecord.self,
            forKey: .rodeoRecord
        ) ?? BonusRunRecord()
        bossRushRecord = try container.decodeIfPresent(
            BonusRunRecord.self,
            forKey: .bossRushRecord
        ) ?? BonusRunRecord()
    }

    fileprivate func sanitized() -> PlayerProfile {
        let knownIDs = Set(RooBallsSouvenirID.allCases)
        let cleanStunts = stuntRecords.reduce(
            into: [String: BonusRunRecord]()
        ) { result, entry in
            guard !entry.key.isEmpty else { return }
            result[entry.key] = entry.value.sanitized()
        }
        return PlayerProfile(
            collectedSouvenirs: collectedSouvenirs.intersection(knownIDs),
            equippedBoomerang: equippedBoomerang,
            stuntRecords: cleanStunts,
            rodeoRecord: rodeoRecord.sanitized(),
            bossRushRecord: bossRushRecord.sanitized()
        )
    }
}

private extension BonusRunRecord {
    func sanitized() -> BonusRunRecord {
        BonusRunRecord(
            completed: completed,
            bestScore: max(0, bestScore),
            bestCombo: max(0, bestCombo),
            bestCatchRate: bestCatchRate.isFinite
                ? min(1, max(0, bestCatchRate))
                : 0
        )
    }
}

struct PlayerProfileStore {
    static let storageKey = "boomerang_player_profile_v1"

    private let userDefaults: UserDefaults
    private let key: String

    init(
        userDefaults: UserDefaults = .standard,
        key: String = PlayerProfileStore.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    func load() -> PlayerProfile {
        guard
            let data = userDefaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(PlayerProfile.self, from: data),
            decoded.version <= PlayerProfile.schemaVersion
        else {
            return PlayerProfile()
        }
        return decoded.sanitized()
    }

    func save(_ profile: PlayerProfile) {
        guard
            let data = try? JSONEncoder().encode(profile.sanitized())
        else {
            return
        }
        userDefaults.set(data, forKey: key)
    }
}

struct GameSettings: Codable, Equatable, Sendable {
    var hapticsEnabled = true
    var effectsVolume = 0.85
    var musicVolume = 0.65
    var reduceMotion = false
    var highContrastWeakpoints = false
    var expandedCatchAssist = false
    var slowMotionMissReplay = false

    fileprivate func sanitized() -> GameSettings {
        GameSettings(
            hapticsEnabled: hapticsEnabled,
            effectsVolume: min(1, max(0, effectsVolume)),
            musicVolume: min(1, max(0, musicVolume)),
            reduceMotion: reduceMotion,
            highContrastWeakpoints: highContrastWeakpoints,
            expandedCatchAssist: expandedCatchAssist,
            slowMotionMissReplay: slowMotionMissReplay
        )
    }
}

struct GameSettingsStore {
    static let storageKey = "boomerang_game_settings_v1"

    private let userDefaults: UserDefaults
    private let key: String

    init(
        userDefaults: UserDefaults = .standard,
        key: String = GameSettingsStore.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    func load() -> GameSettings {
        guard
            let data = userDefaults.data(forKey: key),
            let decoded = try? JSONDecoder().decode(GameSettings.self, from: data)
        else {
            return GameSettings()
        }
        return decoded.sanitized()
    }

    func save(_ settings: GameSettings) {
        guard
            let data = try? JSONEncoder().encode(settings.sanitized())
        else {
            return
        }
        userDefaults.set(data, forKey: key)
    }
}
