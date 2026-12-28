import XCTest

/// Drives the main flows end to end against the live API. Set GH_ASK=1 to ask
/// one real question too.
final class TourTests: ScreenshotTestCase {
    @MainActor
    func testTour() {
        let app = launch()
        capture("start")

        search("charity never faileth", in: app)
        XCTAssertTrue(app.staticTexts["resultCount"].label.contains("results"))

        // Save the first two results.
        let bookmarks = app.buttons.matching(identifier: "bookmarkButton")
        XCTAssertTrue(bookmarks.firstMatch.waitForExistence(timeout: 5))
        bookmarks.element(boundBy: 0).tap()
        bookmarks.element(boundBy: 1).tap()
        capture("results")

        openFirstResult(in: app)
        let context = app.buttons["Read surrounding verses"]
        if context.waitForExistence(timeout: 3) {
            context.tap()
            sleep(3)
        }
        capture("passage")
        let close = app.buttons["Close"]
        if close.exists { close.tap() }

        // Ask (optional: each run uses one real question).
        tab("Ask", in: app)
        capture("ask-permission")
        app.buttons["askConsentAllow"].tap()
        if env["GH_ASK"] == "1" {
            let ask = app.textViews["askField"].exists ? app.textViews["askField"] : app.textFields["askField"]
            XCTAssertTrue(ask.waitForExistence(timeout: 5))
            app.buttons["What do the scriptures teach about grace?"].tap()
            let disclaimer = app.staticTexts["Written by AI from the passages below. It can get things wrong, so read the sources."]
            XCTAssertTrue(disclaimer.waitForExistence(timeout: 90), "answer never finished")
            app.swipeUp()
            sleep(1)
            app.swipeDown()
            sleep(1)
        } else {
            XCTAssertTrue(app.staticTexts["Try asking"].waitForExistence(timeout: 5))
        }
        capture("ask")

        tab("Saved", in: app)
        XCTAssertTrue(app.staticTexts["2 passages · kept on this device"].waitForExistence(timeout: 5))
        capture("saved")

        tab("Settings", in: app)
        XCTAssertTrue(app.staticTexts["The library, by the numbers"].waitForExistence(timeout: 5))
        capture("settings")
        app.staticTexts["The library, by the numbers"].tap()
        sleep(6)
        capture("stats")
    }
}
