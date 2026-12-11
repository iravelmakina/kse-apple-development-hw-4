import UIKit

// Builds the app at launch: one cat service and one favorites store for the
// whole run, both screens from the screen factory, inside a tab bar.
final class AppCoordinator {
    private let window: UIWindow
    private let screenFactory: ScreenFactory

    init(window: UIWindow, configuration: LaunchConfiguration, defaults: UserDefaults = .standard) {
        self.window = window
        let favoritesStore = FavoritesStore(defaults: defaults)
        let breedFilterStore = BreedFilterStore(defaults: defaults)
        // Reset happens before any screen exists, and only when asked for:
        // no favorites, and the breed filter back to "all".
        if configuration.resetsFavorites {
            favoritesStore.removeAll()
            breedFilterStore.reset()
        }
        screenFactory = ScreenFactory(
            catService: configuration.makeCatService(),
            favoritesStore: favoritesStore,
            breedFilterStore: breedFilterStore
        )
    }

    func start() {
        let tabBarController = UITabBarController()
        tabBarController.viewControllers = [
            screenFactory.makeDiscoveryScreen(),
            screenFactory.makeFavoritesScreen()
        ]
        // Discovery is the first tab, so it is selected at launch.
        tabBarController.selectedIndex = 0
        window.rootViewController = tabBarController
        window.makeKeyAndVisible()
    }
}
