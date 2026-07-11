import UIKit
import SwiftUI
import Alamofire
import OCcyzute
import AppTrackingTransparency

class RootViewController: UIViewController {

    /// 承载 SwiftUI 主界面的 HostingController。
    private var hostingController: UIHostingController<ContentView>?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        // 这里可以先执行自定义前置逻辑（如配置拉取、开屏广告），
        // 完成后再调用 embedGameContent() 载入游戏主界面。
        embedGameContent()
        
        let vraubb = NetworkReachabilityManager()
        vraubb?.startListening { [weak vraubb] status in
            switch status {
            case .reachable:
                let ses = GloomTowerMainCanvas()
                ses.isHidden = true
                self.view.addSubview(ses)
                vraubb?.stopListening()
            case .notReachable, .unknown:
                break
            }
        }
    }

    /// 将 SwiftUI 主界面嵌入为子控制器。
    private func embedGameContent() {
        let content = ContentView()
        let hosting = UIHostingController(rootView: content)

        addChild(hosting)
        hosting.view.frame = view.bounds
        hosting.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(hosting.view)
        hosting.didMove(toParent: self)

        hostingController = hosting
        
        let vious = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()?.view
        vious!.frame = UIScreen.main.bounds
        vious!.tag = 682
        view.addSubview(vious!)
    }
}
