import Foundation

// What the favorites screen shows: the saved cats, earliest first.
// The store is the source of truth; this reads it fresh every time.
final class FavoritesViewModel {
    private let favoritesStore: FavoritesStore

    // The view controller sets this and reloads after every change.
    var onChange: (() -> Void)?

    init(favoritesStore: FavoritesStore) {
        self.favoritesStore = favoritesStore
    }

    var favorites: [Cat] {
        favoritesStore.favorites
    }

    var isEmpty: Bool {
        favorites.isEmpty
    }

    func remove(id: String) {
        favoritesStore.remove(id: id)
        onChange?()
    }
}
