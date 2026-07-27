import Foundation

// MARK: - Existing renderer contracts

enum CritterKind: String, Codable, CaseIterable, Sendable {
    case kangaroo
    case wombat
    case wallaby
    case muscle
    case superMuscle
}

/// Coarse art buckets retained for the current map and scene renderers.
/// `CampaignChapter` is the authoritative nine-chapter campaign structure.
enum AustralianRegion: String, Codable, CaseIterable, Hashable, Sendable {
    case redCentre
    case eucalyptusEast
    case wildWest
    case tropicalNorth
    case southernNight

    var name: String {
        switch self {
        case .redCentre: "紅土中央"
        case .eucalyptusEast: "桉樹東岸"
        case .wildWest: "西部荒野"
        case .tropicalNorth: "熱帶北境"
        case .southernNight: "南方夜行"
        }
    }
}

/// Renderer-compatible silhouettes. The complete field guide lives in
/// `AustralianSpecies`; keeping these cases stable avoids invalidating scene
/// switches while the 54-level campaign is rolled out.
enum AustralianAnimal: String, Codable, CaseIterable, Hashable, Sendable {
    case kangaroo
    case wombat
    case wallaby
    case koala
    case platypus
    case emu
    case dingo
    case echidna
    case kookaburra
    case quokka
    case tasmanianDevil
    case cassowary
    case saltwaterCrocodile
    case possum
    case muscleKangaroo
    case superMuscleKangaroo

    var name: String {
        switch self {
        case .kangaroo: "袋鼠"
        case .wombat: "袋熊"
        case .wallaby: "沙袋鼠"
        case .koala: "無尾熊"
        case .platypus: "鴨嘴獸"
        case .emu: "鴯鶓"
        case .dingo: "澳洲野犬"
        case .echidna: "針鼴"
        case .kookaburra: "笑翠鳥"
        case .quokka: "短尾矮袋鼠"
        case .tasmanianDevil: "塔斯馬尼亞惡魔"
        case .cassowary: "食火雞"
        case .saltwaterCrocodile: "鹹水鱷"
        case .possum: "負鼠"
        case .muscleKangaroo: "肌肉袋鼠"
        case .superMuscleKangaroo: "超級肌肉袋鼠"
        }
    }
}

// MARK: - Nine-chapter campaign

enum CampaignChapter: Int, Codable, CaseIterable, Hashable, Sendable {
    case newSouthWales = 1
    case victoria
    case tasmania
    case southAustralia
    case westernAustralia
    case topEnd
    case redCentre
    case northQueensland
    case actFinals

    var name: String {
        switch self {
        case .newSouthWales: "新南威爾斯・海港到藍山"
        case .victoria: "維多利亞・風雨海岸"
        case .tasmania: "塔斯馬尼亞・霧島夜跑"
        case .southAustralia: "南澳・鹽原與長路"
        case .westernAustralia: "西澳・西岸森林與島"
        case .topEnd: "金伯利／Top End・雨季濕地"
        case .redCentre: "澳洲中部・紅土與星空"
        case .northQueensland: "北昆士蘭・雨林與珊瑚海岸"
        case .actFinals: "ACT・全澳總決賽"
        }
    }

    var region: AustralianRegion {
        switch self {
        case .newSouthWales, .victoria: .eucalyptusEast
        case .tasmania: .southernNight
        case .southAustralia, .redCentre: .redCentre
        case .westernAustralia, .actFinals: .wildWest
        case .topEnd, .northQueensland: .tropicalNorth
        }
    }

    var palette: LevelPalette {
        switch self {
        case .newSouthWales:
            LevelPalette(skyTop: "#35566C", skyBottom: "#E8A66A", ground: "#5F765C", accent: "#FFD166")
        case .victoria:
            LevelPalette(skyTop: "#344957", skyBottom: "#91A3A7", ground: "#56635C", accent: "#F2C14E")
        case .tasmania:
            LevelPalette(skyTop: "#161F3B", skyBottom: "#66506C", ground: "#293B3B", accent: "#FFBE6B")
        case .southAustralia:
            LevelPalette(skyTop: "#49324F", skyBottom: "#E88A55", ground: "#9B5C38", accent: "#FFD166")
        case .westernAustralia:
            LevelPalette(skyTop: "#294D59", skyBottom: "#69B8A1", ground: "#806247", accent: "#FFE19A")
        case .topEnd:
            LevelPalette(skyTop: "#173F4A", skyBottom: "#65A67D", ground: "#3E7653", accent: "#FFC857")
        case .redCentre:
            LevelPalette(skyTop: "#2C223B", skyBottom: "#C65345", ground: "#7A4937", accent: "#FFD25A")
        case .northQueensland:
            LevelPalette(skyTop: "#214653", skyBottom: "#57A077", ground: "#346B4A", accent: "#FFD45C")
        case .actFinals:
            LevelPalette(skyTop: "#183C3A", skyBottom: "#D8A94E", ground: "#345844", accent: "#F7D85B")
        }
    }

