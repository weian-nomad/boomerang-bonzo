import Foundation

struct GameResult: Equatable, Sendable {
    let levelID: Int
    let score: Int
    let stars: Int
    let isCleared: Bool
    let bestCombo: Int
    let bestThrow: Int
    let goalCount: Int

    init(
        levelID: Int,
        score: Int,
        stars: Int,
        isCleared: Bool,
        bestCombo: Int,
        bestThrow: Int,
        goalCount: Int
    ) {
        self.levelID = levelID
        self.score = score
        self.stars = stars
        self.isCleared = isCleared
        self.bestCombo = bestCombo
        self.bestThrow = bestThrow
        self.goalCount = goalCount
    }
}
