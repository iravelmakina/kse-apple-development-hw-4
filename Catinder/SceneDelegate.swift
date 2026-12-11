import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    // Kept here so the coordinator lives as long as the scene.
    private var coordinator: AppCoordinator?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        let configuration = LaunchConfiguration(environment: ProcessInfo.processInfo.environment)
        let coordinator = AppCoordinator(window: window, configuration: configuration)
        coordinator.start()
        self.coordinator = coordinator
        self.window = window
    }
}
