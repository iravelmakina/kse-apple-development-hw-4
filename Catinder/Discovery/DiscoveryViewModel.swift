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
    // Set when the filter changes while a request is running: that request's
    // result is for the old filter, so it is dropped and a new one starts.
    private var needsRequestForNewFilter = false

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
    // request is running, the new cat is requested as soon as it finishes.
    @discardableResult
    func selectBreed(_ filter: BreedFilter) -> Task<Void, Never>? {
        breedFilter = filter
        breedFilterStore.filter = filter
        if currentRequest != nil {
            needsRequestForNewFilter = true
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
        if needsRequestForNewFilter {
            needsRequestForNewFilter = false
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
