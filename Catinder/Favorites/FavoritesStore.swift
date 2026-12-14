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

    // Reads the saved list cat by cat: a damaged entry is skipped instead of
    // losing the whole list, and an id saved twice is kept once, first position.
    // Data that is not a JSON array at all gives an empty list.
    private static func load(from defaults: UserDefaults) -> [Cat] {
        guard let data = defaults.data(forKey: storageKey),
              let entries = try? JSONDecoder().decode([SavedEntry].self, from: data) else {
            return []
        }
        var cats: [Cat] = []
        for case let cat? in entries.map(\.cat) where !cats.contains(where: { $0.id == cat.id }) {
            cats.append(cat)
        }
        return cats
    }

    // One element of the saved array: the cat, or nil if that element is damaged.
    private struct SavedEntry: Decodable {
        let cat: Cat?

        init(from decoder: Decoder) throws {
            cat = try? Cat(from: decoder)
        }
    }
}
