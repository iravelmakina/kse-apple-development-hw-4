import XCTest
@testable import Catinder

@MainActor
final class FavoritesStoreTests: XCTestCase {
    // A separate UserDefaults suite, emptied before every test.
    private let suiteName = "CatinderTests.FavoritesStore"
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
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    override func setUpWithError() throws {
        try super.setUpWithError()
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

    // MARK: Damaged saved data

    private func json(_ cat: Cat) throws -> String {
        try XCTUnwrap(String(data: JSONEncoder().encode(cat), encoding: .utf8))
    }

    private func saveRaw(_ text: String) {
        defaults.set(Data(text.utf8), forKey: "favoriteCats")
    }

    func testOneDamagedSavedCatDoesNotLoseTheOthers() throws {
        saveRaw("[\(try json(milo)), {\"id\": 5}, \(try json(leo))]")

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo, leo])
    }

    func testDuplicateSavedIDsLoadOnceInFirstOrder() throws {
        saveRaw("[\(try json(milo)), \(try json(luna)), \(try json(milo))]")

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo, luna])
    }

    func testUnreadableSavedDataStartsEmptyAndSavingWorksAgain() {
        saveRaw("not json")

        let store = FavoritesStore(defaults: defaults)
        XCTAssertEqual(store.favorites, [])
        store.add(milo)

        XCTAssertEqual(FavoritesStore(defaults: defaults).favorites, [milo])
    }
}
