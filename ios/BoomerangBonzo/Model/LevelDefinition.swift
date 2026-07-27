import Foundation

enum CritterKind: String, Codable, CaseIterable, Sendable {
    case kangaroo
    case wombat
    case wallaby
    case muscle
    case superMuscle
}

struct LevelPalette: Codable, Equatable, Sendable {
    let skyTop: String
    let skyBottom: String
    let ground: String
    let accent: String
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
    let briefing: String
    let mechanic: String
    let palette: LevelPalette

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
        LevelDefinition(
            id: 1,
            name: "赤土初投",
            duration: 45,
            goal: 14,
            goalText: "請 14 隻袋鼠讓出鏢道",
            star2Threshold: 3_000,
            star3Threshold: 4_200,
            kind: .kangaroo,
            briefing: "十四隻袋鼠把鏢道當伸展區。輪到你清場。",
            mechanic: "去程、回程都算；飛回底部時點一下接住。",
            palette: LevelPalette(
                skyTop: "#49324F",
                skyBottom: "#E88A55",
                ground: "#9B5C38",
                accent: "#FFD166"
            )
        ),
        LevelDefinition(
            id: 2,
            name: "袋熊低地",
            duration: 55,
            goal: 7,
            goalText: "請 7 隻袋熊結束路障勤務",
            star2Threshold: 4_800,
            star3Threshold: 6_500,
            kind: .wombat,
            briefing: "袋熊很穩。穩到把自己當成了路障。",
            mechanic: "去程讓牠翻面，回程剛好請走；同一支鏢可完成兩段。",
            palette: LevelPalette(
                skyTop: "#344E57",
                skyBottom: "#D69A61",
                ground: "#6F604B",
                accent: "#F2C14E"
            )
        ),
        LevelDefinition(
            id: 3,
            name: "矮袋鼠草叢",
            duration: 60,
            goal: 10,
            goalText: "找出 10 隻矮袋鼠",
            star2Threshold: 6_500,
            star3Threshold: 9_000,
            kind: .wallaby,
            briefing: "草在抖。不是風，是十隻自以為很低調的矮袋鼠。",
            mechanic: "先看草叢預告，再把鏢放進牠固定的落點。",
            palette: LevelPalette(
                skyTop: "#315A62",
                skyBottom: "#E0A663",
                ground: "#54755A",
                accent: "#FFCB69"
            )
        ),
        LevelDefinition(
            id: 4,
            name: "肌肉峽谷",
            duration: 65,
            goal: 6,
            goalText: "拆穿 6 次肌肉表演",
            star2Threshold: 7_800,
            star3Threshold: 10_800,
            kind: .muscle,
            briefing: "牠練的是正面。背面目前沒有預算。",
            mechanic: "正面擺姿勢會擋去程；繞到回程才是空檔。",
            palette: LevelPalette(
                skyTop: "#41334F",
                skyBottom: "#D86C50",
                ground: "#765042",
                accent: "#F9B44D"
            )
        ),
        LevelDefinition(
            id: 5,
            name: "超級肌肉荒野",
            duration: 80,
            goal: 5,
            goalText: "放掉 5 格多餘自信",
            star2Threshold: 10_000,
            star3Threshold: 14_000,
            kind: .superMuscle,
            briefing: "牠有五格自信，還有一條完全不必要的腰帶。",
            mechanic: "前兩格去程開姿勢、回程繞背；中兩格碰到後接住回敬；最後先接鏢充成金色，再投一次收工。",
            palette: LevelPalette(
                skyTop: "#2C223B",
                skyBottom: "#C65345",
                ground: "#5D3D38",
                accent: "#FFD25A"
            )
        ),
    ]
}
