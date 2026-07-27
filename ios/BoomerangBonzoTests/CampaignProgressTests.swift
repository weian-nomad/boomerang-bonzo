import Foundation
import XCTest
@testable import BoomerangBonzo

final class CampaignProgressTests: XCTestCase {
    func testOnlyFirstLevelStartsUnlocked() {
        let progress = CampaignProgress()

        XCTAssertTrue(progress.isUnlocked(levelID: 1))
        XCTAssertFalse(progress.isUnlocked(levelID: 2))
        XCTAssertFalse(progress.isUnlocked(levelID: 99))
    }

    func testClearingLevelUnlocksNextAndResultsStayMonotonic() {
        var progress = CampaignProgress()

        XCTAssertEqual(
            progress.recordResult(levelID: 1, score: 4_300, cleared: true),
            3
        )
        XCTAssertTrue(progress.isUnlocked(levelID: 2))

        progress.recordResult(levelID: 1, score: 500, cleared: true)
        let record = progress.record(for: 1)
        XCTAssertEqual(record.bestScore, 4_300)
        XCTAssertEqual(record.stars, 3)
        XCTAssertEqual(record.clears, 2)
    }

    func testFailedRunDoesNotCreateProgress() {
        var progress = CampaignProgress()

        XCTAssertEqual(
            progress.recordResult(levelID: 1, score: 9_999, cleared: false),
            0
        )
        XCTAssertEqual(progress.record(for: 1), LevelRecord())
        XCTAssertFalse(progress.isUnlocked(levelID: 2))
    }

    func testStoreRoundTripsAndFallsBackFromCorruptData() throws {
        let suiteName = "CampaignProgressTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = CampaignProgressStore(userDefaults: defaults)

        var progress = CampaignProgress()
        progress.recordResult(levelID: 1, score: 3_100, cleared: true)
        store.save(progress)
        XCTAssertEqual(store.load().record(for: 1).stars, 2)

        defaults.set(Data("not json".utf8), forKey: CampaignProgressStore.storageKey)
        XCTAssertEqual(store.load(), CampaignProgress())

        let obsolete = CampaignProgress(version: 1, records: [
            1: LevelRecord(bestScore: 99_999, stars: 3, clears: 1),
        ])
        defaults.set(
            try JSONEncoder().encode(obsolete),
            forKey: CampaignProgressStore.storageKey
        )
        XCTAssertEqual(store.load(), CampaignProgress())
    }

    func testStoreSanitizesUnknownLevelsAndImpossibleValues() throws {
        let suiteName = "CampaignProgressSanitizeTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = CampaignProgressStore(userDefaults: defaults)

        let raw = CampaignProgress(records: [
            1: LevelRecord(bestScore: -100, stars: 12, clears: -4),
            88: LevelRecord(bestScore: 800, stars: 3, clears: 1),
        ])
        defaults.set(
            try JSONEncoder().encode(raw),
            forKey: CampaignProgressStore.storageKey
        )

        let loaded = store.load()
        XCTAssertEqual(loaded.record(for: 1), LevelRecord(
            bestScore: 0,
            stars: 3,
            clears: 1
        ))
        XCTAssertEqual(loaded.record(for: 88), LevelRecord())
    }
}
