import XCTest
@testable import Catinder

// A fake service that answers immediately with prepared results, so these
// tests need no delays. It records every request it receives.
@MainActor
private final class FakeCatService: CatService {
    private var results: [Result<Cat, Error>]
    private(set) var requestCount = 0

    init(results: [Result<Cat, Error>]) {
        self.results = results
    }

    func nextCat(breedID: String?) async throws -> Cat {
        requestCount += 1
        return try results.removeFirst().get()
    }
}

@MainActor
final class DiscoveryViewModelTests: XCTestCase {
    private let suiteName = "CatinderTests.DiscoveryViewModel"
    private var store: FavoritesStore!

    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]

    override func setUp() async throws {
        try await super.setUp()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        store = FavoritesStore(defaults: defaults)
    }

    func testFirstRequestShowsLoadingThenTheCat() async {
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)

        let request = viewModel.loadNextCat()
        XCTAssertEqual(viewModel.state, .loading)
        await request?.value

        XCTAssertEqual(viewModel.state, .loaded(milo))
        XCTAssertEqual(service.requestCount, 1)
    }

    func testNextReplacesTheDisplayedCat() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)

        await viewModel.loadNextCat()?.value
        await viewModel.loadNextCat()?.value

        XCTAssertEqual(viewModel.state, .loaded(luna))
    }

    func testFailureShowsErrorAndRetryAsksTheSameService() async {
        let service = FakeCatService(results: [.failure(FixtureFailure.unavailable), .success(milo)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)

        await viewModel.loadNextCat()?.value
        XCTAssertEqual(viewModel.state, .failed)

        await viewModel.loadNextCat()?.value
        XCTAssertEqual(viewModel.state, .loaded(milo))
        XCTAssertEqual(service.requestCount, 2)
    }

    func testOnlyOneRequestAtATime() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)

        let first = viewModel.loadNextCat()
        let second = viewModel.loadNextCat()
        await first?.value

        XCTAssertNil(second)
        XCTAssertEqual(service.requestCount, 1)
        XCTAssertEqual(viewModel.state, .loaded(milo))
    }

    func testFavoriteSavesTheDisplayedCatOnce() async {
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)

        viewModel.favoriteDisplayedCat()
        XCTAssertEqual(store.favorites, [], "Nothing to save while loading")

        await viewModel.loadNextCat()?.value
        viewModel.favoriteDisplayedCat()
        viewModel.favoriteDisplayedCat()

        XCTAssertEqual(store.favorites, [milo])
        XCTAssertTrue(viewModel.isDisplayedCatFavorite)
    }

    func testOnChangeRunsForLoadingAndForTheResult() async {
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = DiscoveryViewModel(catService: service, favoritesStore: store)
        var changes = 0
        viewModel.onChange = { changes += 1 }

        await viewModel.loadNextCat()?.value

        XCTAssertEqual(changes, 2)
    }
}
