import XCTest

/// The screens the tour skips, and moving between layouts, for checking each
/// device size and text size against the live API.
final class ScreensTests: ScreenshotTestCase {
    @MainActor
    func testReferenceAndFilters() {
        let app = launch()
        app.buttons["Reference"].tap()
        let field = app.textFields["searchField"]
        field.tap()
        field.typeText("Alma 32:21")
        XCTAssertTrue(app.descendants(matching: .any)["versePreview"].firstMatch.waitForExistence(timeout: 60))
        capture("reference-typing")
        app.buttons["searchSubmit"].tap()
        XCTAssertTrue(app.staticTexts["resultCount"].waitForExistence(timeout: 60))
        sleep(1)
        capture("reference-results")
        openFirstResult(in: app)
        capture("reference-passage")
        app.buttons["Close"].firstMatch.tap()
        sleep(1)
        app.buttons["Filters"].tap()
        XCTAssertTrue(app.staticTexts["All sources"].waitForExistence(timeout: 5))
        sleep(1)
        capture("filters")
        app.buttons["Done"].tap()
    }

    @MainActor
    func testSettingsAndStats() {
        let app = launch()
        tab("Settings", in: app)
        capture("settings")
        app.staticTexts["Use with AI agents"].tap()
        sleep(1)
        capture("agents")
        app.navigationBars.buttons.firstMatch.tap()
        sleep(1)
        app.staticTexts["The library, by the numbers"].tap()
        XCTAssertTrue(app.staticTexts["The Library, by the Numbers"].waitForExistence(timeout: 60))
        capture("stats")
        for i in 1...4 {
            app.swipeUp()
            sleep(1)
            capture("stats-\(i)")
        }
    }

    /// An open passage survives turning the device, in a sheet or the pane.
    @MainActor
    func testRotationKeepsThePassage() {
        let app = launch()
        search("charity never faileth", in: app)
        openFirstResult(in: app)
        capture("before")
        XCUIDevice.shared.orientation = orientation == .portrait ? .landscapeLeft : .portrait
        sleep(2)
        XCTAssertTrue(app.buttons["Read"].firstMatch.waitForExistence(timeout: 5))
        capture("turned")
        XCUIDevice.shared.orientation = orientation
        sleep(2)
        XCTAssertTrue(app.buttons["Read"].firstMatch.waitForExistence(timeout: 5))
        capture("back")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Read"].firstMatch.waitForNonExistence(timeout: 5))
    }

    /// Links from the web: a search, and a shared collection over the app.
    @MainActor
    func testLinks() {
        let app = launch()
        app.open(URL(string: "gospelhelp://open?q=faith+and+hope")!)
        XCTAssertTrue(app.staticTexts["resultCount"].waitForExistence(timeout: 60))
        XCTAssertEqual(app.textFields["searchField"].value as? String, "faith and hope")
        app.open(URL(string: "gospelhelp://open#saved=\(Self.sharedCollection)")!)
        XCTAssertTrue(app.buttons["Save all"].waitForExistence(timeout: 10))
        sleep(1)
        capture("shared-collection")
        openFirstSharedPassage(in: app)
        app.buttons["More like this"].tap()
        XCTAssertTrue(app.staticTexts["More like"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["resultCount"].waitForExistence(timeout: 60))
        capture("similar")
    }

    @MainActor
    private func openFirstSharedPassage(in app: XCUIApplication) {
        app.staticTexts.matching(identifier: "resultHeading").matching(NSPredicate(format: "label == 'Hebrews 11:1'"))
            .firstMatch.tap()
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5))
        sleep(1)
        capture("shared-passage")
    }

    /// Hebrews 11:1, as the web shares it.
    private static let sharedCollection = "v1.VY-9SgUxEIVfJYxgtWxIG7jYioLlbcQiyc5uRtYkZCZGWfbdjYLF7Q4fh_NzQAH7egCDBU9-R5igDv2IvmJnZYw1A30N9JK7Wh1JVMRKIipunsWlgCqvA1DaWMVccFFrrtOfBT9pwVtHyqIYMc0jto3YKFLYat17n0NsNcS8viM3DrESy5zrplna8q05VCrSKrJOoiN6bczD7tJ2wbTd03Ip5q78rv0Ae4BUl3h3QjmNluenK5wT0P9Ne3PwfDt_AA"
}
