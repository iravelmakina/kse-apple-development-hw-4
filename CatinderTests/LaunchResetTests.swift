import XCTest
@testable import Catinder

// The reset flag, without UIKit: AppCoordinator calls applyReset before it
// builds any screen. (An earlier version built an AppCoordinator with a
// scene-less UIWindow; that crashed on the iOS 26.2 simulator in CI.)
@MainActor
final class LaunchResetTests: XCTestCase {
    private let suiteName = "CatinderTests.LaunchReset"
    // Not a stored property: on CI (Xcode 26.3, iOS 26.2 simulator) every test that read a
    // stored `UserDefaults!` property crashed ("pointer being freed was not allocated"),
    // while classes that create UserDefaults locally passed. Each access makes a new handle
    // to the same suite.
    private var defaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            preconditionFailure("invalid UserDefaults suite name \(suiteName)")
        }
        return defaults
    }

    private let milo = FixtureCatService.cats[0]

    override func setUpWithError() throws {
        try super.setUpWithError()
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

    func testResetClearsFavoritesAndFilter() {
        launch(["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }

    func testLaunchWithoutResetKeepsFavoritesAndFilter() {
        launch(["CATINDER_SCENARIO": "success"])

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo])
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .siamese)
    }
}
