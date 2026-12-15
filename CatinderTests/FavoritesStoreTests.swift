import XCTest
@testable import Catinder

// Test methods are `async` on purpose: on CI (Xcode 26.3, iOS 26.2 simulator)
// synchronous tests in a @MainActor test class crashed the host app with
// "malloc: pointer being freed was not allocated"; async ones run normally.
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

    func testStartsEmpty() async {
        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
    }

    func testAddKeepsInsertionOrder() async {
        let store = FavoritesStore(defaults: defaults)

        store.add(luna)
        store.add(milo)
        store.add(leo)

        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo", "leo"])
    }

    func testAddingSameCatTwiceSavesItOnce() async {
        let store = FavoritesStore(defaults: defaults)

        store.add(milo)
        store.add(milo)

        XCTAssertEqual(store.favorites.map(\.id), ["milo"])
    }

    func testRemoveThenAddAgainAppendsAtTheEnd() async {
        let store = FavoritesStore(defaults: defaults)
        store.add(milo)
        store.add(luna)

        store.remove(id: "milo")
        XCTAssertEqual(store.favorites.map(\.id), ["luna"])

        store.add(milo)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo"])
    }

    func testFavoritesSurviveANewStore() async {
        let store = FavoritesStore(defaults: defaults)
        store.add(leo)
        store.add(luna)
        store.remove(id: "leo")

        // A new store on the same UserDefaults is what a relaunch looks like.
        let reloaded = FavoritesStore(defaults: defaults)

        XCTAssertEqual(reloaded.favorites, [luna])
    }

    func testRemoveAllClearsSavedFavorites() async {
        let store = FavoritesStore(defaults: defaults)
        store.add(milo)

        store.removeAll()

        XCTAssertEqual(store.favorites, [])
        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [])
    }

    // MARK: Damaged saved data

    private func json(_ cat: Cat) throws -> String {
        try XCTUnwrap(String(data: JSONEncoder().encode(cat), encoding: .utf8))
    }

    private func saveRaw(_ text: String) {
        defaults.set(Data(text.utf8), forKey: "favoriteCats")
    }

    func testOneDamagedSavedCatDoesNotLoseTheOthers() async throws {
        saveRaw("[\(try json(milo)), {\"id\": 5}, \(try json(leo))]")

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo, leo])
    }

    func testDuplicateSavedIDsLoadOnceInFirstOrder() async throws {
        saveRaw("[\(try json(milo)), \(try json(luna)), \(try json(milo))]")

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo, luna])
    }

    func testUnreadableSavedDataStartsEmptyAndSavingWorksAgain() async {
        saveRaw("not json")

        let store = FavoritesStore(defaults: defaults)
        XCTAssertEqual(store.favorites, [])
        store.add(milo)

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo])
    }
}
