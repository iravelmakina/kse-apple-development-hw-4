import UIKit

// Creates each screen with its dependencies injected. Screens never create
// their own service or store, so every screen shares the same ones.
final class ScreenFactory {
    private let catService: CatService
    private let favoritesStore: FavoritesStore
    private let breedFilterStore: BreedFilterStore

    init(catService: CatService, favoritesStore: FavoritesStore, breedFilterStore: BreedFilterStore) {
        self.catService = catService
        self.favoritesStore = favoritesStore
        self.breedFilterStore = breedFilterStore
    }

    func makeDiscoveryScreen() -> UIViewController {
        let viewModel = DiscoveryViewModel(
            catService: catService,
            favoritesStore: favoritesStore,
            breedFilterStore: breedFilterStore
        )
        let controller = DiscoveryViewController(viewModel: viewModel)
        return embedInTab(controller, title: "Discover", systemImage: "cat", identifier: "nav.discovery")
    }

    func makeFavoritesScreen() -> UIViewController {
        let viewModel = FavoritesViewModel(favoritesStore: favoritesStore)
        let controller = FavoritesViewController(viewModel: viewModel)
        return embedInTab(controller, title: "Favorites", systemImage: "heart", identifier: "nav.favorites")
    }

    // Each tab gets its own navigation controller for the title bar.
    // The tab button is what XCUITest taps, so it carries the nav identifier.
    private func embedInTab(
        _ controller: UIViewController,
        title: String,
        systemImage: String,
        identifier: String
    ) -> UIViewController {
        controller.title = title
        let navigationController = UINavigationController(rootViewController: controller)
        navigationController.tabBarItem = UITabBarItem(
            title: title,
            image: UIImage(systemName: systemImage),
            selectedImage: nil
        )
        navigationController.tabBarItem.accessibilityIdentifier = identifier
        return navigationController
    }
}
