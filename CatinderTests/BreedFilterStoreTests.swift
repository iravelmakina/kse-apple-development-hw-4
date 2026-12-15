import XCTest
@testable import Catinder

// Test methods are `async` on purpose: on CI (Xcode 26.3, iOS 26.2 simulator)
// synchronous tests in a @MainActor test class crashed the host app with
// "malloc: pointer being freed was not allocated"; async ones run normally.
@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private let suiteName = "CatinderTests.BreedFilterStore"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testFiltersMapToServiceBreedIDs() async {
        XCTAssertNil(BreedFilter.all.breedID)
        XCTAssertEqual(BreedFilter.tabby.breedID, "tabby")
        XCTAssertEqual(BreedFilter.siamese.breedID, "siamese")
    }

    func testDefaultsToAll() async {
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }

    func testSavedFilterSurvivesANewStore() async {
        BreedFilterStore(defaults: defaults).filter = .siamese

        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .siamese)
    }

    func testResetRestoresAll() async {
        let store = BreedFilterStore(defaults: defaults)
        store.filter = .tabby

        store.reset()

        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }
}
