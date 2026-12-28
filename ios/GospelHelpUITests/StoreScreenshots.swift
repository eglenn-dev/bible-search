import XCTest

/// The App Store screenshots (ios/AppStore/make-screenshots.sh runs this and
/// adds the captions). Runs only with GH_STORE=1. The searches are chosen to
/// land on scripture: talks are other people's copyright.
final class StoreScreenshots: ScreenshotTestCase {
    override func setUp() async throws {
        try await super.setUp()
        try XCTSkipUnless(env["GH_STORE"] == "1", "App Store screenshots only")
    }

    @MainActor
    func testSearch() {
        let app = launch()
        search("do not be afraid", in: app)
        sleep(2)
        if orientation != .portrait { open("Deuteronomy 31:6", in: app) }
        capture("results")
        if orientation != .portrait { app.buttons["Close"].firstMatch.tap() }
        app.buttons["Filters"].tap()
        XCTAssertTrue(app.staticTexts["All sources"].waitForExistence(timeout: 5))
        app.staticTexts["All sources"].swipeUp(velocity: .slow)
        sleep(1)
        capture("filters")
    }

    @MainActor
    func testReference() {
        let app = launch()
        app.buttons["Reference"].tap()
        let field = app.textFields["searchField"]
        field.tap()
        field.typeText("Alma 32:21")
        XCTAssertTrue(app.descendants(matching: .any)["versePreview"].firstMatch.waitForExistence(timeout: 60))
        sleep(1)
        capture("reference")
    }

    @MainActor
    func testReadAndSave() {
        let app = launch()
        let saves = [
            ("charity is the pure love of Christ", "Moroni 7:47"),
            ("trust in the Lord with all thine heart", "Proverbs 3:5"),
            ("faith is not to have a perfect knowledge", "Alma 32:21"),
            ("peace I leave with you", "John 14:27"),
        ]
        for (query, reference) in saves {
            if app.buttons["Clear search"].exists { app.buttons["Clear search"].tap() }
            search(query, in: app)
            let first = app.staticTexts.matching(identifier: "resultHeading").firstMatch
            let arrived = expectation(for: NSPredicate(format: "label == %@", reference), evaluatedWith: first)
            wait(for: [arrived], timeout: 30)
            app.buttons.matching(identifier: "bookmarkButton").firstMatch.tap()
        }
        open("John 14:27", in: app)
        if orientation == .portrait {
            // Pull the sheet up to its full height.
            let top = app.buttons["Close"].firstMatch.coordinate(withNormalizedOffset: .init(dx: 3, dy: 0.5))
            top.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.05)))
            sleep(1)
        }
        let context = app.buttons["Read surrounding verses"]
        if context.waitForExistence(timeout: 3) { context.tap() }
        sleep(4)
        capture("passage")
        app.buttons["Close"].firstMatch.tap()
        sleep(2)
        tab("Saved", in: app)
        if orientation != .portrait { open("Alma 32:21", in: app) }
        sleep(1)
        capture("saved")
    }

    @MainActor
    func testAsk() {
        let app = launch()
        tab("Ask", in: app)
        app.buttons["askConsentAllow"].tap()
        let field = app.textViews["askField"].exists ? app.textViews["askField"] : app.textFields["askField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("What does the Bible say about grace?")
        app.buttons["askSubmit"].tap()
        let disclaimer = app.staticTexts["Written by AI from the passages below. It can get things wrong, so read the sources."]
        XCTAssertTrue(disclaimer.waitForExistence(timeout: 90), "answer never finished")
        if orientation != .portrait {
            // Fill the reading pane with the answer's first source.
            app.staticTexts.matching(identifier: "resultHeading").firstMatch.tap()
            XCTAssertTrue(app.buttons["Read"].firstMatch.waitForExistence(timeout: 5))
            // Back to the top of the answer, dragging in the list's column.
            app.coordinate(withNormalizedOffset: .init(dx: 0.3, dy: 0.4))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.3, dy: 0.95)))
            sleep(1)
        }
        sleep(1)
        capture("ask")
    }

    @MainActor
    func testDark() {
        let app = launch(theme: "dark")
        search("faith is not to have a perfect knowledge", in: app)
        sleep(1)
        if orientation != .portrait { open("Alma 32:21", in: app) }
        capture("dark")
    }

    @MainActor
    private func open(_ heading: String, in app: XCUIApplication) {
        let result = app.staticTexts.matching(identifier: "resultHeading")
            .matching(NSPredicate(format: "label == %@", heading)).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10), "\(heading) isn't in the list")
        result.tap()
        XCTAssertTrue(app.buttons["Read"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
    }
}