    var souvenirLabels: [String] {
        switch self {
        case .newSouthWales: ["Harbour", "Gumleaf", "Blue Mist"]
        case .victoria: ["Ocean Road", "Rain Tin", "Alpine"]
        case .tasmania: ["Devil", "Ferry", "Aurora"]
        case .southAustralia: ["Salt Pan", "Emu", "Coast"]
        case .westernAustralia: ["Quokka", "Jarrah", "Sunset"]
        case .topEnd: ["Billabong", "Monsoon", "Lockjaw"]
        case .redCentre: ["Red Dust", "Starlight", "Roadhouse"]
        case .northQueensland: ["Rainforest", "Cassowary", "Reef"]
        case .actFinals: ["Gold & Green", "All-Star", "Champion"]
        }
    }
}

enum SpeciesRole: String, Codable, CaseIterable, Hashable, Sendable {
    case opponent
    case protected
    case mechanism
    case hint
    case scenery
}

enum AustralianSpecies: String, Codable, CaseIterable, Hashable, Sendable {
    case easternGreyKangaroo
    case bareNosedWombat
    case swampWallaby
    case koala
    case platypus
    case kookaburra
    case shortBeakedEchidna
    case gangGangCockatoo
    case leadbeatersPossum
    case littlePenguin
    case brushTailedRockWallaby
    case tasmanianDevil
    case tasmanianPademelon
    case spottedTailQuoll
    case easternQuoll
    case tasmanianNativeHen
    case redKangaroo
    case southernHairyNosedWombat
    case emu
    case malleefowl
    case australianSeaLion
    case westernGreyKangaroo
    case quokka
    case numbat
    case woylie
    case quenda
    case chuditch
    case tammarWallaby
    case agileWallaby
    case frillNeckLizard
    case saltwaterCrocodile
    case magpieGoose
    case brolga
    case northernQuoll
    case thornyDevil
    case greaterBilby
    case perentie
    case spinifexHoppingMouse
    case mala
    case wedgeTailedEagle
    case southernCassowary
    case bennettsTreeKangaroo
    case muskyRatKangaroo
    case spectacledFlyingFox
    case australianGreenTreeFrog

    var name: String {
        switch self {
        case .easternGreyKangaroo: "東部灰袋鼠"
        case .bareNosedWombat: "裸鼻袋熊"
        case .swampWallaby: "沼澤沙袋鼠"
        case .koala: "無尾熊"
        case .platypus: "鴨嘴獸"
        case .kookaburra: "笑翠鳥"
        case .shortBeakedEchidna: "短吻針鼴"
        case .gangGangCockatoo: "Gang-gang 鳳頭鸚鵡"
        case .leadbeatersPossum: "Leadbeater's 負鼠"
        case .littlePenguin: "小藍企鵝"
        case .brushTailedRockWallaby: "刷尾岩袋鼠"
        case .tasmanianDevil: "塔斯馬尼亞惡魔"
        case .tasmanianPademelon: "塔斯馬尼亞小袋鼠"
        case .spottedTailQuoll: "斑尾袋鼬"
        case .easternQuoll: "東袋鼬"
        case .tasmanianNativeHen: "塔斯馬尼亞原生水雞"
        case .redKangaroo: "紅大袋鼠"
        case .southernHairyNosedWombat: "南方毛鼻袋熊"
        case .emu: "鴯鶓"
        case .malleefowl: "眼斑塚雉"
        case .australianSeaLion: "澳洲海獅"
        case .westernGreyKangaroo: "西部灰袋鼠"
        case .quokka: "短尾矮袋鼠"
        case .numbat: "袋食蟻獸"
        case .woylie: "Woylie"
        case .quenda: "Quenda"
        case .chuditch: "Chuditch"
        case .tammarWallaby: "Tammar 沙袋鼠"
        case .agileWallaby: "敏捷沙袋鼠"
        case .frillNeckLizard: "傘蜥"
        case .saltwaterCrocodile: "鹹水鱷"
        case .magpieGoose: "鵲雁"
        case .brolga: "澳洲鶴"
        case .northernQuoll: "北袋鼬"
        case .thornyDevil: "棘魔蜥"
        case .greaterBilby: "大耳兔袋狸"
        case .perentie: "Perentie 巨蜥"
        case .spinifexHoppingMouse: "刺草跳鼠"
        case .mala: "Mala 兔袋鼠"
        case .wedgeTailedEagle: "楔尾鷹"
        case .southernCassowary: "南方鶴鴕"
        case .bennettsTreeKangaroo: "班氏樹袋鼠"
        case .muskyRatKangaroo: "麝香鼠袋鼠"
        case .spectacledFlyingFox: "眼鏡狐蝠"
        case .australianGreenTreeFrog: "澳洲綠樹蛙"
        }
    }

