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
}
