import Foundation

enum StuntID: String, Codable, CaseIterable, Identifiable, Sendable {
    case nswDoubleReturn
    case nswBlindCatch
    case victoriaHeadwindBank
    case victoriaPenguinGap
    case tasmaniaFogEcho
    case tasmaniaDevilWheel
    case southAustraliaLongThrow
    case southAustraliaSaltMirror
    case westernAustraliaSelfieFlash
    case westernAustraliaForestNeedle
    case topEndWaterSteps
    case topEndCrocBell
    case redCentreThermalS
    case redCentreStarlightCatch
    case queenslandVineGates
    case queenslandRainforestDrums
    case actNineChaptersOneThrow
    case actFivePerfectCatches

    var id: String { rawValue }
}

struct StuntDefinition: Identifiable, Equatable, Sendable {
    let id: StuntID
    let chapter: Int
    let name: String
    let briefing: String
    let duration: TimeInterval
    let sourceLevelID: Int
    let goal: Int
}

enum StuntCatalog {
    static let all: [StuntDefinition] = [
        stunt(.nswDoubleReturn, 1, "雙回頭", "一鏢，兩個回程弱點。不要問鏢怎麼想。", 18, 4, 2),
        stunt(.nswBlindCatch, 1, "盲接", "收束圈最後一刻才出現。手先別慌。", 15, 5, 1),
        stunt(.victoriaHeadwindBank, 2, "逆風反彈", "借側風撞鐵皮，再把鏢接回來。", 20, 8, 2),
        stunt(.victoriaPenguinGap, 2, "企鵝縫", "穿過隊伍，不准碰到任何一隻。", 18, 10, 3),
        stunt(.tasmaniaFogEcho, 3, "霧中回聲", "只靠輪廓與叫聲完成回程。", 18, 16, 2),
        stunt(.tasmaniaDevilWheel, 3, "惡魔輪", "同一鏢清掉輪上四塊競技靶。", 22, 18, 4),
        stunt(.southAustraliaLongThrow, 4, "長路一鏢", "八成力量以上，遠距命中再接住。", 16, 19, 1),
        stunt(.southAustraliaSaltMirror, 4, "鹽鏡", "只打有影子的那一個。", 15, 20, 3),
        stunt(.westernAustraliaSelfieFlash, 5, "自拍閃光", "看 0.4 秒完整路線，剩下自己記。", 16, 27, 2),
        stunt(.westernAustraliaForestNeedle, 5, "森林穿針", "三根樹幹之間只留一條回程線。", 20, 25, 3),
        stunt(.topEndWaterSteps, 6, "水位兩段", "水位變兩次，一鏢路線也得變兩次。", 22, 35, 3),
        stunt(.topEndCrocBell, 6, "鱷口鐘", "不碰鱷魚，只敲後方銅鈴。", 18, 34, 2),
        stunt(.redCentreThermalS, 7, "熱柱 S 線", "借三股熱柱畫出一條 S。", 22, 37, 3),
        stunt(.redCentreStarlightCatch, 7, "星空盲接", "只看地面光點，連續 Perfect。", 20, 41, 3),
        stunt(.queenslandVineGates, 8, "藤蔓三門", "高、中、低三門，一鏢依序穿過。", 20, 43, 3),
        stunt(.queenslandRainforestDrums, 8, "雨林鼓陣", "照顏色敲鼓，引導競技路線。", 24, 48, 3),
        stunt(.actNineChaptersOneThrow, 9, "九章一鏢", "九種老麻煩，塞進同一支鏢。", 25, 53, 9),
        stunt(.actFivePerfectCatches, 9, "完美五接", "連續五次 Perfect。沒有補考。", 25, 54, 5),
    ]

    static func definition(for id: StuntID) -> StuntDefinition {
        all.first { $0.id == id } ?? all[0]
    }

    private static func stunt(
        _ id: StuntID,
        _ chapter: Int,
        _ name: String,
        _ briefing: String,
        _ duration: TimeInterval,
        _ sourceLevelID: Int,
        _ goal: Int
    ) -> StuntDefinition {
        StuntDefinition(
            id: id,
            chapter: chapter,
            name: name,
            briefing: briefing,
            duration: duration,
            sourceLevelID: sourceLevelID,
            goal: goal
        )
    }
}

enum GameRunKind: Equatable, Sendable {
    case campaign(levelID: Int)
    case stunt(StuntID)
    case rodeo
    case bossRush
}

struct GameRunDefinition: Equatable, Sendable {
    let kind: GameRunKind
    let title: String
    let duration: TimeInterval?
    let missedCatchLimit: Int?

    static func campaign(_ level: LevelDefinition) -> GameRunDefinition {
        GameRunDefinition(
            kind: .campaign(levelID: level.id),
            title: level.name,
            duration: level.duration,
            missedCatchLimit: nil
        )
    }

    static func stunt(_ stunt: StuntDefinition) -> GameRunDefinition {
        GameRunDefinition(
            kind: .stunt(stunt.id),
            title: stunt.name,
            duration: stunt.duration,
            missedCatchLimit: 1
        )
    }

    static let rodeo = GameRunDefinition(
        kind: .rodeo,
        title: "Rodeo Run",
        duration: 180,
        missedCatchLimit: 3
    )

    static let bossRush = GameRunDefinition(
        kind: .bossRush,
        title: "Boss Rush",
        duration: nil,
        missedCatchLimit: 3
    )
}