    var defaultRole: SpeciesRole {
        switch self {
        case .easternGreyKangaroo, .bareNosedWombat, .swampWallaby,
             .brushTailedRockWallaby, .tasmanianPademelon, .redKangaroo,
             .southernHairyNosedWombat, .emu, .westernGreyKangaroo,
             .tammarWallaby, .agileWallaby, .frillNeckLizard:
            .opponent
        case .koala, .shortBeakedEchidna, .leadbeatersPossum, .littlePenguin,
             .spottedTailQuoll, .easternQuoll, .malleefowl, .australianSeaLion,
             .quokka, .numbat, .woylie, .quenda, .chuditch, .northernQuoll,
             .thornyDevil, .greaterBilby, .mala, .bennettsTreeKangaroo,
             .muskyRatKangaroo:
            .protected
        case .platypus, .gangGangCockatoo, .tasmanianDevil,
             .tasmanianNativeHen, .saltwaterCrocodile, .magpieGoose,
             .wedgeTailedEagle, .southernCassowary, .spectacledFlyingFox:
            .mechanism
        case .kookaburra, .brolga, .australianGreenTreeFrog:
            .hint
        case .spinifexHoppingMouse:
            .scenery
        case .perentie:
            .opponent
        }
    }
}

struct SpeciesAppearance: Codable, Equatable, Hashable, Sendable {
    let species: AustralianSpecies
    let role: SpeciesRole

    init(_ species: AustralianSpecies, role: SpeciesRole? = nil) {
        self.species = species
        self.role = role ?? species.defaultRole
    }
}

// MARK: - Reusable gameplay vocabulary

enum RequiredThrowPattern: String, Codable, CaseIterable, Sendable {
    case eitherPass
    case outboundThenReturn
    case returnOnly
    case bankThenHit
    case hitThenCatch
    case perfectCatchThenHit
    case phaseSequence
}

enum TargetMotionPattern: String, Codable, CaseIterable, Hashable, Sendable {
    case hopping
    case groundedGuard
    case burrowLanding
    case canopyDoze
    case waterSurface
    case crossingSprint
    case packFeint
    case rollAndPause
    case perchAndDive
    case friendlyShuffle
    case spinRush
    case laneCharge
    case waterAmbush
    case nocturnalPeek
    case flexGuard
    case bossArena
}

struct GameplayRules: Codable, Equatable, Sendable {
    let throwPattern: RequiredThrowPattern
    let targetMotion: TargetMotionPattern
    let hitsToComplete: Int
    let requiresCatch: Bool
    let maxActiveTargets: Int
    let telegraphDuration: TimeInterval
}

enum GameplayArchetype: String, Codable, CaseIterable, Hashable, Sendable {
    case openHop
    case outboundFlipReturn
    case telegraphedLanding
    case muscleGuard
    case wakeAndReturn
    case surfaceSkip
    case sprintIntercept
    case packLeaderFeint
    case curlAndUncurl
    case callAndSwoop
    case perfectCatchChain
    case spinRecovery
    case laneCharge
    case openJawCounter
    case lanternReveal
    case confidenceBoss

