import XCTest
@testable import Catinder

@MainActor
final class FavoritesStoreTests: XCTestCase {
    // A separate UserDefaults suite, emptied before every test.
    private let suiteName = "CatinderTests.FavoritesStore"
    private var defaults: UserDefaults!

    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testStartsEmpty() {
        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
    }

    func testAddKeepsInsertionOrder() {
        let store = FavoritesStore(defaults: defaults)

        store.add(luna)
        store.add(milo)
        store.add(leo)

        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo", "leo"])
    }

    func testAddingSameCatTwiceSavesItOnce() {
        let store = FavoritesStore(defaults: defaults)

        store.add(milo)
        store.add(milo)

        XCTAssertEqual(store.favorites.map(\.id), ["milo"])
    }

    func testRemoveThenAddAgainAppendsAtTheEnd() {
        let store = FavoritesStore(defaults: defaults)
        store.add(milo)
        store.add(luna)

        store.remove(id: "milo")
        XCTAssertEqual(store.favorites.map(\.id), ["luna"])

        store.add(milo)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo"])
    }

    func testFavoritesSurviveANewStore() {
        let store = FavoritesStore(defaults: defaults)
        store.add(leo)
        store.add(luna)
        store.remove(id: "leo")

        // A new store on the same UserDefaults is what a relaunch looks like.
        let reloaded = FavoritesStore(defaults: defaults)

        XCTAssertEqual(reloaded.favorites, [luna])
    }

    func testRemoveAllClearsSavedFavorites() {
        let store = FavoritesStore(defaults: defaults)
        store.add(milo)

        store.removeAll()

        XCTAssertEqual(store.favorites, [])
        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
    }
}
