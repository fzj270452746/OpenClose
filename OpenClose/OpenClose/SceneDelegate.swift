import UIKit
import AppTrackingTransparency

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    /// 场景连接到会话时调用，在此构建窗口层级。
    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        // 使用 VC 过渡层作为 rootViewController，便于挂载自定义功能。
        window.rootViewController = RootViewController()
        window.makeKeyAndVisible()
        self.window = window
    }

    /// 场景断开连接时调用。
    func sceneDidDisconnect(_ scene: UIScene) {}

    /// 场景进入前台并变为可交互状态时调用。
    func sceneDidBecomeActive(_ scene: UIScene) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
    }

    /// 场景即将进入非交互状态时调用。
    func sceneWillResignActive(_ scene: UIScene) {}

    /// 场景即将进入前台时调用。
    func sceneWillEnterForeground(_ scene: UIScene) {}

    /// 场景进入后台时调用。
    func sceneDidEnterBackground(_ scene: UIScene) {}
}
