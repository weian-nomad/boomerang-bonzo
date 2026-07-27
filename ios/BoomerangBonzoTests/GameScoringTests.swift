import XCTest
@testable import BoomerangBonzo

final class GameScoringTests: XCTestCase {
    func testComboTierBoundaries() {
        XCTAssertEqual(GameScoring.comboTier(for: -1), .steady)
        XCTAssertEqual(GameScoring.comboTier(for: 2), .steady)
        XCTAssertEqual(GameScoring.comboTier(for: 3), .warm)
        XCTAssertEqual(GameScoring.comboTier(for: 6), .hot)
        XCTAssertEqual(GameScoring.comboTier(for: 9), .ridiculous)
    }

    func testCompletionBasePointsStayTunedPerCritter() {
        XCTAssertEqual(GameScoring.completionBasePoints(for: .kangaroo), 100)
        XCTAssertEqual(GameScoring.completionBasePoints(for: .wombat), 400)
        XCTAssertEqual(GameScoring.completionBasePoints(for: .wallaby), 400)
        XCTAssertEqual(GameScoring.completionBasePoints(for: .muscle), 800)
        XCTAssertEqual(
            GameScoring.completionBasePoints(for: .superMuscle),
            1_500
        )
    }

    func testPassFeverAndDistinctTargetBonusUseGameplayOrder() {
        XCTAssertEqual(
            GameScoring.completionPoints(
                kind: .kangaroo,
                pass: .outbound,
                combo: 0,
                isFever: false,
                distinctTargetsHit: 1
            ),
            100
        )
        XCTAssertEqual(
            GameScoring.completionPoints(
                kind: .kangaroo,
                pass: .returning,
                combo: 0,
                isFever: false,
                distinctTargetsHit: 1
            ),
            125
        )
        XCTAssertEqual(
            GameScoring.completionPoints(
                kind: .kangaroo,
                pass: .returning,
                combo: 0,
                isFever: true,
                distinctTargetsHit: 1
            ),
            188
        )
        XCTAssertEqual(
            GameScoring.completionPoints(
                kind: .kangaroo,
                pass: .outbound,
                combo: 3,
                isFever: true,
                distinctTargetsHit: 2
            ),
            263
        )
        XCTAssertEqual(
            GameScoring.completionPoints(
                kind: .kangaroo,
                pass: .outbound,
                combo: 0,
                isFever: false,
                distinctTargetsHit: 3
            ),
            180
        )
    }

    func testPartialHitKeepsTwentyFivePointHandfeelAndOnlyUsesCombo() {
        XCTAssertEqual(GameScoring.partialPoints(combo: 0), 25)
        XCTAssertEqual(GameScoring.partialPoints(combo: 3), 31)
        XCTAssertEqual(GameScoring.partialPoints(combo: 9), 50)
    }

    func testBossPointsUseComboAndFever() {
        XCTAssertEqual(GameScoring.bossPoints(combo: 0, isFever: false), 1_500)
        XCTAssertEqual(GameScoring.bossPoints(combo: 3, isFever: true), 2_813)
    }

    func testCatchUsesThirtyFiveOrSeventyAndRequiresUsefulThrow() {
        XCTAssertEqual(
            GameScoring.catchPoints(
                combo: 8,
                didHitDuringThrow: false,
                isPerfect: true
            ),
            0
        )
        XCTAssertEqual(
            GameScoring.catchPoints(
                combo: 0,
                didHitDuringThrow: true,
                isPerfect: false
            ),
            35
        )
        XCTAssertEqual(
            GameScoring.catchPoints(
                combo: 0,
                didHitDuringThrow: true,
                isPerfect: true
            ),
            70
        )
        XCTAssertEqual(
            GameScoring.catchPoints(
                combo: 8,
                didHitDuringThrow: true,
                isPerfect: true
            ),
            105
        )
    }
}
