import XCTest
@testable import Catinder

@MainActor
final class FavoritesStoreTests: XCTestCase {
    // A separate UserDefaults suite, emptied before every test.
    private let suiteName = "CatinderTests.FavoritesStore"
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
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    override func setUp() async throws {
        try await super.setUp()
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testStartsEmpty() {
        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [])
    }

    func testAddKeepsInsertionOrder() {
        let store = keep(FavoritesStore(defaults: defaults))

        store.add(luna)
        store.add(milo)
        store.add(leo)

        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo", "leo"])
    }

    func testAddingSameCatTwiceSavesItOnce() {
        let store = keep(FavoritesStore(defaults: defaults))

        store.add(milo)
        store.add(milo)

        XCTAssertEqual(store.favorites.map(\.id), ["milo"])
    }

    func testRemoveThenAddAgainAppendsAtTheEnd() {
        let store = keep(FavoritesStore(defaults: defaults))
        store.add(milo)
        store.add(luna)

        store.remove(id: "milo")
        XCTAssertEqual(store.favorites.map(\.id), ["luna"])

        store.add(milo)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo"])
    }

    func testFavoritesSurviveANewStore() {
        let store = keep(FavoritesStore(defaults: defaults))
        store.add(leo)
        store.add(luna)
        store.remove(id: "leo")

        // A new store on the same UserDefaults is what a relaunch looks like.
        let reloaded = keep(FavoritesStore(defaults: defaults))

        XCTAssertEqual(reloaded.favorites, [luna])
    }

    func testRemoveAllClearsSavedFavorites() {
        let store = keep(FavoritesStore(defaults: defaults))
        store.add(milo)

        store.removeAll()

        XCTAssertEqual(store.favorites, [])
        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [])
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

        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [milo, leo])
    }

    func testDuplicateSavedIDsLoadOnceInFirstOrder() throws {
        saveRaw("[\(try json(milo)), \(try json(luna)), \(try json(milo))]")

        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [milo, luna])
    }

    func testUnreadableSavedDataStartsEmptyAndSavingWorksAgain() {
        saveRaw("not json")

        let store = keep(FavoritesStore(defaults: defaults))
        XCTAssertEqual(store.favorites, [])
        store.add(milo)

        XCTAssertEqual(keep(FavoritesStore(defaults: defaults)).favorites, [milo])
    }
}
