import XCTest

/// A UI test that keeps a screenshot of each screen it visits (attachments in
/// the .xcresult). Set GH_NAME, GH_ORIENTATION=landscape, GH_THEME=dark and
/// GH_TEXT_SIZE=AccessibilityL to vary a run.
class ScreenshotTestCase: XCTestCase {
    let env = ProcessInfo.processInfo.environment
    private var shot = 0

    var orientation: UIDeviceOrientation { env["GH_ORIENTATION"] == "landscape" ? .landscapeLeft : .portrait }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Launches as a fresh install and waits for the search field.
    @MainActor
    func launch(theme: String? = nil) -> XCUIApplication {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = ["-GHResetState", "-gs-theme", theme ?? env["GH_THEME"] ?? "light"]
        if let size = env["GH_TEXT_SIZE"], !size.isEmpty {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory\(size)"]
        }
        app.launch()
        XCTAssertTrue(app.textFields["searchField"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    func search(_ text: String, in app: XCUIApplication) {
        let field = app.textFields["searchField"]
        field.tap()
        field.typeText(text)
        app.buttons["searchSubmit"].tap()
        XCTAssertTrue(app.staticTexts["resultCount"].waitForExistence(timeout: 60), "results never arrived")
    }

    /// Opens the first result (a sheet on phones, the pane on wide screens).
    @MainActor
    func openFirstResult(in app: XCUIApplication) {
        app.staticTexts.matching(identifier: "resultHeading").element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Read"].waitForExistence(timeout: 5))
        sleep(1)
    }

    @MainActor
    func tab(_ name: String, in app: XCUIApplication) {
        // The tab bar, or the sidebar on wide screens.
        let button = app.tabBars.buttons[name].exists ? app.tabBars.buttons[name] : app.buttons[name].firstMatch
        button.tap()
        sleep(1)
    }

    @MainActor
    func capture(_ name: String) {
        shot += 1
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = String(format: "%@-%02d-%@", env["GH_NAME"] ?? "device", shot, name)
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
