import UIKit

/// Mahjong | Open & Close 的应用入口，采用 UIKit 的 AppDelegate + SceneDelegate 启动方式。
@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    /// 应用完成启动后的入口，可在此进行 SDK 初始化、广告、埋点等全局配置。
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // 在这里放置需要在 App 级别执行的自定义初始化逻辑。
        return true
    }

    // MARK: - UISceneSession 生命周期

    /// 为新建的场景会话返回场景配置。
    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    /// 场景会话被系统丢弃时回调。
    func application(_ application: UIApplication,
                     didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
    }
}
