import SceneKit
import UIKit

/// 表示一个原创月亮门传送口节点。
final class MahjongGateNode: SCNNode {
    let gateID: Int
    let style: GateStyle
    private(set) var currentTile: MahjongTileNode?
    private(set) var isRare: Bool = false

    private let glowRing = SCNNode()
    private let leftPanel = SCNNode()
    private let rightPanel = SCNNode()
    private let titleNode = SCNNode()
    private let titleBackingNode = SCNNode()
    private let rareBadgeNode = SCNNode()
    private let rareAuraNode = SCNNode()
    private let ringMaterial = SCNMaterial()
    private let panelMaterial = SCNMaterial()
    private let titleBackingMaterial = SCNMaterial()

    /// 使用编号和节奏风格创建月亮门。
    init(gateID: Int, style: GateStyle) {
        self.gateID = gateID
        self.style = style
        super.init()
        name = "mahjong_gate_\(gateID)"
        buildPortal()
        buildLanterns()
        buildGateLabel()
    }

    /// 反序列化入口，本游戏不通过归档创建节点。
    required init?(coder: NSCoder) {
        return nil
    }

    /// 设置门内即将出现的麻将牌。
    func setTile(_ tile: MahjongTileNode) {
        currentTile?.removeFromParentNode()
        currentTile = tile
        tile.opacity = 0
        tile.scale = SCNVector3(0.22, 0.22, 0.22)
        tile.position = SCNVector3(0, -0.28, 0.16)
        addChildNode(tile)
    }

    /// 设置本次开门是否为稀有门，并刷新门的视觉状态。
    func setRare(_ isRare: Bool) {
        self.isRare = isRare
        updateRareAppearance()
    }

    /// 播放门开启和麻将牌冒出的动画。
    func revealTile() {
        let duration = style.openAnimationDuration
        playOpenShake()
        animatePanels(open: true, duration: duration)
        animateGlow(isActive: true)

        guard let tile = currentTile else { return }
        tile.isTouchable = true
        tile.removeAllActions()
        tile.opacity = 1
        let move = SCNAction.move(to: SCNVector3(0, 0.12, 0.18), duration: duration + 0.1)
        move.timingMode = .easeOut
        let scale = SCNAction.scale(to: 0.86, duration: duration + 0.1)
        scale.timingMode = .easeOut
        tile.runAction(.group([move, scale])) { [weak tile] in
            tile?.runPersonalityAnimationAfterReveal()
        }
    }

    /// 播放门关闭和麻将牌收回动画。
    func hideTile(completion: (() -> Void)? = nil) {
        animatePanels(open: false, duration: 0.22)
        animateGlow(isActive: false)

        guard let tile = currentTile else {
            completion?()
            return
        }
        currentTile = nil
        tile.isTouchable = false
        tile.removeAllActions()
        let move = SCNAction.move(to: SCNVector3(0, -0.28, 0.16), duration: 0.22)
        move.timingMode = .easeIn
        let fade = SCNAction.fadeOut(duration: 0.18)
        let shrink = SCNAction.scale(to: 0.22, duration: 0.22)
        tile.runAction(.group([move, fade, shrink])) { [weak tile] in
            tile?.removeFromParentNode()
            completion?()
        }
    }

    /// 播放稀有门被命中时的强化反馈。
    func playRareCaptureFeedback() {
        guard isRare else { return }
        let pop = SCNAction.sequence([
            .scale(to: 1.1, duration: 0.08),
            .scale(to: 1.0, duration: 0.16)
        ])
        pop.timingMode = .easeInEaseOut
        rareAuraNode.runAction(pop)
    }

