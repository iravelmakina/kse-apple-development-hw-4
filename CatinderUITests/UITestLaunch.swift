import XCTest

// Shared by my UI tests: launch the app the way the grader does, with a
// scenario and, on the first launch of a test, a reset of saved favorites.
extension XCTestCase {
    @MainActor
    func launchCatinder(scenario: String = "success", reset: Bool = true) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_SCENARIO"] = scenario
        if reset {
            app.launchEnvironment["CATINDER_RESET"] = "1"
        }
        app.launch()
        return app
    }

    // Waits until the cat on screen has this id. XCTest's waiting API, no sleeps.
    @MainActor
    func waitForCat(_ id: String, in app: XCUIApplication) {
        let name = app.staticTexts["cat.name"]
        let shown = expectation(for: NSPredicate(format: "value == %@", id), evaluatedWith: name)
        wait(for: [shown], timeout: 10)
    }
}
