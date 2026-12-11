import Foundation

// The breed filter on the discovery screen. The raw value is what XCUITest
// reads from `breed.selection` and what is saved between launches.
enum BreedFilter: String, CaseIterable {
    case all
    case tabby
    case siamese

    // What the cat service expects: nil means "any breed".
    var breedID: String? {
        self == .all ? nil : rawValue
    }

    var title: String {
        rawValue.capitalized
    }
}

// Remembers the active filter across launches. Nothing saved means `all`.
final class BreedFilterStore {
    private static let storageKey = "breedFilter"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var filter: BreedFilter {
        get {
            defaults.string(forKey: Self.storageKey).flatMap { BreedFilter(rawValue: $0) } ?? .all
        }
        set {
            defaults.set(newValue.rawValue, forKey: Self.storageKey)
        }
    }

    func reset() {
        defaults.removeObject(forKey: Self.storageKey)
    }
}
