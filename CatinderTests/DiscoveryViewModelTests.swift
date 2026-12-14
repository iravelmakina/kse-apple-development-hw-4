import XCTest
@testable import Catinder

// A fake service that answers immediately with prepared results, so these
// tests need no delays. It records every request it receives.
@MainActor
private final class FakeCatService: CatService {
    private var results: [Result<Cat, Error>]
    // The breed id of every request, in order (nil means any breed).
    private(set) var requestedBreedIDs: [String?] = []
    var requestCount: Int { requestedBreedIDs.count }

    init(results: [Result<Cat, Error>]) {
        self.results = results
    }

    func nextCat(breedID: String?) async throws -> Cat {
        requestedBreedIDs.append(breedID)
        // More requests than prepared results is a test failure, not a crash.
        guard !results.isEmpty else { throw FixtureFailure.unavailable }
        return try results.removeFirst().get()
    }
}

@MainActor
final class DiscoveryViewModelTests: XCTestCase {
    private let suiteName = "CatinderTests.DiscoveryViewModel"
    private var store: FavoritesStore!
    private var filterStore: BreedFilterStore!

    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    override func setUp() async throws {
        try await super.setUp()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        store = FavoritesStore(defaults: defaults)
        filterStore = BreedFilterStore(defaults: defaults)
    }

    private func makeViewModel(_ service: CatService) -> DiscoveryViewModel {
        DiscoveryViewModel(catService: service, favoritesStore: store, breedFilterStore: filterStore)
    }

    func testFirstRequestShowsLoadingThenTheCat() async {
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = makeViewModel(service)

        let request = viewModel.loadNextCat()
        XCTAssertEqual(viewModel.state, .loading)
        await request?.value

        XCTAssertEqual(viewModel.state, .loaded(milo))
        XCTAssertEqual(service.requestCount, 1)
    }

    func testNextReplacesTheDisplayedCat() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = makeViewModel(service)

        await viewModel.loadNextCat()?.value
        await viewModel.loadNextCat()?.value

