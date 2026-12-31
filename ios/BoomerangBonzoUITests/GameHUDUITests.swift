import XCTest

/// Guards the reworked in-game HUD contract: a single top bar with a pause
/// control, a frenzy control kept above the catch band, no persistent exit
/// button, and a live bottom-band drag that reaches the SpriteKit playfield.
@MainActor
final class GameHUDUITests: XCTestCase {
    private static let emptyCampaignData = """
    <7b2276657273696f6e223a332c227265636f726473223a7b7d7d>
    """

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testGameplayKeepsCatchBandClearAndPausesFromHUD() {
        let app = isolatedApp()
        app.launch()

        let levelOne = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "第一鏢")
        ).firstMatch
        XCTAssertTrue(
            levelOne.waitForExistence(timeout: 12),
            "The campaign map should list level one."
        )
        attachScreenshot(named: "Campaign Map — Compact UI", from: app)
        var swipes = 0
        while !levelOne.isHittable, swipes < 8 {
            app.swipeUp(velocity: .slow)
            swipes += 1
        }
        levelOne.tap()

        let start = app.buttons["level-start-button"]
        XCTAssertTrue(
            start.waitForExistence(timeout: 8),
            "The briefing should expose the start action without hunting."
        )
        XCTAssertTrue(
            start.isHittable,
            "The start action must be visible without scrolling."
        )
        let guide = app.descendants(matching: .any)["first-throw-guide"]
        XCTAssertTrue(guide.exists, "First-time players get the three-step guide before playing.")
        XCTAssertTrue(app.staticTexts["第一鏢：三個手勢就會玩"].exists)
        attachScreenshot(named: "Level Briefing — First Throw Guide and Fixed CTA", from: app)
        start.tap()

        let pause = app.buttons["game-pause-button"]
        XCTAssertTrue(
            pause.waitForExistence(timeout: 8),
            "Gameplay should expose the pause control in the top bar."
        )
        XCTAssertFalse(
            app.buttons["game-frenzy-button"].exists,
            "An uncharged frenzy indicator must not be exposed as a button."
        )
        XCTAssertTrue(
            app.descendants(matching: .any)["game-frenzy-charge"].exists,
            "Gameplay should expose frenzy charge as status, not a control."
        )
        XCTAssertFalse(
            app.buttons["退出"].exists,
            "The persistent exit button must live inside the pause sheet now."
        )

        let windowHeight = app.windows.firstMatch.frame.height
        let bandTop = windowHeight * 0.78
        for index in 0..<app.buttons.count {
            let button = app.buttons.element(boundBy: index)
            guard button.isHittable else { continue }
            XCTAssertLessThanOrEqual(
                button.frame.maxY,
                bandTop + 1,
                "No interactive control may overlap the bottom catch band. Offender: \(button.label)"
            )
        }

        let hudStatus = app.descendants(matching: .any)["game-hud-status"]
        XCTAssertTrue(
            hudStatus.exists,
            "The HUD should expose one combined status summary."
        )
        XCTAssertFalse(
            app.staticTexts["分數"].exists,
            "The visual score label must not duplicate the combined VoiceOver summary."
        )
        attachScreenshot(named: "Gameplay — Clear Catch Band", from: app)
        let catcherPosition = app.descendants(matching: .any)[
            "game-catcher-position"
        ]
        XCTAssertTrue(
            catcherPosition.exists,
            "The Debug UI-test probe should expose Bonzo's catcher position."
        )
        let initialCatcherPosition = catcherPosition.value as? String
        let dragStart = app.coordinate(
            withNormalizedOffset: CGVector(dx: 0.25, dy: 0.88)
        )
        let dragEnd = app.coordinate(
            withNormalizedOffset: CGVector(dx: 0.75, dy: 0.88)
        )
        dragStart.press(forDuration: 0.15, thenDragTo: dragEnd)

        XCTAssertTrue(
            waitUntil(timeout: 3) {
                catcherPosition.exists
                    && (catcherPosition.value as? String)
                        != initialCatcherPosition
            },
            "A horizontal drag in the bottom 22% must update Bonzo's actual catcher position."
        )

        pause.tap()
        let pauseOverlay = app.descendants(matching: .any)["game-pause-overlay"]
        XCTAssertTrue(
            pauseOverlay.waitForExistence(timeout: 5),
            "Pausing should present one modal accessibility surface."
        )
        attachScreenshot(named: "Pause — Modal Controls", from: app)
        XCTAssertFalse(
            app.buttons["game-pause-button"].exists,
            "The background HUD must leave the accessibility tree while paused."
        )
        XCTAssertFalse(
            app.descendants(matching: .any)["game-hud-status"].exists,
            "The combined HUD summary must be hidden while paused."
        )
        XCTAssertFalse(
            app.descendants(matching: .any)["game-frenzy-charge"].exists,
            "Frenzy status must be hidden behind the pause modal."
        )

        let resume = app.buttons["繼續丟"]
        XCTAssertTrue(
            resume.waitForExistence(timeout: 5),
            "Pausing should offer a resume action."
        )
        XCTAssertTrue(
            app.buttons.matching(
                NSPredicate(format: "label CONTAINS %@", "退出本關")
            ).firstMatch.exists,
            "The exit action should live inside the pause sheet."
        )
        resume.tap()
        XCTAssertTrue(
            pause.waitForExistence(timeout: 5),
            "Resuming should return to gameplay with the HUD visible."
        )
    }

    private func isolatedApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [
            "-boomerang_campaign_v3",
            Self.emptyCampaignData,
            "-ApplePersistenceIgnoreState",
            "YES",
            "-bonzo-ui-testing",
        ]
        return app
    }

    private func attachScreenshot(
        named name: String,
        from app: XCUIApplication
    ) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitUntil(
        timeout: TimeInterval,
        condition: () -> Bool
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return condition()
    }
}
