import CoreGraphics
import XCTest
@testable import BoomerangBonzo

final class GameCoreTests: XCTestCase {
    func testThrowLedgerKeepsHitsPendingUntilCatchAndAddsDistinctBonuses() {
        var ledger = ThrowLedger()

        XCTAssertEqual(
            ledger.recordHit(targetID: "one", kind: .outbound),
            ThrowHitAward(
                basePoints: 100,
                distinctTargetBonus: 0,
                totalPoints: 100,
                distinctTargetCount: 1,
                isNewDistinctTarget: true
            )
        )
        XCTAssertEqual(
            ledger.recordHit(targetID: "two", kind: .returning).totalPoints,
            150
        )
        XCTAssertEqual(
            ledger.recordHit(targetID: "three", kind: .weakpoint).totalPoints,
            300
        )
        XCTAssertEqual(
            ledger.recordHit(targetID: "four", kind: .outbound).totalPoints,
            200
        )
        XCTAssertEqual(
            ledger.recordHit(targetID: "four", kind: .returning),
            ThrowHitAward(
                basePoints: 150,
                distinctTargetBonus: 0,
                totalPoints: 150,
                distinctTargetCount: 4,
                isNewDistinctTarget: false
            )
        )

        XCTAssertEqual(ledger.pendingScore, 900)
        XCTAssertEqual(ledger.bankedScore, 0)
        XCTAssertEqual(ledger.combo, 0)

        let settlement = ledger.commitCaughtThrow()
        XCTAssertEqual(settlement.committedPoints, 900)
        XCTAssertEqual(settlement.bankedScore, 900)
        XCTAssertEqual(settlement.combo, 1)
        XCTAssertEqual(ledger.pendingScore, 0)
        XCTAssertEqual(ledger.distinctTargetCount, 0)
    }

    func testThrowLedgerMissDiscardsPendingAndResetsComboOnly() {
        var ledger = ThrowLedger()
        ledger.recordHit(targetID: "first", kind: .outbound)
        ledger.commitCaughtThrow()
        ledger.recordHit(targetID: "second", kind: .returning)

        let settlement = ledger.discardMissedThrow()

        XCTAssertEqual(settlement.outcome, .missed)
        XCTAssertEqual(settlement.committedPoints, 0)
        XCTAssertEqual(settlement.discardedPoints, 150)
        XCTAssertEqual(ledger.bankedScore, 100)
        XCTAssertEqual(ledger.pendingScore, 0)
        XCTAssertEqual(ledger.combo, 0)
        XCTAssertEqual(ledger.distinctTargetCount, 0)
    }

    func testEmptyCatchDoesNotIncreaseComboAndDistinctTargetsResetPerThrow() {
        var ledger = ThrowLedger()
        ledger.commitCaughtThrow()
        XCTAssertEqual(ledger.combo, 0)

        ledger.recordHit(targetID: "same", kind: .outbound)
        ledger.discardMissedThrow()
        let nextThrow = ledger.recordHit(
            targetID: "same",
            kind: .outbound
        )
        XCTAssertTrue(nextThrow.isNewDistinctTarget)
        XCTAssertEqual(nextThrow.distinctTargetCount, 1)
    }

    func testCatchControllerMovesOnlyInsideBottomTwentyTwoPercent() {
        var controller = CatchController(
            playfield: CGRect(x: 10, y: 20, width: 200, height: 100),
            catcherPosition: CGPoint(x: 110, y: 30)
        )

        XCTAssertEqual(controller.movementBand.maxY, 42, accuracy: 0.000_001)
        XCTAssertTrue(
            controller.moveHorizontally(
                toward: CGPoint(x: 300, y: 42)
            )
        )
        XCTAssertEqual(controller.catcherPosition, CGPoint(x: 210, y: 30))

        XCTAssertFalse(
            controller.moveHorizontally(
                toward: CGPoint(x: 50, y: 42.01)
            )
        )
        XCTAssertEqual(controller.catcherPosition, CGPoint(x: 210, y: 30))
    }

