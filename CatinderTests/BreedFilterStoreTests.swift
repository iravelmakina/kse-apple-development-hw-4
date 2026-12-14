import XCTest
@testable import Catinder

@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private let suiteName = "CatinderTests.BreedFilterStore"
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

    override func setUpWithError() throws {
        try super.setUpWithError()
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
