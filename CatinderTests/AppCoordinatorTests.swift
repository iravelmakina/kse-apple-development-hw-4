import UIKit
import XCTest
@testable import Catinder

// The reset flag is applied when the coordinator is created, before start()
// builds any screen. These tests create the coordinator only.
@MainActor
final class AppCoordinatorTests: XCTestCase {
    private let suiteName = "CatinderTests.AppCoordinator"
    private var defaults: UserDefaults!

    private let milo = FixtureCatService.cats[0]

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        // Saved state from an earlier launch.
        FavoritesStore(defaults: defaults).add(milo)
        BreedFilterStore(defaults: defaults).filter = .siamese
    }

    private func makeCoordinator(environment: [String: String]) -> AppCoordinator {
        AppCoordinator(
            window: UIWindow(),
            configuration: LaunchConfiguration(environment: environment),
            defaults: defaults
        )
    }

    func testResetClearsFavoritesAndFilterBeforeAnyScreen() {
        _ = makeCoordinator(environment: ["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }

    func testLaunchWithoutResetKeepsFavoritesAndFilter() {
        _ = makeCoordinator(environment: ["CATINDER_SCENARIO": "success"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .siamese)
    }
}