    /// 构建月亮门主体和发光环。
    private func buildPortal() {
        let ring = SCNTorus(ringRadius: 0.56, pipeRadius: 0.055)
        ringMaterial.diffuse.contents = UIColor(red: 0.72, green: 0.96, blue: 0.92, alpha: 1.0)
        ringMaterial.emission.contents = UIColor(red: 0.10, green: 0.58, blue: 0.52, alpha: 0.45)
        ringMaterial.specular.contents = UIColor.white
        ring.materials = [ringMaterial]
        glowRing.geometry = ring
        glowRing.position = SCNVector3(0, -0.26, 0)
        addChildNode(glowRing)

        let base = SCNBox(width: 1.25, height: 0.12, length: 0.18, chamferRadius: 0.04)
        let baseMaterial = SCNMaterial()
        baseMaterial.diffuse.contents = UIColor(red: 0.95, green: 0.70, blue: 0.40, alpha: 1.0)
        baseMaterial.specular.contents = UIColor.white
        base.materials = [baseMaterial]
        let baseNode = SCNNode(geometry: base)
        baseNode.position = SCNVector3(0, -0.58, 0)
        addChildNode(baseNode)

        panelMaterial.diffuse.contents = UIColor(red: 0.96, green: 0.48, blue: 0.48, alpha: 0.92)
        panelMaterial.emission.contents = UIColor(red: 0.22, green: 0.02, blue: 0.02, alpha: 0.08)
        let panelGeometry = SCNBox(width: 0.34, height: 0.72, length: 0.035, chamferRadius: 0.025)
        panelGeometry.materials = [panelMaterial]

        leftPanel.geometry = panelGeometry.copy() as? SCNGeometry
        leftPanel.position = SCNVector3(-0.18, -0.08, 0.045)
        addChildNode(leftPanel)

        rightPanel.geometry = panelGeometry.copy() as? SCNGeometry
        rightPanel.position = SCNVector3(0.18, -0.08, 0.045)
        addChildNode(rightPanel)

        buildRareAura()
    }

    /// 构建门两侧的小灯笼装饰。
    private func buildLanterns() {
        addChildNode(makeLantern(x: -0.62))
        addChildNode(makeLantern(x: 0.62))
    }

    /// 创建一个程序化小灯笼。
    private func makeLantern(x: Float) -> SCNNode {
        let group = SCNNode()
        group.position = SCNVector3(x, 0.28, 0.05)

        let body = SCNSphere(radius: 0.08)
        body.segmentCount = 16
        let bodyMaterial = SCNMaterial()
        bodyMaterial.diffuse.contents = UIColor(red: 1.0, green: 0.38, blue: 0.38, alpha: 1.0)
        bodyMaterial.emission.contents = UIColor(red: 0.38, green: 0.06, blue: 0.03, alpha: 0.2)
        body.materials = [bodyMaterial]
        group.addChildNode(SCNNode(geometry: body))

        let cap = SCNCylinder(radius: 0.055, height: 0.03)
        cap.materials = [goldMaterial()]
        let top = SCNNode(geometry: cap)
        top.position = SCNVector3(0, 0.08, 0)
        group.addChildNode(top)

        let bottom = SCNNode(geometry: cap.copy() as? SCNGeometry)
        bottom.position = SCNVector3(0, -0.08, 0)
        group.addChildNode(bottom)

        let swing = SCNAction.rotateBy(x: 0, y: 0, z: 0.08, duration: 0.9)
        group.runAction(.repeatForever(.sequence([swing, swing.reversed()])))
        return group
    }

    /// 构建门的节奏名称标签。
    private func buildGateLabel() {
        let backing = SCNBox(width: 1.02, height: 0.22, length: 0.018, chamferRadius: 0.035)
        titleBackingMaterial.diffuse.contents = UIColor(white: 1.0, alpha: 0.82)
        titleBackingMaterial.emission.contents = UIColor(white: 1.0, alpha: 0.16)
        backing.materials = [titleBackingMaterial]
        titleBackingNode.geometry = backing
        titleBackingNode.position = SCNVector3(0, -0.82, 0.085)
        titleBackingNode.renderingOrder = 8
        addChildNode(titleBackingNode)

        let text = SCNText(string: style.title, extrusionDepth: 0.002)
        text.font = UIFont.systemFont(ofSize: 0.12, weight: .heavy)
        text.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        text.flatness = 0.01
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.10, green: 0.16, blue: 0.26, alpha: 1.0)
        material.emission.contents = UIColor(red: 0.02, green: 0.04, blue: 0.08, alpha: 0.25)
        text.materials = [material]
        titleNode.geometry = text
        titleNode.position = SCNVector3(0, -0.83, 0.105)
        titleNode.renderingOrder = 9
        centerTextNode(titleNode)
        addChildNode(titleNode)

