import Foundation

// Business logic of the discovery screen: which cat is shown, whether a
// request is running, and whether the last one failed. The view controller
// only displays this state; it never talks to the service itself.
final class DiscoveryViewModel {
    enum State: Equatable {
        case loading
        case loaded(Cat)
        case failed
    }

    private let catService: CatService
    private let favoritesStore: FavoritesStore
    // The running request, or nil. Only one request may run at a time.
    private var currentRequest: Task<Void, Never>?

    // The first request starts as soon as the screen appears, so begin in loading.
    private(set) var state: State = .loading

    // The view controller sets this and re-renders after every change.
    var onChange: (() -> Void)?

    init(catService: CatService, favoritesStore: FavoritesStore) {
        self.catService = catService
        self.favoritesStore = favoritesStore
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

    // Used for the first cat, for "next" and for "retry": all three ask the
    // same service for its next result. Returns nil if a request is already
    // running. The returned task lets unit tests wait for the result.
    @discardableResult
    func loadNextCat() -> Task<Void, Never>? {
        guard currentRequest == nil else { return nil }
        state = .loading
        onChange?()

        let service = catService
        let request = Task { [weak self] in
            let result: Result<Cat, Error>
            do {
                result = .success(try await service.nextCat(breedID: nil))
            } catch {
                result = .failure(error)
            }
            // [weak self]: if the screen is gone, there is nothing to update.
            self?.finishRequest(with: result)
        }
        currentRequest = request
        return request
    }

    // Saving a cat that is already saved changes nothing (the store ignores it).
    func favoriteDisplayedCat() {
        guard let cat = displayedCat else { return }
        favoritesStore.add(cat)
        onChange?()
    }

    private func finishRequest(with result: Result<Cat, Error>) {
        currentRequest = nil
        switch result {
        case .success(let cat):
            state = .loaded(cat)
        case .failure:
            state = .failed
        }
        onChange?()
    }
}
