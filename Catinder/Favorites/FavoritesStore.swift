import Foundation

// The saved cats, in the order they were added. Stored as JSON in UserDefaults
// so they survive the app being terminated and launched again.
final class FavoritesStore {
    private static let storageKey = "favoriteCats"

    private let defaults: UserDefaults
    private(set) var favorites: [Cat]

    // Tests pass their own UserDefaults suite so they never touch the app's data.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        favorites = Self.load(from: defaults)
    }

    func contains(id: String) -> Bool {
        favorites.contains { $0.id == id }
    }

    // Saving a cat that is already saved changes nothing.
    func add(_ cat: Cat) {
        guard !contains(id: cat.id) else { return }
        favorites.append(cat)
        save()
    }

    func remove(id: String) {
        favorites.removeAll { $0.id == id }
        save()
    }

    func removeAll() {
        favorites = []
        defaults.removeObject(forKey: Self.storageKey)
    }

    private func save() {
        // Encoding an array of Cat cannot realistically fail; if it did, the
        // in-memory list is still correct for this launch.
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> [Cat] {
        guard let data = defaults.data(forKey: storageKey),
              let cats = try? JSONDecoder().decode([Cat].self, from: data) else {
            return []
        }
        return cats
    }
}
