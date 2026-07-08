import SceneKit
import SwiftUI

/// 将 SceneKit 的 SCNView 包装成 SwiftUI 可使用的视图。
struct GameSceneView: UIViewRepresentable {
    @ObservedObject var controller: MahjongGameController

    /// 创建并配置 SceneKit 视图。
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        controller.attachSceneView(view)
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)
        return view
    }

    /// SwiftUI 状态更新时保持 SceneKit 视图同步。
    func updateUIView(_ uiView: SCNView, context: Context) {
        if uiView.scene !== controller.scene {
            controller.attachSceneView(uiView)
        }
    }

    /// 创建手势协调器。
    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    /// 负责把 UIKit 手势转发给游戏控制器。
    final class Coordinator: NSObject {
        private let controller: MahjongGameController

        /// 保存游戏控制器引用。
        init(controller: MahjongGameController) {
            self.controller = controller
        }

        /// 处理点击手势并触发 3D 命中检测。
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = gesture.view else { return }
            controller.handleTap(at: gesture.location(in: view))
        }
    }
}
