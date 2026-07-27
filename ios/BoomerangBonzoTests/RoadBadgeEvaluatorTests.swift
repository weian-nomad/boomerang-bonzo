import XCTest
@testable import BoomerangBonzo

final class RoadBadgeEvaluatorTests: XCTestCase {
    func testEveryCampaignLevelHasAnExecutableTechniqueRule() {
        XCTAssertEqual(LevelDefinition.all.count, 54)

        for level in LevelDefinition.all {
            let requirement = RoadBadgeEvaluator.techniqueRequirement(
                for: level
            )
            let strongResult = result(
                for: level,
                score: level.star3Threshold,
                metrics: strongMetrics
            )
            let badges = RoadBadgeEvaluator.evaluate(
                level: level,
                result: strongResult
            )

            XCTAssertTrue(
                requirement.isSatisfied(by: strongMetrics),
                "Level \(level.id) has no achievable technique rule"
            )
            XCTAssertEqual(
                badges,
                [.completion, .technique, .mastery],
                "Level \(level.id) does not award all badges for a strong run"
            )
        }
    }

    func testCompletionRequiresMatchingClearedResult() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 1))

        XCTAssertEqual(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level, cleared: false)
            ),
            []
        )
        XCTAssertEqual(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level, levelID: 2)
            ),
            []
        )
        XCTAssertEqual(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level)
            ),
            [.completion]
        )
    }

    func testApexWeakPointTechniqueUsesWeakpointMetric() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 2))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .weakpointHits(minimum: 1)
        )

        XCTAssertEqual(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level)
            ),
            [.completion]
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(weakpointHits: 1)
                )
            ).contains(.technique)
        )
    }

    func testProtectedLaneTechniqueRequiresZeroProtectedHits() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 5))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .noProtectedHits
        )

        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level)
            ).contains(.technique)
        )
        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(protectedHits: 1)
                )
            ).contains(.technique)
        )
    }

    func testRearArmorTechniqueRequiresBothPasses() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 4))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .outboundAndReturn(minimumEach: 1)
        )

        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(outboundHits: 2)
                )
            ).contains(.technique)
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(outboundHits: 1, returnHits: 1)
                )
            ).contains(.technique)
        )
    }

    func testThreeLaneTechniqueUsesThreeTotalHits() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 3))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .totalHits(minimum: 3)
        )

        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(outboundHits: 1, returnHits: 1)
                )
            ).contains(.technique)
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(outboundHits: 2, returnHits: 1)
                )
            ).contains(.technique)
        )
    }

    func testMovingCatchTechniqueUsesPerfectCatch() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 17))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .perfectCatches(minimum: 1)
        )

        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(catchRate: 1)
                )
            ).contains(.technique)
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(perfectCatches: 1)
                )
            ).contains(.technique)
        )
    }

    func testLimitedMissesTechniqueUsesAccuracyAndMissCap() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 53))
        XCTAssertEqual(
            RoadBadgeEvaluator.techniqueRequirement(for: level),
            .catchAccuracy(minimum: 2.0 / 3.0, maximumMisses: 2)
        )

        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(
                        missedCatches: 2,
                        catchRate: 0.75
                    )
                )
            ).contains(.technique)
        )
        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    metrics: RunMetrics(
                        missedCatches: 3,
                        catchRate: 0.8
                    )
                )
            ).contains(.technique)
        )
    }

    func testMasteryRequiresStarThreeScoreAndInferredFinalCatch() throws {
        let level = try XCTUnwrap(LevelDefinition.level(id: 2))

        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    score: level.star3Threshold - 1,
                    metrics: RunMetrics(
                        perfectCatches: 1,
                        catchRate: 1
                    )
                )
            ).contains(.mastery)
        )
        XCTAssertFalse(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    score: level.star3Threshold,
                    metrics: RunMetrics(weakpointHits: 1)
                )
            ).contains(.mastery)
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    score: level.star3Threshold,
                    metrics: RunMetrics(
                        weakpointHits: 1,
                        catchRate: 1
                    )
                )
            ).contains(.mastery)
        )
        XCTAssertTrue(
            RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    score: level.star3Threshold,
                    metrics: RunMetrics(
                        weakpointHits: 1,
                        perfectCatches: 1,
                        missedCatches: 0
                    )
                )
            ).contains(.mastery)
        )
    }

    func testStrongerRunNeverLosesAnEarnedBadgeAcrossAllLevels() {
        for level in LevelDefinition.all {
            let baseline = RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(for: level)
            )
            let stronger = RoadBadgeEvaluator.evaluate(
                level: level,
                result: result(
                    for: level,
                    score: level.star3Threshold,
                    metrics: strongMetrics
                )
            )
            XCTAssertTrue(
                baseline.isSubset(of: stronger),
                "Level \(level.id) badge result is not monotonic"
            )
        }
    }

    private var strongMetrics: RunMetrics {
        RunMetrics(
            outboundHits: 20,
            returnHits: 20,
            weakpointHits: 10,
            perfectCatches: 10,
            missedCatches: 0,
            protectedHits: 0,
            maxCombo: 20,
            catchRate: 1
        )
    }

    private func result(
        for level: LevelDefinition,
        levelID: Int? = nil,
        score: Int = 0,
        cleared: Bool = true,
        metrics: RunMetrics = RunMetrics()
    ) -> GameResult {
        GameResult(
            levelID: levelID ?? level.id,
            score: score,
            stars: level.stars(score: score, cleared: cleared),
            isCleared: cleared,
            bestCombo: metrics.maxCombo,
            bestThrow: metrics.outboundHits + metrics.returnHits,
            goalCount: cleared ? level.goal : 0,
            metrics: metrics
        )
    }
}