    var rules: GameplayRules {
        switch self {
        case .openHop:
            GameplayRules(throwPattern: .eitherPass, targetMotion: .hopping, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 7, telegraphDuration: 0.2)
        case .outboundFlipReturn:
            GameplayRules(throwPattern: .outboundThenReturn, targetMotion: .groundedGuard, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 5, telegraphDuration: 0.55)
        case .telegraphedLanding:
            GameplayRules(throwPattern: .eitherPass, targetMotion: .burrowLanding, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 5, telegraphDuration: 0.8)
        case .muscleGuard:
            GameplayRules(throwPattern: .outboundThenReturn, targetMotion: .flexGuard, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 3, telegraphDuration: 0.65)
        case .wakeAndReturn:
            GameplayRules(throwPattern: .returnOnly, targetMotion: .canopyDoze, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 3, telegraphDuration: 0.9)
        case .surfaceSkip:
            GameplayRules(throwPattern: .bankThenHit, targetMotion: .waterSurface, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 4, telegraphDuration: 0.7)
        case .sprintIntercept:
            GameplayRules(throwPattern: .eitherPass, targetMotion: .crossingSprint, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 6, telegraphDuration: 0.45)
        case .packLeaderFeint:
            GameplayRules(throwPattern: .returnOnly, targetMotion: .packFeint, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 4, telegraphDuration: 0.65)
        case .curlAndUncurl:
            GameplayRules(throwPattern: .outboundThenReturn, targetMotion: .rollAndPause, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 3, telegraphDuration: 0.75)
        case .callAndSwoop:
            GameplayRules(throwPattern: .eitherPass, targetMotion: .perchAndDive, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 4, telegraphDuration: 0.85)
        case .perfectCatchChain:
            GameplayRules(throwPattern: .hitThenCatch, targetMotion: .friendlyShuffle, hitsToComplete: 1, requiresCatch: true, maxActiveTargets: 5, telegraphDuration: 0.4)
        case .spinRecovery:
            GameplayRules(throwPattern: .returnOnly, targetMotion: .spinRush, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 2, telegraphDuration: 0.5)
        case .laneCharge:
            GameplayRules(throwPattern: .returnOnly, targetMotion: .laneCharge, hitsToComplete: 1, requiresCatch: false, maxActiveTargets: 3, telegraphDuration: 0.6)
        case .openJawCounter:
            GameplayRules(throwPattern: .outboundThenReturn, targetMotion: .waterAmbush, hitsToComplete: 2, requiresCatch: false, maxActiveTargets: 1, telegraphDuration: 1)
        case .lanternReveal:
            GameplayRules(throwPattern: .perfectCatchThenHit, targetMotion: .nocturnalPeek, hitsToComplete: 1, requiresCatch: true, maxActiveTargets: 3, telegraphDuration: 0.75)
        case .confidenceBoss:
            GameplayRules(throwPattern: .phaseSequence, targetMotion: .bossArena, hitsToComplete: 5, requiresCatch: true, maxActiveTargets: 1, telegraphDuration: 1)
        }
    }
}

enum GameplayModifier: String, Codable, CaseIterable, Hashable, Sendable {
    case fixedTargets
    case apexWeakPoint
    case threeLaneChain
    case rearArmor
    case protectedLane
    case audioTelegraph
    case sideWind
    case singleBank
    case verticalTrack
    case movingCatchZone
    case fogSilhouette
    case movingDeck
    case maximumPower
    case mirageDecoys
    case horizontalScroll
    case terrainDeflection
    case lowRouteBlocked
    case forestOcclusion
    case orderedSwitches
    case memoryPreview
    case rhythmWindow
    case waterSkip
    case floatingPlatform
    case directionalShield
    case flockOcclusion
    case waterLevel
    case heatColumns
    case dynamicShadow
    case nocturnalMarkers
    case vineGates
    case rainRhythm
    case fruitBank
    case inflatableTarget
    case routeGuidance
    case relayWaves
    case limitedMisses
    case forcedFrenzy
    case perfectCatchExtension
}

struct LevelPalette: Codable, Equatable, Sendable {
    let skyTop: String
    let skyBottom: String
    let ground: String
    let accent: String
}

struct SouvenirSlot: Codable, Equatable, Hashable, Sendable {
    let chapter: CampaignChapter
    let sequence: Int
    let levelSlot: Int
    let label: String
}

struct BadgeRequirement: Codable, Equatable, Hashable, Sendable {
    let id: String
    let text: String
}

struct RoadBadgeRules: Codable, Equatable, Hashable, Sendable {
    let completion: BadgeRequirement
    let technique: BadgeRequirement
    let mastery: BadgeRequirement

    var all: [BadgeRequirement] {
        [completion, technique, mastery]
    }
}

