import StoreKitTest
import XCTest

@MainActor
final class FullTourPaywallUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testFullTourPaywallShowsStoreKitPrice() throws {
        let storeKitSession = try SKTestSession(
            configurationFileNamed: "Configuration"
        )
        storeKitSession.disableDialogs = true
        storeKitSession.resetToDefaultState()
        storeKitSession.clearTransactions()

        let app = XCUIApplication()
        app.launch()

        let fullTourMapButton = app.buttons["full-tour-map-button"]
        XCTAssertTrue(
            fullTourMapButton.waitForExistence(timeout: 12),
            "The campaign map should expose the optional Full Tour entry."
        )
        fullTourMapButton.tap()

        XCTAssertTrue(
            app.staticTexts["完整澳洲巡迴"].waitForExistence(timeout: 8),
            "The Full Tour paywall should open from the campaign map."
        )

        let purchaseButton = app.buttons["full-tour-purchase-button"]
        XCTAssertTrue(
            purchaseButton.waitForExistence(timeout: 12),
            "The StoreKit-backed purchase action should load."
        )

        for _ in 0..<5 where !purchaseButton.isHittable {
            app.swipeUp()
        }

        XCTAssertTrue(
            purchaseButton.isHittable,
            "The purchase action should remain reachable without dismissing the paywall."
        )
        let purchaseLabel = purchaseButton.label
        XCTAssertTrue(
            purchaseLabel.hasPrefix("解鎖完整巡迴・")
                && purchaseLabel.unicodeScalars.contains {
                    CharacterSet.decimalDigits.contains($0)
                },
            "The purchase action must show a localized StoreKit price, not a loading or unavailable placeholder. Label: \(purchaseLabel)"
        )

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Full Tour Paywall — StoreKit Price"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
