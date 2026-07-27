import XCTest
@testable import BoomerangBonzo

final class LevelDefinitionTests: XCTestCase {
    func testCampaignContainsFiveOrderedLevelsWithExpectedRules() {
        XCTAssertEqual(LevelDefinition.all.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(LevelDefinition.all.map(\.duration), [45, 55, 60, 65, 80])
        XCTAssertEqual(LevelDefinition.all.map(\.goal), [14, 7, 10, 6, 5])
        XCTAssertEqual(
            LevelDefinition.all.map(\.star2Threshold),
            [3_000, 4_800, 6_500, 7_800, 10_000]
        )
        XCTAssertEqual(
            LevelDefinition.all.map(\.star3Threshold),
            [4_200, 6_500, 9_000, 10_800, 14_000]
        )
        XCTAssertEqual(
            LevelDefinition.all.map(\.kind),
            [.kangaroo, .wombat, .wallaby, .muscle, .superMuscle]
        )
    }

    func testStarThresholdsAreInclusiveAndRequireClear() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 2))

        XCTAssertEqual(level.stars(score: 99_999, cleared: false), 0)
        XCTAssertEqual(level.stars(score: 4_799, cleared: true), 1)
        XCTAssertEqual(level.stars(score: 4_800, cleared: true), 2)
        XCTAssertEqual(level.stars(score: 6_499, cleared: true), 2)
        XCTAssertEqual(level.stars(score: 6_500, cleared: true), 3)
    }
}
