import XCTest

@MainActor
final class NavigationUITests: CatinderUITestCase {
    func testLaunchSelectsDiscoveryAndTabsSwitchScreens() {
        let app = launchCatinder()
        let discoveryTab = app.buttons["nav.discovery"]
        let favoritesTab = app.buttons["nav.favorites"]

        XCTAssertTrue(discoveryTab.waitForExistence(timeout: 10))
        XCTAssertTrue(discoveryTab.isSelected)
        XCTAssertTrue(favoritesTab.isHittable)

        favoritesTab.tap()
        XCTAssertTrue(favoritesTab.isSelected)
        XCTAssertTrue(app.navigationBars["Favorites"].waitForExistence(timeout: 5))

        discoveryTab.tap()
        XCTAssertTrue(discoveryTab.isSelected)
        XCTAssertTrue(app.navigationBars["Discover"].waitForExistence(timeout: 5))
    }
}
