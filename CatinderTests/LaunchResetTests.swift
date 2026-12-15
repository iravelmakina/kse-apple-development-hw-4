import XCTest
@testable import Catinder

// The reset flag, without UIKit: AppCoordinator calls applyReset before it
// builds any screen. (An earlier version built an AppCoordinator with a
// scene-less UIWindow; that crashed on the iOS 26.2 simulator in CI.)
// Test methods are `async` on purpose: on CI (Xcode 26.3, iOS 26.2 simulator)
// synchronous tests in a @MainActor test class crashed the host app with
// "malloc: pointer being freed was not allocated"; async ones run normally.
@MainActor
final class LaunchResetTests: XCTestCase {
    private let suiteName = "CatinderTests.LaunchReset"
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

    private func launch(_ environment: [String: String]) {
        LaunchConfiguration(environment: environment).applyReset(
            favoritesStore: FavoritesStore(defaults: defaults),
            breedFilterStore: BreedFilterStore(defaults: defaults)
        )
    }

    func testResetClearsFavoritesAndFilter() async {
        launch(["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }

    func testLaunchWithoutResetKeepsFavoritesAndFilter() async {
        launch(["CATINDER_SCENARIO": "success"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .siamese)
    }
}
