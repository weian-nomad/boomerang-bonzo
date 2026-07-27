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

    func testPassFeverAndMultiTargetScoring() {
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 100,
                pass: .outbound,
                combo: 0,
                isFever: false
            ),
            100
        )
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 100,
                pass: .returning,
                combo: 0,
                isFever: false
            ),
            125
        )
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 100,
                pass: .returning,
                combo: 0,
                isFever: true
            ),
            188
        )
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 100,
                pass: .outbound,
                combo: 0,
                isFever: false,
                targetsHit: 3
            ),
            180
        )
    }

    func testPartialHitIsWorthTwentyFiveBeforeMultipliers() {
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 500,
                pass: .outbound,
                combo: 0,
                isFever: false,
                isPartial: true
            ),
            25
        )
        XCTAssertEqual(
            GameScoring.hitPoints(
                basePoints: 500,
                pass: .returning,
                combo: 3,
                isFever: false,
                isPartial: true
            ),
            39
        )
    }

    func testCatchOnlyScoresAfterAUsefulThrow() {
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
                combo: 8,
                didHitDuringThrow: true,
                isPerfect: true
            ),
            240
        )
    }
}
