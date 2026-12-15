import XCTest
@testable import Catinder

// The reset flag, without UIKit: AppCoordinator calls applyReset before it
// builds any screen. (An earlier version built an AppCoordinator with a
// scene-less UIWindow; that crashed on the iOS 26.2 simulator in CI.)
@MainActor
final class LaunchResetTests: XCTestCase {
    private let suiteName = "CatinderTests.LaunchReset"
    private var defaults: UserDefaults!

    // Every store a test creates is kept here until the test case object goes
    // away. On CI (Xcode 26.3, iOS 26.2) the unit test process crashed whenever
    // a test created a store and released it in the middle of the test; test
    // classes that keep their objects until the end (DiscoveryViewModelTests)
    // passed. Locally (Xcode 26.6, iOS 26.5) both ways pass.
    private var keptAlive: [AnyObject] = []

    private func keep<Object: AnyObject>(_ object: Object) -> Object {
        keptAlive.append(object)
        return object
    }

    private let milo = FixtureCatService.cats[0]

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        // Saved state from an earlier launch.
        keep(FavoritesStore(defaults: defaults)).add(milo)
        keep(BreedFilterStore(defaults: defaults)).filter = .siamese
    }

    private func launch(_ environment: [String: String]) {
        LaunchConfiguration(environment: environment).applyReset(
            favoritesStore: keep(FavoritesStore(defaults: defaults)),
            breedFilterStore: keep(BreedFilterStore(defaults: defaults))
        )
    }

    func testResetClearsFavoritesAndFilter() {
        launch(["CATINDER_SCENARIO": "success", "CATINDER_RESET": "1"])

        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [])
        XCTAssertEqual(keep(BreedFilterStore(defaults: defaults)).filter, .all)
    }

    func testLaunchWithoutResetKeepsFavoritesAndFilter() {
        launch(["CATINDER_SCENARIO": "success"])

        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [milo])
        XCTAssertEqual(keep(BreedFilterStore(defaults: defaults)).filter, .siamese)
    }
}
