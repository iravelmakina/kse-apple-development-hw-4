import XCTest

// Discovery screen through the real app and the real fixture service
// (1 second per request, 30 seconds in the loading scenario).
@MainActor
final class DiscoveryUITests: CatinderUITestCase {
    func testFirstCatIsMiloWithImage() {
        let app = launchCatinder(scenario: "success")

        waitForCat("milo", in: app)

        XCTAssertTrue(app.images["cat.image"].exists)
        XCTAssertFalse(app.activityIndicators["cat.loading"].exists)
        XCTAssertTrue(app.buttons["cat.next"].isHittable)
        XCTAssertTrue(app.buttons["cat.favorite"].isHittable)
    }

    func testNextShowsLunaLeoThenMilo() {
        let app = launchCatinder(scenario: "success")
        waitForCat("milo", in: app)

        for expectedID in ["luna", "leo", "milo"] {
            app.buttons["cat.next"].tap()
            waitForCat(expectedID, in: app)
        }
    }

    func testLoadingHidesTheCatAndItsActions() {
        let app = launchCatinder(scenario: "loading")

        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.images["cat.image"].exists)
        XCTAssertFalse(app.staticTexts["cat.name"].exists)
        XCTAssertFalse(app.buttons["cat.next"].isHittable)
        XCTAssertFalse(app.buttons["cat.favorite"].isHittable)

        // Navigation still works while the request is pending.
        XCTAssertTrue(app.buttons["nav.favorites"].isHittable)
        app.buttons["nav.favorites"].tap()
        app.buttons["nav.discovery"].tap()
        XCTAssertTrue(app.activityIndicators["cat.loading"].exists)
    }

    func testFailFirstShowsErrorAndRetryShowsMilo() {
        let app = launchCatinder(scenario: "fail-first")

        XCTAssertTrue(app.staticTexts["cat.error"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["cat.name"].exists)

        app.buttons["cat.retry"].tap()

        waitForCat("milo", in: app)
        XCTAssertFalse(app.staticTexts["cat.error"].exists)
        XCTAssertFalse(app.buttons["cat.retry"].exists)

        // Same service after retry: the next cat continues the sequence.
        app.buttons["cat.next"].tap()
        waitForCat("luna", in: app)
    }
}
