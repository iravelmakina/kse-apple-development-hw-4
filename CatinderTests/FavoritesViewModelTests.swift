import XCTest
@testable import Catinder

@MainActor
final class FavoritesViewModelTests: XCTestCase {
    private let suiteName = "CatinderTests.FavoritesViewModel"
    private var store: FavoritesStore!

    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]

    override func setUp() async throws {
        try await super.setUp()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        store = FavoritesStore(defaults: defaults)
    }

    func testShowsWhatTheStoreHasInOrder() {
        let viewModel = FavoritesViewModel(favoritesStore: store)
        XCTAssertTrue(viewModel.isEmpty)

        // Added elsewhere (on discovery) after the view model was created.
        store.add(luna)
        store.add(milo)

        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertEqual(viewModel.favorites.map(\.id), ["luna", "milo"])
    }

    func testRemoveUpdatesStoreAndNotifies() {
        store.add(milo)
        store.add(luna)
        let viewModel = FavoritesViewModel(favoritesStore: store)
        var changes = 0
        viewModel.onChange = { changes += 1 }

        viewModel.remove(id: "milo")

        XCTAssertEqual(viewModel.favorites.map(\.id), ["luna"])
        XCTAssertEqual(store.favorites.map(\.id), ["luna"])
        XCTAssertEqual(changes, 1)
    }
}
