import XCTest
@testable import BoomerangBonzo

final class BonusModeDefinitionTests: XCTestCase {
    func testStuntCatalogHasTwoPerChapter() {
        XCTAssertEqual(StuntCatalog.all.count, 18)
        XCTAssertEqual(
            Set(StuntCatalog.all.map(\.id)),
            Set(StuntID.allCases)
        )
        for chapter in 1...9 {
            XCTAssertEqual(
                StuntCatalog.all.filter { $0.chapter == chapter }.count,
                2
            )
        }
    }

    func testStuntsStayWithinSpecifiedDurationRange() {
        XCTAssertTrue(
            StuntCatalog.all.allSatisfy {
                (10...25).contains($0.duration)
            }
        )
    }

    func testExtraModesAreOfflineFiniteDefinitions() {
        XCTAssertEqual(GameRunDefinition.rodeo.duration, 180)
        XCTAssertEqual(GameRunDefinition.rodeo.missedCatchLimit, 3)
        XCTAssertNil(GameRunDefinition.bossRush.duration)
        XCTAssertEqual(GameRunDefinition.bossRush.missedCatchLimit, 3)
    }
}
