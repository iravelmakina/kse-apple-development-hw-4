import XCTest

// Favorites through the real app: adding, order, remove, navigation and
// persistence across relaunches.
@MainActor
final class FavoritesUITests: CatinderUITestCase {
    // Type-agnostic lookup, so the test does not depend on how a row is built.
    private func favoriteRow(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "favorite.\(id)").firstMatch
    }

    private func favoriteRowCount(_ id: String, in app: XCUIApplication) -> Int {
        app.descendants(matching: .any).matching(identifier: "favorite.\(id)").count
    }

    func testEmptyStateAddIdempotentOrderRemoveAndReAdd() {
        let app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)

        // Empty at first; going back keeps the same cat (no new request).
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))
        app.buttons["nav.discovery"].tap()
        XCTAssertEqual(app.staticTexts["cat.name"].value as? String, "milo")
        XCTAssertFalse(app.activityIndicators["cat.loading"].exists)

        // Save milo twice, then luna.
        app.buttons["cat.favorite"].tap()
        app.buttons["cat.favorite"].tap()
        app.buttons["cat.next"].tap()
        waitForCat("luna", in: app)
        app.buttons["cat.favorite"].tap()

        app.buttons["nav.favorites"].tap()
        let miloRow = favoriteRow("milo", in: app)
        let lunaRow = favoriteRow("luna", in: app)
        XCTAssertTrue(miloRow.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["favorites.empty"].exists)
        XCTAssertEqual(favoriteRowCount("milo", in: app), 1)
        XCTAssertEqual(miloRow.value as? String, "milo")
        XCTAssertEqual(lunaRow.value as? String, "luna")
        XCTAssertLessThan(miloRow.frame.minY, lunaRow.frame.minY, "Earliest favorite is on top")

        // Remove milo; luna stays.
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertFalse(favoriteRow("milo", in: app).exists)
        XCTAssertTrue(lunaRow.exists)

        // Get milo again (luna -> leo -> milo) and save: it goes to the bottom.
        app.buttons["nav.discovery"].tap()
        XCTAssertEqual(app.staticTexts["cat.name"].value as? String, "luna")
        app.buttons["cat.next"].tap()
        waitForCat("leo", in: app)
        app.buttons["cat.next"].tap()
        waitForCat("milo", in: app)
        app.buttons["cat.favorite"].tap()

        app.buttons["nav.favorites"].tap()
        let readdedMilo = favoriteRow("milo", in: app)
        XCTAssertTrue(readdedMilo.waitForExistence(timeout: 5))
        XCTAssertLessThan(lunaRow.frame.minY, readdedMilo.frame.minY, "Re-added favorite goes to the bottom")
    }

    func testFavoritesSurviveRelaunchAndRemovedStayRemoved() {
        // First launch: reset, save milo and luna.
        var app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)
        app.buttons["cat.favorite"].tap()
        app.buttons["cat.next"].tap()
        waitForCat("luna", in: app)
        app.buttons["cat.favorite"].tap()
        app.terminate()

        // Second launch without reset: both are still saved. Remove milo.
        app = launchCatinder(scenario: "success", reset: false)
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(favoriteRow("milo", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(favoriteRow("luna", in: app).exists)
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertFalse(favoriteRow("milo", in: app).exists)
        app.terminate()

        // Third launch without reset: milo stays removed, luna stays saved.
        app = launchCatinder(scenario: "success", reset: false)
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(favoriteRow("luna", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(favoriteRow("milo", in: app).exists)
        app.terminate()

        // A launch with reset starts empty.
        app = launchCatinder(scenario: "success", reset: true)
        app.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))
        XCTAssertFalse(favoriteRow("luna", in: app).exists)
    }
}