struct LevelDefinition: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let duration: TimeInterval
    let goal: Int
    let goalText: String
    let star2Threshold: Int
    let star3Threshold: Int
    let kind: CritterKind
    let region: AustralianRegion
    let animal: AustralianAnimal
    let archetype: GameplayArchetype
    let briefing: String
    let mechanic: String
    let palette: LevelPalette

    let chapter: CampaignChapter
    let chapterIndex: Int
    let slot: Int
    let isBoss: Bool
    let mechanicID: String
    let species: [SpeciesAppearance]
    let souvenirSlot: SouvenirSlot?
    let badges: RoadBadgeRules
    let modifiers: Set<GameplayModifier>

    var featuredSpecies: AustralianSpecies {
        species[0].species
    }

    var rules: GameplayRules {
        let base = archetype.rules
        guard isBoss else { return base }
        return GameplayRules(
            throwPattern: .phaseSequence,
            targetMotion: .bossArena,
            hitsToComplete: max(5, base.hitsToComplete),
            requiresCatch: true,
            maxActiveTargets: 1,
            telegraphDuration: max(0.7, base.telegraphDuration)
        )
    }

    func stars(score: Int, cleared: Bool) -> Int {
        guard cleared else { return 0 }
        if score >= star3Threshold { return 3 }
        if score >= star2Threshold { return 2 }
        return 1
    }

    static func level(id: Int) -> LevelDefinition? {
        all.first { $0.id == id }
    }

    static let all: [LevelDefinition] = [
        // Chapter 1 — New South Wales
        make(1, "第一鏢", .newSouthWales, .easternGreyKangaroo, .kangaroo, .openHop, "nsw.first-throw", "拉線、放手，命中三個固定競技靶後接回。", [.fixedTargets]),
        make(2, "跳到最高點", .newSouthWales, .easternGreyKangaroo, .kangaroo, .telegraphedLanding, "nsw.apex-window", "袋鼠跳到最高點時，競技背心弱點才會亮起。", [.apexWeakPoint]),
        make(3, "三線穿袋", .newSouthWales, .swampWallaby, .wallaby, .openHop, "nsw.three-lane-chain", "三條鏢道依固定節奏換線，一鏢串起三個背心靶。", [.threeLaneChain, .rhythmWindow]),
        make(4, "袋熊硬殼", .newSouthWales, .bareNosedWombat, .wombat, .outboundFlipReturn, "nsw.wombat-rear-plate", "正面護甲會反彈；誘導衝撞後，以回程命中背部競技靶。", [.rearArmor, .terrainDeflection]),
        make(5, "藍山回音", .newSouthWales, .kookaburra, .kookaburra, .callAndSwoop, "nsw.echo-safe-line", "笑聲預告競技靶現身，路線同時避開樹上的無尾熊。", [.audioTelegraph, .protectedLane], supporting: [.init(.koala), .init(.platypus)]),
        make(6, "Boss—健身房袋鼠", .newSouthWales, .easternGreyKangaroo, .superMuscleKangaroo, .confidenceBoss, "nsw.boss-gym-kangaroo", "依序破解跳躍弱點、拳套格擋與移動接鏢區。", [.apexWeakPoint, .rearArmor, .movingCatchZone]),

        // Chapter 2 — Victoria
        make(7, "風旗", .victoria, .brushTailedRockWallaby, .wallaby, .openHop, "vic.wind-flags", "旗幟在每鏢前顯示側風方向與強度。", [.sideWind]),
        make(8, "濕鐵皮", .victoria, .shortBeakedEchidna, .echidna, .surfaceSkip, "vic.wet-tin-bank", "利用傾斜鐵皮反彈一次，回程角度也會跟著改變。", [.singleBank]),
        make(9, "岩壁上下班", .victoria, .brushTailedRockWallaby, .wallaby, .sprintIntercept, "vic.vertical-rock-track", "岩袋鼠沿岩柱上下移動，必須抓提前量。", [.verticalTrack]),
        make(10, "企鵝過街", .victoria, .littlePenguin, .wallaby, .packLeaderFeint, "vic.penguin-safe-crossing", "只打企鵝後方競技靶；誤中保護路線會斷連段。", [.protectedLane]),
        make(11, "鳳頭落果", .victoria, .gangGangCockatoo, .kookaburra, .callAndSwoop, "vic.cockatoo-bell-route", "打鈴清出安全回程，鳥本體不列入命中目標。", [.audioTelegraph, .routeGuidance], supporting: [.init(.leadbeatersPossum)]),
        make(12, "Boss—高地推土機袋熊", .victoria, .bareNosedWombat, .wombat, .confidenceBoss, "vic.boss-highland-bulldozer", "讀鑽地土丘、避長距離衝撞，再以回程破背甲。", [.terrainDeflection, .rearArmor, .movingCatchZone]),

        // Chapter 3 — Tasmania
        make(13, "小袋鼠脈衝", .tasmania, .tasmanianPademelon, .wallaby, .telegraphedLanding, "tas.pademelon-pulse", "短跳頻率加快，抓三條路線的共同落點。", [.rhythmWindow, .threeLaneChain]),
        make(14, "惡魔滾輪", .tasmania, .tasmanianDevil, .tasmanianDevil, .spinRecovery, "tas.devil-wheel-targets", "只打安全競技輪上的靶，不命中輪內動物。", [.horizontalScroll, .protectedLane]),
        make(15, "原生水雞接力", .tasmania, .tasmanianNativeHen, .emu, .sprintIntercept, "tas.native-hen-bell-relay", "依鈴聲順序命中三條線的路牌。", [.audioTelegraph, .threeLaneChain]),
        make(16, "霧中袋鼬", .tasmania, .spottedTailQuoll, .possum, .lanternReveal, "tas.quoll-fog-decoy", "辨認草叢波動，避開兩種袋鼬並命中後方競技靶。", [.fogSilhouette, .protectedLane], supporting: [.init(.easternQuoll)]),
        make(17, "夜間渡輪", .tasmania, .easternQuoll, .possum, .perfectCatchChain, "tas.ferry-moving-catch", "甲板左右搖擺，接鏢區也隨船身移動。", [.movingDeck, .movingCatchZone]),
        make(18, "Boss—惡魔旋風", .tasmania, .tasmanianDevil, .tasmanianDevil, .confidenceBoss, "tas.boss-devil-vortex", "命中旋轉輪四塊競技靶；霧會輪流遮住其中兩塊。", [.fogSilhouette, .rhythmWindow, .movingCatchZone]),

        // Chapter 4 — South Australia
        make(19, "長路一鏢", .southAustralia, .redKangaroo, .kangaroo, .sprintIntercept, "sa.long-road-power", "以八成以上力量命中遠距背心靶。", [.maximumPower]),
        make(20, "鹽鏡假影", .southAustralia, .malleefowl, .wallaby, .packLeaderFeint, "sa.salt-mirror-shadow", "假目標沒有地面影子；辨認真實競技靶。", [.mirageDecoys, .dynamicShadow]),
        make(21, "鴯鶓超車", .southAustralia, .emu, .emu, .sprintIntercept, "sa.emu-lead-intercept", "橫向追逐時瞄準鴯鶓競速背帶的領先位置。", [.horizontalScroll]),
        make(22, "毛鼻地洞", .southAustralia, .southernHairyNosedWombat, .wombat, .outboundFlipReturn, "sa.wombat-mound-deflection", "土丘會抬高低弧線，利用改道完成回程命中。", [.terrainDeflection]),
        make(23, "海岸警戒", .southAustralia, .australianSeaLion, .wallaby, .surfaceSkip, "sa.sea-lion-high-route", "海獅是保護障礙，迴力鏢必須走高路線繞過。", [.lowRouteBlocked, .protectedLane]),
        make(24, "Boss—Nullarbor Express", .southAustralia, .emu, .emu, .confidenceBoss, "sa.boss-nullarbor-express", "高速追逐中拆三塊競速背帶靶，再完成移動接鏢。", [.horizontalScroll, .maximumPower, .movingCatchZone]),

        // Chapter 5 — Western Australia
        make(25, "Jarrah 影子", .westernAustralia, .westernGreyKangaroo, .kangaroo, .lanternReveal, "wa.jarrah-shadow-read", "樹幹遮住對手時，持續用地面影子判讀位置。", [.forestOcclusion, .dynamicShadow]),
        make(26, "Numbat 安全門", .westernAustralia, .numbat, .wallaby, .outboundFlipReturn, "wa.numbat-ordered-gates", "依序打開三個門扣，讓袋食蟻獸安全通過。", [.orderedSwitches, .protectedLane]),
        make(27, "Quokka 閃光", .westernAustralia, .quokka, .quokka, .perfectCatchChain, "wa.quokka-memory-flash", "閃光只顯示完整回程線片刻，之後靠記憶接回。", [.memoryPreview]),
        make(28, "Tammar 節拍", .westernAustralia, .tammarWallaby, .wallaby, .telegraphedLanding, "wa.tammar-triple-beat", "依一二三節拍跳入同一路線，完成連續命中。", [.rhythmWindow]),
        make(29, "西部袋鼬黃昏", .westernAustralia, .chuditch, .possum, .packLeaderFeint, "wa.chuditch-foreground-feint", "保護動物穿越前景時，辨認後方對手的競技靶。", [.forestOcclusion, .protectedLane], supporting: [.init(.woylie), .init(.quenda)]),
        make(30, "Boss—西岸衝浪袋鼠", .westernAustralia, .westernGreyKangaroo, .muscleKangaroo, .confidenceBoss, "wa.boss-surf-kangaroo", "跨三塊移動浪板、水面跳鏢，最後在碼頭接回。", [.waterSkip, .movingDeck, .movingCatchZone]),

        // Chapter 6 — Kimberley / Top End
        make(31, "Billabong 跳島", .topEnd, .agileWallaby, .wallaby, .openHop, "top.billabong-floating-logs", "浮木隨水流偏移，預判沙袋鼠背心靶的位置。", [.floatingPlatform]),
        make(32, "傘蜥護盾", .topEnd, .frillNeckLizard, .echidna, .muscleGuard, "top.frill-direction-shield", "彩色競技護具只開放指定側，錯側會反彈。", [.directionalShield]),
        make(33, "鵲雁布幕", .topEnd, .magpieGoose, .kookaburra, .callAndSwoop, "top.magpie-goose-windows", "鳥群按節奏飛過，只留下兩個安全發射窗口。", [.flockOcclusion, .rhythmWindow], supporting: [.init(.brolga)]),
        make(34, "鱷口過河", .topEnd, .saltwaterCrocodile, .saltwaterCrocodile, .surfaceSkip, "top.crocodile-buoy-bridge", "命中浮標升起木橋；鹹水鱷本體不是目標。", [.orderedSwitches, .protectedLane]),
        make(35, "季風漲水", .topEnd, .northernQuoll, .possum, .lanternReveal, "top.monsoon-water-level", "水位分段上升，原本低路線會逐步失效。", [.waterLevel, .lowRouteBlocked]),
        make(36, "Boss—Billabong Lockjaw", .topEnd, .saltwaterCrocodile, .saltwaterCrocodile, .confidenceBoss, "top.boss-lockjaw", "解開四個浮動鎖與銅鈴，避開尾浪並在浮台接回。", [.floatingPlatform, .orderedSwitches, .movingCatchZone]),

        // Chapter 7 — Red Centre
        make(37, "熱柱 S 線", .redCentre, .spinifexHoppingMouse, .wallaby, .surfaceSkip, "red.thermal-s-curve", "三股熱流改變鏢高，發射後不再顯示預測線。", [.heatColumns, .memoryPreview]),
        make(38, "Bilby 地洞", .redCentre, .greaterBilby, .wallaby, .outboundFlipReturn, "red.bilby-burrow-order", "依序打路牌開閘，讓大耳兔袋狸安全回洞。", [.orderedSwitches, .protectedLane]),
        make(39, "棘魔迷宮", .redCentre, .thornyDevil, .echidna, .telegraphedLanding, "red.thorny-devil-maze", "移動保護障礙壓縮鏢道，規劃窄路線穿過。", [.protectedLane, .routeGuidance]),
        make(40, "楔尾鷹影", .redCentre, .wedgeTailedEagle, .kookaburra, .callAndSwoop, "red.eagle-shadow-cover", "巨大鳥影遮住弱點時，使用節奏預判而不是碰鳥。", [.dynamicShadow, .audioTelegraph]),
        make(41, "Mala 星空夜跑", .redCentre, .mala, .wallaby, .lanternReveal, "red.mala-night-markers", "依腳步、眼睛與地面光標辨認安全路線。", [.nocturnalMarkers, .audioTelegraph]),
        make(42, "Boss—Perentie Sun King", .redCentre, .perentie, .muscleKangaroo, .confidenceBoss, "red.boss-perentie-sun-king", "只打競技護甲；讀換位與尾部風壓，調整回程高度。", [.terrainDeflection, .mirageDecoys, .movingCatchZone]),

        // Chapter 8 — North Queensland
        make(43, "樹冠三門", .northQueensland, .bennettsTreeKangaroo, .wallaby, .outboundFlipReturn, "qld.canopy-three-gates", "依序打藤蔓扣環開高、中、低三層安全路線。", [.vineGates, .protectedLane]),
        make(44, "青蛙雨拍", .northQueensland, .australianGreenTreeFrog, .kookaburra, .callAndSwoop, "qld.frog-rain-beat", "蛙鳴與雨滴組成四拍，競技靶只在強拍現身。", [.rainRhythm, .audioTelegraph]),
        make(45, "狐蝠黃昏", .northQueensland, .spectacledFlyingFox, .kookaburra, .surfaceSkip, "qld.flying-fox-fruit-bank", "命中果籃，讓果實成為一次安全反彈點。", [.fruitBank, .singleBank]),
        make(46, "甘蔗蟾蜍嘉年華", .northQueensland, .muskyRatKangaroo, .wallaby, .sprintIntercept, "qld.inflatable-carnival", "擊中充氣遊樂靶；真實動物只在安全區當觀眾。", [.inflatableTarget, .horizontalScroll]),
        make(47, "鶴鴕走廊", .northQueensland, .southernCassowary, .cassowary, .laneCharge, "qld.cassowary-fruit-route", "打左右果籃引導鶴鴕轉向，不命中鳥本體。", [.fruitBank, .routeGuidance, .protectedLane]),
        make(48, "Boss—Rainforest Marshal", .northQueensland, .southernCassowary, .cassowary, .confidenceBoss, "qld.boss-rainforest-marshal", "依顏色打三面競技鼓，引導衝刺並以回程命中終點牌。", [.rainRhythm, .routeGuidance, .movingCatchZone]),

        // Chapter 9 — ACT finals
        make(49, "東岸接力", .actFinals, .easternGreyKangaroo, .kangaroo, .openHop, "act.east-coast-relay", "連續完成海港、風岸與霧島三波，途中不結算。", [.relayWaves, .sideWind, .fogSilhouette]),
        make(50, "南西接力", .actFinals, .westernGreyKangaroo, .kangaroo, .surfaceSkip, "act.south-west-relay", "把鹽鏡、森林遮蔽與水面跳鏢接成同一輪。", [.mirageDecoys, .forestOcclusion, .waterSkip]),
        make(51, "濕地紅土接力", .actFinals, .greaterBilby, .wallaby, .outboundFlipReturn, "act.wetland-red-relay", "水位、熱柱與保護路線同場輪替。", [.waterLevel, .heatColumns, .protectedLane]),
        make(52, "雨林技術賽", .actFinals, .spectacledFlyingFox, .kookaburra, .surfaceSkip, "act.rainforest-tech-relay", "串起藤蔓門、果籃反彈與移動接鏢區。", [.vineGates, .fruitBank, .movingCatchZone]),
        make(53, "全明星挑戰", .actFinals, .tasmanianDevil, .tasmanianDevil, .confidenceBoss, "act.all-star-eight-phases", "前八章 Boss 各出一段壓縮考題，全關只容許兩次失接。", [.relayWaves, .limitedMisses]),
        make(54, "最終 Boss—Bonzo Maximus", .actFinals, .easternGreyKangaroo, .superMuscleKangaroo, .confidenceBoss, "act.boss-bonzo-maximus", "破解回程格擋、震地側風、真假弱點與 Frenzy 完美接鏢。", [.rearArmor, .sideWind, .mirageDecoys, .forcedFrenzy, .perfectCatchExtension]),
    ]
}

