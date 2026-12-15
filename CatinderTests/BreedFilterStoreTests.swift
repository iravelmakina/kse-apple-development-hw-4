import XCTest
@testable import Catinder

@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private let suiteName = "CatinderTests.BreedFilterStore"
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
        XCTAssertEqual(keep(BreedFilterStore(defaults: defaults)).filter, .all)
    }

    func testSavedFilterSurvivesANewStore() {
        keep(BreedFilterStore(defaults: defaults)).filter = .siamese

        XCTAssertEqual(keep(BreedFilterStore(defaults: defaults)).filter, .siamese)
    }

    func testResetRestoresAll() {
        let store = keep(BreedFilterStore(defaults: defaults))
        store.filter = .tabby

        store.reset()

        XCTAssertEqual(keep(BreedFilterStore(defaults: defaults)).filter, .all)
    }
}