        buildRareBadge()
    }

    /// 构建稀有门专属的金色外圈。
    private func buildRareAura() {
        let aura = SCNTorus(ringRadius: 0.64, pipeRadius: 0.018)
        let material = SCNMaterial()
        material.diffuse.contents = GamePalette.gold
        material.emission.contents = UIColor(red: 1.0, green: 0.66, blue: 0.12, alpha: 0.72)
        material.specular.contents = UIColor.white
        aura.materials = [material]
        rareAuraNode.geometry = aura
        rareAuraNode.position = SCNVector3(0, -0.26, -0.01)
        rareAuraNode.opacity = 0
        addChildNode(rareAuraNode)
    }

    /// 构建稀有门英文徽章。
    private func buildRareBadge() {
        let backing = SCNBox(width: 0.52, height: 0.16, length: 0.014, chamferRadius: 0.03)
        let backingMaterial = SCNMaterial()
        backingMaterial.diffuse.contents = GamePalette.gold
        backingMaterial.emission.contents = UIColor(red: 1.0, green: 0.58, blue: 0.08, alpha: 0.45)
        backing.materials = [backingMaterial]

        let backingNode = SCNNode(geometry: backing)
        backingNode.position = SCNVector3(0, 0.52, 0.11)
        rareBadgeNode.addChildNode(backingNode)

        let text = SCNText(string: "RARE", extrusionDepth: 0.002)
        text.font = UIFont.systemFont(ofSize: 0.1, weight: .black)
        text.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        text.flatness = 0.01
        let textMaterial = SCNMaterial()
        textMaterial.diffuse.contents = UIColor.white
        textMaterial.emission.contents = UIColor(white: 1.0, alpha: 0.35)
        text.materials = [textMaterial]

        let textNode = SCNNode(geometry: text)
        textNode.position = SCNVector3(0, 0.505, 0.125)
        textNode.renderingOrder = 12
        centerTextNode(textNode)
        rareBadgeNode.addChildNode(textNode)

        rareBadgeNode.opacity = 0
        rareBadgeNode.renderingOrder = 11
        addChildNode(rareBadgeNode)
    }

    /// 播放门板开合动画。
    private func animatePanels(open: Bool, duration: TimeInterval) {
        let leftTarget = open ? SCNVector3(-0.42, -0.08, 0.045) : SCNVector3(-0.18, -0.08, 0.045)
        let rightTarget = open ? SCNVector3(0.42, -0.08, 0.045) : SCNVector3(0.18, -0.08, 0.045)
        let leftMove = SCNAction.move(to: leftTarget, duration: duration)
        let rightMove = SCNAction.move(to: rightTarget, duration: duration)
        leftMove.timingMode = .easeInEaseOut
        rightMove.timingMode = .easeInEaseOut
        leftPanel.runAction(leftMove)
        rightPanel.runAction(rightMove)
    }

    /// 播放发光环的呼吸动画。
    private func animateGlow(isActive: Bool) {
        glowRing.removeAction(forKey: "gate_glow")
        if isActive {
            let pulse = SCNAction.sequence([
                .scale(to: 1.08, duration: 0.28),
                .scale(to: 1.0, duration: 0.28)
            ])
            glowRing.runAction(.repeatForever(pulse), forKey: "gate_glow")
        } else {
            glowRing.runAction(.scale(to: 1.0, duration: 0.18))
        }
    }

    /// 播放开门时的短促物理抖动。
    private func playOpenShake() {
        removeAction(forKey: "gate_open_shake")
        let left = SCNAction.moveBy(x: -0.018, y: 0.006, z: 0, duration: 0.035)
        let right = SCNAction.moveBy(x: 0.036, y: -0.006, z: 0, duration: 0.07)
        let center = SCNAction.moveBy(x: -0.018, y: 0, z: 0, duration: 0.035)
        runAction(.sequence([left, right, center]), forKey: "gate_open_shake")
    }

    /// 根据稀有状态切换材质、徽章和外圈动画。
    private func updateRareAppearance() {
        if isRare {
            ringMaterial.diffuse.contents = UIColor(red: 1.0, green: 0.86, blue: 0.26, alpha: 1.0)
            ringMaterial.emission.contents = UIColor(red: 1.0, green: 0.58, blue: 0.08, alpha: 0.8)
            panelMaterial.diffuse.contents = UIColor(red: 1.0, green: 0.66, blue: 0.22, alpha: 0.96)
            panelMaterial.emission.contents = UIColor(red: 0.56, green: 0.24, blue: 0.02, alpha: 0.22)
            titleBackingMaterial.diffuse.contents = UIColor(red: 1.0, green: 0.91, blue: 0.48, alpha: 0.9)
            rareBadgeNode.runAction(.fadeOpacity(to: 1.0, duration: 0.12))
            rareAuraNode.runAction(.fadeOpacity(to: 1.0, duration: 0.12))
            let spin = SCNAction.rotateBy(x: 0, y: 0, z: CGFloat(Float.pi * 2), duration: 1.1)
            rareAuraNode.runAction(.repeatForever(spin), forKey: "rare_aura_spin")
        } else {
            ringMaterial.diffuse.contents = UIColor(red: 0.72, green: 0.96, blue: 0.92, alpha: 1.0)
            ringMaterial.emission.contents = UIColor(red: 0.10, green: 0.58, blue: 0.52, alpha: 0.45)
            panelMaterial.diffuse.contents = UIColor(red: 0.96, green: 0.48, blue: 0.48, alpha: 0.92)
            panelMaterial.emission.contents = UIColor(red: 0.22, green: 0.02, blue: 0.02, alpha: 0.08)
            titleBackingMaterial.diffuse.contents = UIColor(white: 1.0, alpha: 0.82)
            rareBadgeNode.runAction(.fadeOpacity(to: 0, duration: 0.1))
            rareAuraNode.removeAction(forKey: "rare_aura_spin")
            rareAuraNode.runAction(.fadeOpacity(to: 0, duration: 0.1))
        }
    }

    /// 创建金色材质。
    private func goldMaterial() -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = GamePalette.gold
        material.specular.contents = UIColor.white
        material.shininess = 0.5
        return material
    }

    /// 将文字节点居中。
    private func centerTextNode(_ node: SCNNode) {
        let (minBox, maxBox) = node.boundingBox
        let width = maxBox.x - minBox.x
        let height = maxBox.y - minBox.y
        node.pivot = SCNMatrix4MakeTranslation(minBox.x + width / 2.0, minBox.y + height / 2.0, 0)
    }
}

private extension MahjongTileNode {
    /// 在冒出完成后恢复对应的牌面个性动画。
    func runPersonalityAnimationAfterReveal() {
        switch tileType.kind {
        case .number:
            let up = SCNAction.moveBy(x: 0, y: 0.035, z: 0, duration: 0.34)
            up.timingMode = .easeInEaseOut
            runAction(.repeatForever(.sequence([up, up.reversed()])))
        case .honor:
            let left = SCNAction.rotateBy(x: 0, y: 0, z: 0.075, duration: 0.24)
            let right = SCNAction.rotateBy(x: 0, y: 0, z: -0.15, duration: 0.48)
            let center = SCNAction.rotateBy(x: 0, y: 0, z: 0.075, duration: 0.24)
            runAction(.repeatForever(.sequence([left, right, center, .wait(duration: 0.15)])))
        }
    }
}