        XCTAssertEqual(viewModel.state, .loaded(luna))
    }

    func testFailureShowsErrorAndRetryAsksTheSameService() async {
        let service = FakeCatService(results: [.failure(FixtureFailure.unavailable), .success(milo)])
        let viewModel = makeViewModel(service)

        await viewModel.loadNextCat()?.value
        XCTAssertEqual(viewModel.state, .failed)

        await viewModel.loadNextCat()?.value
        XCTAssertEqual(viewModel.state, .loaded(milo))
        XCTAssertEqual(service.requestCount, 2)
    }

    func testOnlyOneRequestAtATime() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = makeViewModel(service)

        let first = viewModel.loadNextCat()
        let second = viewModel.loadNextCat()
        await first?.value

        XCTAssertNil(second)
        XCTAssertEqual(service.requestCount, 1)
        XCTAssertEqual(viewModel.state, .loaded(milo))
    }

    func testFavoriteSavesTheDisplayedCatOnce() async {
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = makeViewModel(service)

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
        let viewModel = makeViewModel(service)
        var changes = 0
        viewModel.onChange = { changes += 1 }

        await viewModel.loadNextCat()?.value

        XCTAssertEqual(changes, 2)
    }

    // MARK: Bonus: breed filter

    func testAllRequestsUseTheActiveFilter() async {
        let service = FakeCatService(results: [
            .success(milo), .success(luna), .failure(FixtureFailure.unavailable), .success(luna)
        ])
        let viewModel = makeViewModel(service)

        await viewModel.loadNextCat()?.value          // first cat, filter all
        await viewModel.selectBreed(.siamese)?.value  // selecting requests a cat
        await viewModel.loadNextCat()?.value          // next: fails
        XCTAssertEqual(viewModel.state, .failed)
        await viewModel.loadNextCat()?.value          // retry

        XCTAssertEqual(service.requestedBreedIDs, [nil, "siamese", "siamese", "siamese"])
        XCTAssertEqual(viewModel.state, .loaded(luna))
        XCTAssertEqual(viewModel.breedFilter, .siamese)
        XCTAssertEqual(filterStore.filter, .siamese, "The selection is saved")
    }

    func testSavedFilterIsUsedForTheFirstRequest() async {
        filterStore.filter = .tabby
        let service = FakeCatService(results: [.success(milo)])
        let viewModel = makeViewModel(service)

        XCTAssertEqual(viewModel.breedFilter, .tabby)
        await viewModel.loadNextCat()?.value

        XCTAssertEqual(service.requestedBreedIDs, ["tabby"])
    }

    func testSelectingWhileLoadingRequestsTheNewFilterAfterwards() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = makeViewModel(service)
        var shownStates: [DiscoveryViewModel.State] = []
        viewModel.onChange = { shownStates.append(viewModel.state) }

        let first = viewModel.loadNextCat()
        let selection = viewModel.selectBreed(.siamese)
        XCTAssertNil(selection, "No second request while one is running")
        XCTAssertEqual(viewModel.breedFilter, .siamese, "The selection shows at once")

        await first?.value
        // The follow-up siamese request may already be done; wait if it is not.
        await viewModel.currentRequest?.value

        XCTAssertEqual(service.requestedBreedIDs, [nil, "siamese"])
        XCTAssertEqual(viewModel.state, .loaded(luna))
        // The any-breed result (milo) arrived after the switch, so it is never shown.
        XCTAssertFalse(shownStates.contains(.loaded(milo)))
    }

    func testSwitchingFiltersKeepsFavorites() async {
        let service = FakeCatService(results: [.success(milo), .success(leo), .success(luna)])
        let viewModel = makeViewModel(service)

        await viewModel.loadNextCat()?.value
        viewModel.favoriteDisplayedCat()
        await viewModel.selectBreed(.tabby)?.value
        viewModel.favoriteDisplayedCat()
        await viewModel.selectBreed(.siamese)?.value

        XCTAssertEqual(store.favorites.map(\.id), ["milo", "leo"])
    }

    func testReselectingTheSameFilterWhileLoadingKeepsTheResult() async {
        let service = FakeCatService(results: [.success(milo), .success(luna)])
        let viewModel = makeViewModel(service)

        let first = viewModel.loadNextCat()
        // all -> tabby -> all while the "all" request is still running.
        viewModel.selectBreed(.tabby)
        viewModel.selectBreed(.all)
        await first?.value
        await viewModel.currentRequest?.value

        XCTAssertEqual(service.requestedBreedIDs, [nil], "No extra request: the filter ended where it started")
        XCTAssertEqual(viewModel.state, .loaded(milo))
    }

    // MARK: Bonus: switching filter during a request, with the real fixture
    //
    // These use the supplied FixtureCatService (1 s per request), because the
    // point is what the fixture counts: a switched-away request must not use up
    // a cat or the fail-first failure. The switch happens synchronously, before
    // the request can finish, so the outcome does not depend on timing.

    func testSwitchingDuringARequestDoesNotSkipACatOfTheOldFilter() async {
        let viewModel = makeViewModel(FixtureCatService())

        let first = viewModel.loadNextCat()               // "all" request running
        viewModel.selectBreed(.tabby)
        await first?.value
        await viewModel.currentRequest?.value
        XCTAssertEqual(viewModel.state, .loaded(milo), "First tabby cat")

        await viewModel.selectBreed(.all)?.value
        XCTAssertEqual(viewModel.state, .loaded(milo), "The switched-away request did not use up milo")
    }

    func testSwitchingDuringTheFailFirstRequestStillShowsTheFailure() async {
        let viewModel = makeViewModel(FixtureCatService(failFirst: true))

        let first = viewModel.loadNextCat()
        viewModel.selectBreed(.siamese)
        await first?.value
        await viewModel.currentRequest?.value
        XCTAssertEqual(viewModel.state, .failed, "The first request of the service still fails")

        await viewModel.loadNextCat()?.value              // retry
        XCTAssertEqual(viewModel.state, .loaded(luna))
    }

    func testSwitchingAwayAndBackDuringARequestShowsTheCatNotAnError() async {
        let viewModel = makeViewModel(FixtureCatService())

        let first = viewModel.loadNextCat()
        viewModel.selectBreed(.tabby)
        viewModel.selectBreed(.all)
        await first?.value
        await viewModel.currentRequest?.value

        XCTAssertEqual(viewModel.state, .loaded(milo))
        XCTAssertNil(viewModel.currentRequest)
    }
}
