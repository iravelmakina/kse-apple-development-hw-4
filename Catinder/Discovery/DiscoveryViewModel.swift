import Foundation

// Business logic of the discovery screen: which cat is shown, whether a
// request is running, whether the last one failed, and the breed filter.
// The view controller only displays this state; it never talks to the service.
final class DiscoveryViewModel {
    enum State: Equatable {
        case loading
        case loaded(Cat)
        case failed
    }

    private let catService: CatService
    private let favoritesStore: FavoritesStore
    private let breedFilterStore: BreedFilterStore

    // The running request, or nil. Only one request may run at a time.
    // Readable (not settable) from tests, so they can wait for it.
    private(set) var currentRequest: Task<Void, Never>?
    // The filter the running request was started with. If the user picks a
    // different filter meanwhile, that request is cancelled and a new request
    // for the selected filter starts once it has stopped.
    private var requestedFilter: BreedFilter?

    // The first request starts as soon as the screen appears, so begin in loading.
    private(set) var state: State = .loading
    private(set) var breedFilter: BreedFilter

    // The view controller sets this and re-renders after every change.
    var onChange: (() -> Void)?

    init(catService: CatService, favoritesStore: FavoritesStore, breedFilterStore: BreedFilterStore) {
        self.catService = catService
        self.favoritesStore = favoritesStore
        self.breedFilterStore = breedFilterStore
        // Start with the filter saved on a previous launch.
        breedFilter = breedFilterStore.filter
    }

    // If the screen goes away, stop its request instead of letting it run on.
    deinit {
        currentRequest?.cancel()
    }

    var displayedCat: Cat? {
        if case .loaded(let cat) = state {
            return cat
        }
        return nil
    }

    var isDisplayedCatFavorite: Bool {
        guard let cat = displayedCat else { return false }
        return favoritesStore.contains(id: cat.id)
    }

    // Used for the first cat, for "next" and for "retry": all ask the same
    // service for its next result with the active filter. Returns nil if a
    // request is already running. The returned task lets unit tests wait.
    @discardableResult
    func loadNextCat() -> Task<Void, Never>? {
        guard currentRequest == nil else { return nil }
        state = .loading
        onChange?()

        let service = catService
        let breedID = breedFilter.breedID
        requestedFilter = breedFilter
        let request = Task { [weak self] in
            let result: Result<Cat, Error>
            do {
                result = .success(try await service.nextCat(breedID: breedID))
            } catch {
                result = .failure(error)
            }
            // [weak self]: if the screen is gone, there is nothing to update.
            self?.finishRequest(with: result)
        }
        currentRequest = request
        return request
    }

    // Selecting a filter saves it and asks for a cat of that breed. If a
    // request for another filter is running, it is cancelled: the service stops
    // in its wait, before it uses up a cat or the fail-first failure. When the
    // cancelled request has stopped, finishRequest starts the request for the
    // selected filter, so there is still only one request at a time.
    @discardableResult
    func selectBreed(_ filter: BreedFilter) -> Task<Void, Never>? {
        breedFilter = filter
        breedFilterStore.filter = filter
        if let currentRequest {
            if requestedFilter != filter {
                currentRequest.cancel()
            }
            onChange?()
            return nil
        }
        return loadNextCat()
    }

    // Saving a cat that is already saved changes nothing (the store ignores it).
    func favoriteDisplayedCat() {
        guard let cat = displayedCat else { return }
        favoritesStore.add(cat)
        onChange?()
    }

    private func finishRequest(with result: Result<Cat, Error>) {
        currentRequest = nil
        if case .failure(let error) = result, error is CancellationError {
            // Cancelled by a filter switch: not a real failure. Ask again for the
            // selected filter (also when the user switched away and back).
            loadNextCat()
            return
        }
        if requestedFilter != breedFilter {
            // The result arrived for a filter that is no longer selected.
            loadNextCat()
            return
        }
        switch result {
        case .success(let cat):
            state = .loaded(cat)
        case .failure:
            state = .failed
        }
        onChange?()
    }
}