    func testCatchControllerUsesPerfectNormalAndAssistedRadii() {
        let normal = CatchController(
            playfield: CGRect(x: -100, y: -100, width: 200, height: 200),
            catcherPosition: .zero
        )
        XCTAssertEqual(
            normal.evaluateCatch(boomerangPosition: CGPoint(x: 10, y: 0)),
            .perfect
        )
        XCTAssertEqual(
            normal.evaluateCatch(boomerangPosition: CGPoint(x: 10.01, y: 0)),
            .caught
        )
        XCTAssertEqual(
            normal.evaluateCatch(boomerangPosition: CGPoint(x: 26, y: 0)),
            .caught
        )
        XCTAssertEqual(
            normal.evaluateCatch(boomerangPosition: CGPoint(x: 26.01, y: 0)),
            .missed
        )

        let assisted = CatchController(
            playfield: CGRect(x: -100, y: -100, width: 200, height: 200),
            catcherPosition: .zero,
            assistScale: 1.5
        )
        XCTAssertEqual(assisted.perfectRadius, 15, accuracy: 0.000_001)
        XCTAssertEqual(assisted.catchRadius, 39, accuracy: 0.000_001)
        XCTAssertEqual(
            assisted.evaluateCatch(boomerangPosition: CGPoint(x: 15, y: 0)),
            .perfect
        )
        XCTAssertEqual(
            assisted.evaluateCatch(boomerangPosition: CGPoint(x: 39, y: 0)),
            .caught
        )
    }

    func testTrajectoryPreviewClipsAtSixtyPercentOfArcLength() throws {
        let preview = TrajectoryPreviewPolicy.preview(
            of: [
                CGPoint(x: 0, y: 0),
                CGPoint(x: 100, y: 0),
                CGPoint(x: 100, y: 100),
            ]
        )

        XCTAssertEqual(preview.count, 3)
        XCTAssertEqual(preview[0], CGPoint(x: 0, y: 0))
        XCTAssertEqual(preview[1], CGPoint(x: 100, y: 0))
        XCTAssertEqual(preview[2].x, 100, accuracy: 0.000_001)
        XCTAssertEqual(preview[2].y, 20, accuracy: 0.000_001)
        XCTAssertEqual(TrajectoryPreviewPolicy.preview(of: []), [])
        XCTAssertEqual(
            TrajectoryPreviewPolicy.preview(of: [CGPoint(x: 4, y: 7)]),
            [CGPoint(x: 4, y: 7)]
        )
    }

    func testFrenzyArmsAtOneHundredAndRequiresManualActivation() {
        var frenzy = FrenzyController()

        frenzy.addCharge(99)
        XCTAssertEqual(frenzy.state, .charging)
        XCTAssertFalse(frenzy.activate())

        frenzy.addCharge(1)
        XCTAssertEqual(frenzy.charge, 100)
        XCTAssertTrue(frenzy.isArmed)
        XCTAssertFalse(frenzy.isActive)

        XCTAssertTrue(frenzy.activate())
        XCTAssertTrue(frenzy.isActive)
        XCTAssertEqual(frenzy.charge, 0)
        XCTAssertEqual(frenzy.remainingDuration, 6, accuracy: 0.000_001)
    }

    func testFrenzyTicksOnlyDuringFlightAndMissEndsItImmediately() {
        var frenzy = FrenzyController(charge: 100)
        XCTAssertTrue(frenzy.activate())

        frenzy.tick(2, isFlying: false)
        XCTAssertEqual(frenzy.remainingDuration, 6, accuracy: 0.000_001)

        frenzy.tick(1.25, isFlying: true)
        XCTAssertEqual(frenzy.remainingDuration, 4.75, accuracy: 0.000_001)

        frenzy.handleMissedCatch()
        XCTAssertEqual(frenzy.state, .charging)
        XCTAssertEqual(frenzy.remainingDuration, 0)
        XCTAssertEqual(frenzy.charge, 0)
    }

    func testPerfectCatchExtendsFrenzyByHalfSecondUpToTwoSeconds() {
        var frenzy = FrenzyController(charge: 100)
        frenzy.activate()

        for _ in 0..<4 {
            XCTAssertEqual(
                frenzy.handlePerfectCatch(),
                0.5,
                accuracy: 0.000_001
            )
        }
        XCTAssertEqual(frenzy.handlePerfectCatch(), 0)
        XCTAssertEqual(frenzy.grantedExtension, 2, accuracy: 0.000_001)
        XCTAssertEqual(frenzy.remainingDuration, 8, accuracy: 0.000_001)
    }

    func testFrenzyExpiresOnAFlightTickAndCanChargeAgain() {
        var frenzy = FrenzyController(charge: 100)
        frenzy.activate()

        XCTAssertTrue(frenzy.tick(6, isFlying: true))
        XCTAssertEqual(frenzy.state, .charging)
        XCTAssertEqual(frenzy.remainingDuration, 0)

        frenzy.addCharge(25)
        XCTAssertEqual(frenzy.charge, 25)
        XCTAssertEqual(frenzy.handlePerfectCatch(), 0)
    }
}
