import XCTest
@testable import BoomerangBonzo

final class PlayerProfileTests: XCTestCase {
    func testCatalogContainsThreeSidegradeBoomerangs() {
        XCTAssertEqual(TourBoomerangCatalog.all.count, 3)
        XCTAssertEqual(
            Set(TourBoomerangCatalog.all.map(\.id)),
            Set(TourBoomerangID.allCases)
        )
        XCTAssertEqual(
            TourBoomerangCatalog.definition(for: .redgumClassic).stats.catchRadius,
            26
        )
        XCTAssertEqual(
            TourBoomerangCatalog.definition(for: .hooktail).stats.returnCurve,
            1.35
        )
        XCTAssertEqual(
            TourBoomerangCatalog.definition(for: .ironbark).stats.armorBreaksPerThrow,
            1
        )
    }

    func testCollectionHasThreeSouvenirsPerChapterAtFixedSlots() {
        XCTAssertEqual(RooBallsCollection.all.count, 27)
        XCTAssertEqual(
            Set(RooBallsCollection.all.map(\.id)),
            Set(RooBallsSouvenirID.allCases)
        )

        for chapter in 1...9 {
            let chapterItems = RooBallsCollection.all.filter {
                $0.chapter == chapter
            }
            XCTAssertEqual(chapterItems.count, 3)
            XCTAssertEqual(
                chapterItems.map(\.levelID).sorted(),
                [chapter * 6 - 4, chapter * 6 - 2, chapter * 6]
            )
        }
    }

    func testCollectionDoesNotConsumeSouvenirs() {
        var profile = PlayerProfile()
        XCTAssertTrue(profile.collect(.harbour))
        XCTAssertFalse(profile.collect(.harbour))
        XCTAssertEqual(profile.souvenirCount, 1)
        XCTAssertTrue(profile.collectedSouvenirs.contains(.harbour))
    }

    func testBoomerangsUnlockOnlyAfterSpecifiedChapterBoss() {
        var campaign = CampaignProgress()
        let profile = PlayerProfile()

        XCTAssertTrue(
            profile.isBoomerangUnlocked(.redgumClassic, campaign: campaign)
        )
        XCTAssertFalse(profile.isBoomerangUnlocked(.hooktail, campaign: campaign))
        XCTAssertFalse(profile.isBoomerangUnlocked(.ironbark, campaign: campaign))

        _ = campaign.recordResult(levelID: 18, score: 10_000, cleared: true)
        XCTAssertTrue(profile.isBoomerangUnlocked(.hooktail, campaign: campaign))
        XCTAssertFalse(profile.isBoomerangUnlocked(.ironbark, campaign: campaign))

        _ = campaign.recordResult(levelID: 36, score: 10_000, cleared: true)
        XCTAssertTrue(profile.isBoomerangUnlocked(.ironbark, campaign: campaign))
    }

    func testLockedBoomerangCannotBeEquipped() {
        var profile = PlayerProfile()
        XCTAssertFalse(
            profile.equip(.hooktail, campaign: CampaignProgress())
        )
        XCTAssertEqual(profile.equippedBoomerang, .redgumClassic)
    }

    func testProfileStoreRoundTripsAndSanitizesRecords() {
        let suite = "PlayerProfileTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PlayerProfileStore(userDefaults: defaults, key: "profile")

        var profile = PlayerProfile(
            collectedSouvenirs: [.harbour, .champion],
            stuntRecords: [
                "stunt.nsw.1": BonusRunRecord(
                    completed: true,
                    bestScore: -20,
                    bestCombo: -3,
                    bestCatchRate: 4
                ),
            ]
        )
        profile.rodeoRecord = BonusRunRecord(
            completed: true,
            bestScore: 12_000,
            bestCombo: 14,
            bestCatchRate: 0.86
        )
        store.save(profile)

        let loaded = store.load()
        XCTAssertEqual(loaded.souvenirCount, 2)
        XCTAssertEqual(loaded.stuntRecords["stunt.nsw.1"]?.bestScore, 0)
        XCTAssertEqual(
            loaded.stuntRecords["stunt.nsw.1"]?.bestCatchRate,
            1
        )
        XCTAssertEqual(loaded.rodeoRecord.bestScore, 12_000)
        XCTAssertEqual(loaded.rodeoRecord.bestCatchRate, 0.86)
    }

    func testBonusRecordDecodesLegacyDataWithoutCatchRate() throws {
        let record = try JSONDecoder().decode(
            BonusRunRecord.self,
            from: Data(
                #"{"completed":true,"bestScore":90,"bestCombo":3}"#.utf8
            )
        )

        XCTAssertEqual(record.bestCatchRate, 0)
        XCTAssertEqual(record.bestScore, 90)
    }

    func testSettingsStoreClampsVolume() {
        let suite = "GameSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = GameSettingsStore(userDefaults: defaults, key: "settings")

        store.save(
            GameSettings(
                hapticsEnabled: false,
                effectsVolume: 4,
                musicVolume: -2,
                reduceMotion: true,
                highContrastWeakpoints: true,
                expandedCatchAssist: true,
                slowMotionMissReplay: true
            )
        )

        let loaded = store.load()
        XCTAssertEqual(loaded.effectsVolume, 1)
        XCTAssertEqual(loaded.musicVolume, 0)
        XCTAssertFalse(loaded.hapticsEnabled)
        XCTAssertTrue(loaded.reduceMotion)
    }
}
