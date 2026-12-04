import UIKit
import ChatStorage
import DeepSeek
import Generation

@main
final class Application: UIResponder, UIApplicationDelegate {
    private var services: (ChatStore, ChatGeneration)?

    func makeRegistry() throws -> WidgetRegistry {
        if let (store, generation) = services {
            return WidgetRegistry(store: store, generation: generation)
        }
        let directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                     appropriateFor: nil, create: true)
        let store = try ChatStore(path: directory.appendingPathComponent("chats.sqlite").path)
        let client = DeepSeekClient(key: Self.apiKey)
        let generation = ChatGeneration(store: store, reply: client.reply)
        services = (store, generation)
        return WidgetRegistry(store: store, generation: generation)
    }

    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "NeuroChat", sessionRole: session.role)
        configuration.delegateClass = ChatScene.self
        return configuration
    }
    private static var apiKey: String {
        if let key = ProcessInfo.processInfo.environment["DEEPSEEK_API_KEY"], !key.isEmpty { return key }
        guard let url = Bundle.main.url(forResource: "LocalCredentials", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let values = try? PropertyListDecoder().decode([String: String].self, from: data) else { return "" }
        return values["DEEPSEEK_API_KEY"] ?? ""
    }
}

final class ChatScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        self.window = window
        do {
            guard let application = UIApplication.shared.delegate as? Application else { return }
            window.rootViewController = ChatCoordinator(registry: try application.makeRegistry())
        } catch {
            let unavailable = UIViewController()
            unavailable.view.backgroundColor = .systemBackground
            window.rootViewController = unavailable
            window.makeKeyAndVisible()
            let alert = UIAlertController(title: "Не удалось открыть историю", message: error.localizedDescription, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
                self?.scene(scene, willConnectTo: session, options: options)
            })
            unavailable.present(alert, animated: true)
            return
        }
        window.makeKeyAndVisible()
    }
}
