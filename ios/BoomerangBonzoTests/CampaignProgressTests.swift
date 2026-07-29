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
        XCTAssertEqual(record.earnedBadges, [.completion])
    }

    func testChapterUnlockRequiresPreviousBossAndChapterLevelsStaySequential() {
        var progress = CampaignProgress()

        progress.records[5] = LevelRecord(
            bestScore: 1,
            stars: 1,
            clears: 1,
            earnedBadges: [.completion]
        )
        XCTAssertFalse(progress.isUnlocked(levelID: 7))

        progress.records[6] = LevelRecord(
            bestScore: 1,
            stars: 1,
            clears: 1,
            earnedBadges: [.completion]
        )
        XCTAssertTrue(progress.isUnlocked(levelID: 7))
        XCTAssertFalse(progress.isUnlocked(levelID: 8))

        progress.records[7] = LevelRecord(
            bestScore: 1,
            stars: 1,
            clears: 1,
            earnedBadges: [.completion]
        )
        XCTAssertTrue(progress.isUnlocked(levelID: 8))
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
        let level = try XCTUnwrap(LevelDefinition.level(id: 1))

        var progress = CampaignProgress()
        progress.recordResult(
            levelID: 1,
            score: level.star2Threshold,
            cleared: true
        )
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

    func testV2MigrationGrandfathersBadgesMovesOldBossAndKeepsLegacyKey() throws {
        let suiteName = "CampaignProgressV2Migration-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = CampaignProgressStore(userDefaults: defaults)
        let legacyJSON = """
        {
          "version": 2,
          "records": {
            "1": {"bestScore": 100, "stars": 1, "clears": 1},
            "2": {"bestScore": 200, "stars": 2, "clears": 2},
            "3": {"bestScore": 300, "stars": 3, "clears": 3},
            "4": {"bestScore": 400, "stars": 2, "clears": 4},
            "5": {"bestScore": 500, "stars": 3, "clears": 4}
          }
        }
        """
        let legacyData = Data(legacyJSON.utf8)
        defaults.set(
            legacyData,
            forKey: CampaignProgressStore.legacyV2StorageKey
        )

        let migrated = store.load()

        XCTAssertEqual(migrated.version, CampaignProgress.schemaVersion)
        XCTAssertEqual(
            migrated.record(for: 1).earnedBadges,
            [.completion]
        )
        XCTAssertEqual(
            migrated.record(for: 2).earnedBadges,
            [.completion, .technique]
        )
        XCTAssertEqual(
            migrated.record(for: 3).earnedBadges,
            [.completion, .technique, .mastery]
        )
        XCTAssertEqual(migrated.record(for: 1).bestScore, 100)
        XCTAssertEqual(migrated.record(for: 2).bestScore, 200)
        XCTAssertEqual(migrated.record(for: 3).bestScore, 300)
        XCTAssertEqual(migrated.record(for: 4).bestScore, 400)
        XCTAssertEqual(migrated.record(for: 4).clears, 4)
        XCTAssertEqual(
            migrated.record(for: 5),
            LevelRecord(
                bestScore: 0,
                stars: 1,
                clears: 1,
                earnedBadges: [.completion]
            )
        )
        XCTAssertEqual(migrated.record(for: 6).bestScore, 500)
        XCTAssertEqual(migrated.record(for: 6).stars, 3)
        XCTAssertEqual(migrated.record(for: 6).clears, 4)
        XCTAssertEqual(
            migrated.record(for: 6).earnedBadges,
            [.completion, .technique, .mastery]
        )
        XCTAssertTrue(migrated.isUnlocked(levelID: 7))
        XCTAssertEqual(
            defaults.data(
                forKey: CampaignProgressStore.legacyV2StorageKey
            ),
            legacyData
        )
        XCTAssertNotNil(
            defaults.data(forKey: CampaignProgressStore.storageKey)
        )
    }

    func testCompletedV3TakesPrecedenceOverLaterLegacyChanges() throws {
        let suiteName = "CampaignProgressMigrationOnce-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = CampaignProgressStore(userDefaults: defaults)

        defaults.set(
            Data("""
            {"version":2,"records":{"1":{"bestScore":100,"stars":1,"clears":1}}}
            """.utf8),
            forKey: CampaignProgressStore.legacyV2StorageKey
        )
        XCTAssertEqual(store.load().record(for: 1).bestScore, 100)

        defaults.set(
            Data("""
            {"version":2,"records":{"1":{"bestScore":999,"stars":3,"clears":9}}}
            """.utf8),
            forKey: CampaignProgressStore.legacyV2StorageKey
        )
        XCTAssertEqual(store.load().record(for: 1).bestScore, 100)
    }

    func testResultMetricsMergeBestValuesAndCollectibleIDs() {
        var progress = CampaignProgress()
        let first = GameResult(
            levelID: 1,
            score: 3_100,
            stars: 2,
            isCleared: true,
            bestCombo: 4,
            bestThrow: 2,
            goalCount: 14,
            metrics: RunMetrics(
                outboundHits: 5,
                returnHits: 2,
                weakpointHits: 1,
                perfectCatches: 2,
                missedCatches: 1,
                protectedHits: 0,
                maxCombo: 3,
                catchRate: 0.75,
                collectedCollectibleIDs: ["nsw-harbour"]
            )
        )
        progress.recordResult(first, earnedBadges: [.technique])

        let second = GameResult(
            levelID: 1,
            score: 4_300,
            stars: 3,
            isCleared: true,
            bestCombo: 7,
            bestThrow: 3,
            goalCount: 14,
            metrics: RunMetrics(
                outboundHits: 3,
                returnHits: 8,
                weakpointHits: 4,
                perfectCatches: 5,
                missedCatches: 0,
                protectedHits: 1,
                maxCombo: 6,
                catchRate: 0.9,
                collectedCollectibleIDs: ["nsw-gumleaf"]
            )
        )
        progress.recordResult(second, earnedBadges: [.mastery])

        let record = progress.record(for: 1)
        XCTAssertEqual(
            record.earnedBadges,
            [.completion, .technique, .mastery]
        )
        XCTAssertEqual(record.bestMetrics.outboundHits, 5)
        XCTAssertEqual(record.bestMetrics.returnHits, 8)
        XCTAssertEqual(record.bestMetrics.weakpointHits, 4)
        XCTAssertEqual(record.bestMetrics.perfectCatches, 5)
        XCTAssertEqual(record.bestMetrics.missedCatches, 1)
        XCTAssertEqual(record.bestMetrics.protectedHits, 1)
        XCTAssertEqual(record.bestMetrics.maxCombo, 7)
        XCTAssertEqual(record.bestMetrics.catchRate, 0.9)
        XCTAssertEqual(
            record.bestMetrics.collectedCollectibleIDs,
            ["nsw-harbour", "nsw-gumleaf"]
        )
    }

    func testRunMetricsSanitizeImpossibleValuesAndDecodeMissingFields() throws {
        let decoded = try JSONDecoder().decode(
            RunMetrics.self,
            from: Data(#"{"outboundHits":4}"#.utf8)
        )
        XCTAssertEqual(decoded.outboundHits, 4)
        XCTAssertEqual(decoded.returnHits, 0)
        XCTAssertEqual(decoded.collectedCollectibleIDs, [])

        let sanitized = RunMetrics(
            outboundHits: -1,
            returnHits: -2,
            weakpointHits: -3,
            perfectCatches: -4,
            missedCatches: -5,
            protectedHits: -6,
            maxCombo: -7,
            catchRate: 1.8,
            collectedCollectibleIDs: ["  ", " nsw-harbour "]
        ).sanitized()
        XCTAssertEqual(sanitized.outboundHits, 0)
        XCTAssertEqual(sanitized.returnHits, 0)
        XCTAssertEqual(sanitized.maxCombo, 0)
        XCTAssertEqual(sanitized.catchRate, 1)
        XCTAssertEqual(
            sanitized.collectedCollectibleIDs,
            ["nsw-harbour"]
        )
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

    func testRoadBadgeCosmeticsUnlockAtTheFiveSpecifiedThresholds() {
        XCTAssertEqual(
            RoadBadgeCosmeticCatalog.all.map(\.threshold),
            [18, 45, 81, 120, 162]
        )

        var progress = CampaignProgress()
        var badgesRemaining = 162
        for level in LevelDefinition.all {
            let count = min(3, badgesRemaining)
            let kinds = Set(RoadBadgeKind.allCases.prefix(count))
            progress.records[level.id] = LevelRecord(
                stars: count,
                clears: count > 0 ? 1 : 0,
                earnedBadges: kinds
            )
            badgesRemaining -= count
        }

        XCTAssertEqual(progress.earnedBadgeCount, 162)
        XCTAssertEqual(
            progress.unlockedCosmetics,
            Set(RoadBadgeCosmeticID.allCases)
        )
    }
}