private extension LevelDefinition {
    static func make(
        _ id: Int,
        _ name: String,
        _ chapter: CampaignChapter,
        _ featuredSpecies: AustralianSpecies,
        _ animal: AustralianAnimal,
        _ archetype: GameplayArchetype,
        _ mechanicID: String,
        _ mechanic: String,
        _ modifiers: Set<GameplayModifier>,
        supporting: [SpeciesAppearance] = []
    ) -> LevelDefinition {
        let slot = ((id - 1) % 6) + 1
        let isBoss = slot == 6
        let souvenirSequence: Int? = switch slot {
        case 2: 1
        case 4: 2
        case 6: 3
        default: nil
        }
        let souvenir = souvenirSequence.map {
            SouvenirSlot(
                chapter: chapter,
                sequence: $0,
                levelSlot: slot,
                label: chapter.souvenirLabels[$0 - 1]
            )
        }
        let goal = isBoss ? 5 : min(14, 5 + ((id + slot) % 8))
        // Scores are intentionally fixed by the core contract (100 outbound,
        // 150 return, 200 weakpoint, plus multi-target bonuses). Badge
        // thresholds therefore scale with the actions required by this level,
        // not its campaign index; otherwise late levels become mathematically
        // impossible simply because their ID is larger.
        let star2 = goal * 115
        let star3 = goal * 160
        let appearances = [SpeciesAppearance(featuredSpecies)] + supporting

        return LevelDefinition(
            id: id,
            name: name,
            duration: isBoss ? 90 : TimeInterval(48 + ((id * 3) % 24)),
            goal: goal,
            goalText: isBoss ? "完成 \(chapter.rawValue) 章 Boss 的全部競技階段" : "完成 \(goal) 次關卡指定動作",
            star2Threshold: star2,
            star3Threshold: star3,
            kind: rendererKind(for: animal),
            region: chapter.region,
            animal: animal,
            archetype: archetype,
            briefing: "\(featuredSpecies.name)登場。這關只考一件事：\(mechanic)",
            mechanic: mechanic,
            palette: chapter.palette,
            chapter: chapter,
            chapterIndex: chapter.rawValue,
            slot: slot,
            isBoss: isBoss,
            mechanicID: mechanicID,
            species: appearances,
            souvenirSlot: souvenir,
            badges: RoadBadgeRules(
                completion: BadgeRequirement(id: "\(id).completion", text: "完成「\(name)」"),
                technique: BadgeRequirement(id: "\(id).technique", text: "完成關卡技巧：\(mechanic)"),
                mastery: BadgeRequirement(id: "\(id).mastery", text: "達到 \(star3) 分並成功接回最後一鏢")
            ),
            modifiers: modifiers
        )
    }

    static func rendererKind(for animal: AustralianAnimal) -> CritterKind {
        switch animal {
        case .kangaroo:
            .kangaroo
        case .wombat, .platypus, .saltwaterCrocodile:
            .wombat
        case .muscleKangaroo, .dingo, .cassowary:
            .muscle
        case .superMuscleKangaroo:
            .superMuscle
        case .wallaby, .koala, .emu, .echidna, .kookaburra, .quokka,
             .tasmanianDevil, .possum:
            .wallaby
        }
    }
}
