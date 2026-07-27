import XCTest
@testable import BoomerangBonzo

final class LevelDefinitionTests: XCTestCase {
    func testCampaignContainsFiftyFourOrderedLevelsInNineChapters() {
        XCTAssertEqual(LevelDefinition.all.count, 54)
        XCTAssertEqual(LevelDefinition.all.map(\.id), Array(1...54))
        XCTAssertEqual(CampaignChapter.allCases.count, 9)

        for chapter in CampaignChapter.allCases {
            let levels = LevelDefinition.all.filter { $0.chapter == chapter }
            XCTAssertEqual(levels.count, 6, chapter.name)
            XCTAssertEqual(levels.map(\.chapterIndex), Array(repeating: chapter.rawValue, count: 6))
            XCTAssertEqual(levels.map(\.slot), Array(1...6))
        }
    }

    func testLegacyLevelIdentifiersRemainMigrationAnchors() {
        XCTAssertEqual(Array(LevelDefinition.all.prefix(5)).map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(Array(LevelDefinition.all.prefix(5)).map(\.chapter), Array(repeating: .newSouthWales, count: 5))
    }

    func testEveryChapterEndsWithExactlyOneBoss() {
        let bosses = LevelDefinition.all.filter(\.isBoss)
        XCTAssertEqual(bosses.count, 9)
        XCTAssertEqual(bosses.map(\.id), [6, 12, 18, 24, 30, 36, 42, 48, 54])
        XCTAssertTrue(bosses.allSatisfy { $0.slot == 6 })
        XCTAssertEqual(Set(bosses.map(\.chapter)), Set(CampaignChapter.allCases))

        for level in LevelDefinition.all {
            XCTAssertEqual(level.isBoss, level.slot == 6)
            if level.isBoss {
                XCTAssertEqual(level.rules.throwPattern, .phaseSequence)
                XCTAssertEqual(level.rules.targetMotion, .bossArena)
                XCTAssertEqual(level.rules.maxActiveTargets, 1)
                XCTAssertTrue(level.rules.requiresCatch)
            }
        }
    }

    func testFieldGuideContainsAndUsesExactlyFortyFiveNativeSpecies() {
        XCTAssertEqual(AustralianSpecies.allCases.count, 45)
        let usedSpecies = Set(LevelDefinition.all.flatMap(\.species).map(\.species))
        XCTAssertEqual(usedSpecies.count, 45)
        XCTAssertEqual(usedSpecies, Set(AustralianSpecies.allCases))

        let roles = Set(LevelDefinition.all.flatMap(\.species).map(\.role))
        XCTAssertEqual(roles, Set(SpeciesRole.allCases))
    }

    func testSouvenirsOccupySlotsTwoFourAndSixInEveryChapter() {
        let collectibleLevels = LevelDefinition.all.filter { $0.souvenirSlot != nil }
        XCTAssertEqual(collectibleLevels.count, 27)

        for chapter in CampaignChapter.allCases {
            let chapterCollectibles = collectibleLevels.filter { $0.chapter == chapter }
            XCTAssertEqual(chapterCollectibles.map(\.slot), [2, 4, 6])
            XCTAssertEqual(chapterCollectibles.compactMap(\.souvenirSlot).map(\.sequence), [1, 2, 3])
            XCTAssertEqual(
                chapterCollectibles.compactMap(\.souvenirSlot).map(\.label),
                chapter.souvenirLabels
            )
        }
    }

    func testEveryLevelHasUniqueMechanicIdentityAndThreeBadgeRules() {
        XCTAssertEqual(Set(LevelDefinition.all.map(\.mechanicID)).count, 54)

        for level in LevelDefinition.all {
            XCTAssertFalse(level.mechanicID.isEmpty)
            XCTAssertFalse(level.mechanic.isEmpty)
            XCTAssertFalse(level.modifiers.isEmpty)
            XCTAssertEqual(level.badges.all.count, 3)
            XCTAssertEqual(Set(level.badges.all.map(\.id)).count, 3)
            XCTAssertTrue(level.badges.all.allSatisfy { !$0.text.isEmpty })
        }
    }

    func testReusableArchetypesAndRulesStayWithinSceneBudget() {
        XCTAssertLessThan(Set(LevelDefinition.all.map(\.archetype)).count, LevelDefinition.all.count)

        for level in LevelDefinition.all {
            XCTAssertGreaterThan(level.duration, 0)
            XCTAssertGreaterThan(level.goal, 0)
            XCTAssertGreaterThan(level.star3Threshold, level.star2Threshold)
            XCTAssertGreaterThan(level.rules.hitsToComplete, 0)
            XCTAssertGreaterThan(level.rules.maxActiveTargets, 0)
            XCTAssertLessThanOrEqual(level.rules.maxActiveTargets, 8)
            XCTAssertGreaterThanOrEqual(level.rules.telegraphDuration, 0)
            XCTAssertFalse(level.goalText.isEmpty)
            XCTAssertFalse(level.briefing.isEmpty)
        }
    }

    func testStarThresholdsAreInclusiveAndRequireClear() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 2))
        XCTAssertEqual(level.stars(score: 99_999, cleared: false), 0)
        XCTAssertEqual(level.stars(score: level.star2Threshold - 1, cleared: true), 1)
        XCTAssertEqual(level.stars(score: level.star2Threshold, cleared: true), 2)
        XCTAssertEqual(level.stars(score: level.star3Threshold - 1, cleared: true), 2)
        XCTAssertEqual(level.stars(score: level.star3Threshold, cleared: true), 3)
    }

    func testBadgeScoreThresholdsStayInsideTheFixedScoringEnvelope() {
        for level in LevelDefinition.all {
            XCTAssertEqual(level.star2Threshold, level.goal * 115)
            XCTAssertEqual(level.star3Threshold, level.goal * 160)
            XCTAssertLessThanOrEqual(
                level.star3Threshold,
                level.goal * ThrowHitKind.weakpoint.basePoints,
                "Level \(level.id) mastery threshold exceeds its fixed-score envelope"
            )
        }
    }

    func testCampaignCopyContainsNoRestrictedCulturalShortcuts() {
        let bannedTerms = [
            "Uluru",
            "Uluṟu",
            "Tjukurpa",
            "Kakadu",
            "岩畫",
            "點畫",
            "圖騰",
            "部落",
            "didgeridoo",
        ]
        let campaignCopy = LevelDefinition.all.flatMap { level in
            [
                level.name,
                level.goalText,
                level.briefing,
                level.mechanic,
                level.chapter.name,
            ] + level.badges.all.map(\.text)
        }.joined(separator: "\n")

        for term in bannedTerms {
            XCTAssertFalse(campaignCopy.localizedCaseInsensitiveContains(term), term)
        }
    }
}
