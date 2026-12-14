import XCTest

// Bonus: breed filter on the discovery screen, through the real app.
@MainActor
final class BreedFilterUITests: CatinderUITestCase {
    private func selection(in app: XCUIApplication) -> String? {
        app.staticTexts["breed.selection"].value as? String
    }

    private func favoriteRow(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "favorite.\(id)").firstMatch
    }

    func testThreeControlsSelectTheFilters() {
        let app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)
        XCTAssertEqual(selection(in: app), "all")

        app.buttons["breed.tabby"].tap()
        XCTAssertEqual(selection(in: app), "tabby")
        app.buttons["breed.siamese"].tap()
        XCTAssertEqual(selection(in: app), "siamese")
        app.buttons["breed.all"].tap()
        XCTAssertEqual(selection(in: app), "all")
    }

    // Each step expects a cat different from the one on screen, so a wait can
    // only pass once the new request has answered. Only "siamese, next" keeps
    // luna (the fixture has one Siamese); there the point is that next keeps
    // the filter: a next without it would show the next any-breed cat, leo.
    func testTabbyCyclesMiloLeoMiloAndSiameseCyclesLuna() {
        let app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)            // all: 1st
        app.buttons["cat.next"].tap()
        waitForCat("luna", in: app)            // all: 2nd

        app.buttons["breed.tabby"].tap()
        waitForCat("milo", in: app)            // tabby: 1st
        app.buttons["cat.next"].tap()
        waitForCat("leo", in: app)             // tabby: 2nd
        app.buttons["cat.next"].tap()
        waitForCat("milo", in: app)            // tabby: 3rd, cycles

        app.buttons["breed.siamese"].tap()
        waitForCat("luna", in: app)            // siamese: 1st
        app.buttons["cat.next"].tap()
        waitForCat("luna", in: app)            // siamese: 2nd, still luna

        app.buttons["breed.all"].tap()
        waitForCat("leo", in: app)             // all: 3rd, its own sequence went on
    }

    func testFilterSurvivesRelaunchAndResetRestoresAll() {
        var app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)
        app.buttons["breed.siamese"].tap()
        waitForCat("luna", in: app)
        app.terminate()

        // Relaunch without reset: still siamese, and the new service starts at luna.
        app = launchCatinder(scenario: "success", reset: false)
        XCTAssertTrue(app.staticTexts["breed.selection"].waitForExistence(timeout: 10))
        XCTAssertEqual(selection(in: app), "siamese")
        waitForCat("luna", in: app)
        app.terminate()

        // Relaunch with reset: back to all, first cat milo.
        app = launchCatinder(scenario: "success", reset: true)
        XCTAssertTrue(app.staticTexts["breed.selection"].waitForExistence(timeout: 10))
        XCTAssertEqual(selection(in: app), "all")
        waitForCat("milo", in: app)
    }

    func testSwitchingFiltersKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved() {
        let app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)
        app.buttons["cat.favorite"].tap()

        app.buttons["breed.siamese"].tap()
        waitForCat("luna", in: app)
        app.buttons["cat.favorite"].tap()
        app.buttons["breed.tabby"].tap()
        waitForCat("milo", in: app)
        app.buttons["breed.all"].tap()
        waitForCat("luna", in: app)

        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(favoriteRow("milo", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(favoriteRow("luna", in: app).exists)

        app.buttons["favorite.remove.luna"].tap()
        XCTAssertFalse(favoriteRow("luna", in: app).exists)
        XCTAssertTrue(favoriteRow("milo", in: app).exists)
    }
}
