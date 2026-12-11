import XCTest
@testable import Catinder

@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private let suiteName = "CatinderTests.BreedFilterStore"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testFiltersMapToServiceBreedIDs() {
        XCTAssertNil(BreedFilter.all.breedID)
        XCTAssertEqual(BreedFilter.tabby.breedID, "tabby")
        XCTAssertEqual(BreedFilter.siamese.breedID, "siamese")
    }

    func testDefaultsToAll() {
        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }

    func testSavedFilterSurvivesANewStore() {
        BreedFilterStore(defaults: defaults).filter = .siamese

        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .siamese)
    }

    func testResetRestoresAll() {
        let store = BreedFilterStore(defaults: defaults)
        store.filter = .tabby

        store.reset()

        XCTAssertEqual(BreedFilterStore(defaults: defaults).filter, .all)
    }
}
