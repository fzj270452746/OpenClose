import Combine
import SceneKit
import SwiftUI
import UIKit

/// 管理整局游戏的状态、SceneKit 场景、计时器和点击判定。
final class MahjongGameController: NSObject, ObservableObject {
    @Published var state: GameState = .menu
    @Published var score: Int = 0
    @Published var combo: Int = 0
    @Published var maxCombo: Int = 0
    @Published var timeRemaining: Int = 60
    @Published var bestScore: Int = UserDefaults.standard.integer(forKey: "MahjongOpenCloseBestScore")
    @Published var targetHint: String = "Tap Number Tiles Only"
    @Published var eventText: String = ""
    @Published var isLuckyStreakActive: Bool = false
    @Published var lastResult: GameResult?
    @Published var gameRecords: [GameRecord] = MahjongGameController.loadGameRecords()

    /// 当前所选玩法模式，决定时长、节奏与计分规则。
    @Published var mode: GameMode = .classic
    /// 指定目标模式下当前要求点击的目标牌，nil 表示暂无目标。
    @Published var currentTarget: MahjongTileType?

    let scene = SCNScene()

    private static let recordsKey = "MahjongOpenCloseGameRecords"
    private static let bestScoreKey = "MahjongOpenCloseBestScore"
    private weak var sceneView: SCNView?
    private var gates: [MahjongGateNode] = []
    private var gateTimers: [Int: Timer] = [:]
    private var closeTimers: [Int: Timer] = [:]
    private var gameTimer: Timer?
    private var luckyTimer: Timer?
    private var targetTimer: Timer?
    private var correctTaps: Int = 0
    private var wrongTaps: Int = 0

    /// 初始化游戏控制器并构建基础 3D 场景。
    override init() {
        super.init()
        setupScene()
    }

    /// 绑定 SwiftUI 包装的 SCNView，便于后续 hitTest 和渲染配置。
    func attachSceneView(_ view: SCNView) {
        sceneView = view
        view.scene = scene
        view.backgroundColor = UIColor.clear
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
    }

    /// 开始新一局，使用指定模式（缺省沿用当前模式）。
    func startGame(mode: GameMode? = nil) {
        if let mode = mode {
            self.mode = mode
        }
        resetGameValues()
        state = .playing
        scene.isPaused = false
        rebuildGates()
        startCountdown()
        scheduleAllGates()
        if self.mode.usesTargetRule {
            rollNewTarget()
            scheduleNextTargetRoll()
        }
    }

    /// 暂停当前游戏。
    func pauseGame() {
        guard state == .playing else { return }
        state = .paused
        scene.isPaused = true
        invalidateGateTimers()
        gameTimer?.invalidate()
        targetTimer?.invalidate()
        targetTimer = nil
    }

    /// 从暂停状态恢复游戏。
    func resumeGame() {
        guard state == .paused else { return }
        state = .playing
        scene.isPaused = false
        closeVisibleTiles()
        startCountdown()
        scheduleAllGates()
        if mode.usesTargetRule {
            scheduleNextTargetRoll()
        }
    }

    /// 返回主菜单并清理当前局计时器和节点。
    func returnToMenu() {
        invalidateAllTimers()
        scene.isPaused = false
        state = .menu
        isLuckyStreakActive = false
        eventText = ""
        currentTarget = nil
        gates.forEach { $0.removeFromParentNode() }
        gates.removeAll()
    }

    /// 打开游戏记录页面。
    func showRecords() {
        invalidateAllTimers()
        scene.isPaused = false
        state = .records
    }

    /// 打开游戏说明页面。
    func showHowToPlay() {
        invalidateAllTimers()
        scene.isPaused = false
        state = .howToPlay
    }

    /// 清空本地保存的游戏记录。
    func clearGameRecords() {
        gameRecords.removeAll()
        UserDefaults.standard.removeObject(forKey: Self.recordsKey)
    }

    /// 处理 SceneKit 视图中的屏幕点击。
    func handleTap(at point: CGPoint) {
        guard state == .playing, let view = sceneView else { return }
        let results = view.hitTest(point, options: [
            SCNHitTestOption.boundingBoxOnly: false,
            SCNHitTestOption.searchMode: SCNHitTestSearchMode.closest.rawValue
        ])

        guard let tile = results.compactMap({ findTileNode(from: $0.node) }).first,
              tile.isTouchable else {
            return
        }
        handleTileTap(tile)
    }

    /// 返回当前命中率百分比。
    func accuracyValue() -> Double {
        let total = correctTaps + wrongTaps
        guard total > 0 else { return 0 }
        return Double(correctTaps) / Double(total) * 100.0
    }

    /// 创建相机、灯光、背景和装饰元素。
    private func setupScene() {
        scene.background.contents = UIColor(red: 0.68, green: 0.88, blue: 1.0, alpha: 1.0)

        let camera = SCNCamera()
        camera.fieldOfView = 48
        camera.zNear = 0.1
        camera.zFar = 100
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.15, 5.25)
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 520
        ambient.color = UIColor(red: 0.82, green: 0.90, blue: 1.0, alpha: 1.0)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let key = SCNLight()
        key.type = .directional
        key.intensity = 820
        key.castsShadow = true
        key.shadowRadius = 8
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.eulerAngles = SCNVector3(-0.72, 0.34, 0.12)
        scene.rootNode.addChildNode(keyNode)

        buildGardenBackdrop()
    }

    /// 构建梦幻中式游园背景和地面。
    private func buildGardenBackdrop() {
        let floor = SCNFloor()
        floor.reflectivity = 0.04
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor(red: 0.78, green: 0.94, blue: 0.82, alpha: 1.0)
        floor.materials = [floorMaterial]
        let floorNode = SCNNode(geometry: floor)
        floorNode.position = SCNVector3(0, -1.48, 0)
        scene.rootNode.addChildNode(floorNode)

        addCloud(position: SCNVector3(-1.8, 1.75, -1.1), scale: 1.0)
        addCloud(position: SCNVector3(1.6, 1.55, -1.0), scale: 0.82)
        addFanPattern(position: SCNVector3(0, -1.15, -0.75))
        addFloatingLights()
        addBambooShadows()
    }

    /// 添加一组柔和云纹节点。
    private func addCloud(position: SCNVector3, scale: Float) {
        let group = SCNNode()
        group.position = position
        group.scale = SCNVector3(scale, scale, scale)

        for index in 0..<4 {
            let sphere = SCNSphere(radius: CGFloat(0.13 + Float(index % 2) * 0.04))
            sphere.segmentCount = 16
            let material = SCNMaterial()
            material.diffuse.contents = UIColor(white: 1.0, alpha: 0.72)
            sphere.materials = [material]
            let node = SCNNode(geometry: sphere)
            node.position = SCNVector3(Float(index) * 0.16, Float(index % 2) * 0.05, 0)
            node.scale.z = 0.26
            group.addChildNode(node)
        }

        let drift = SCNAction.moveBy(x: 0.12, y: 0.03, z: 0, duration: 2.8)
        group.runAction(.repeatForever(.sequence([drift, drift.reversed()])))
        scene.rootNode.addChildNode(group)
    }

    /// 添加纸扇纹理感的半圆装饰。
    private func addFanPattern(position: SCNVector3) {
        let fan = SCNNode()
        fan.position = position
        for index in 0..<9 {
            let rib = SCNBox(width: 0.015, height: 0.82, length: 0.01, chamferRadius: 0.004)
            let material = SCNMaterial()
            material.diffuse.contents = UIColor(red: 1.0, green: 0.74, blue: 0.58, alpha: 0.42)
            rib.materials = [material]
            let node = SCNNode(geometry: rib)
            node.pivot = SCNMatrix4MakeTranslation(0, -0.41, 0)
            node.eulerAngles.z = Float(index - 4) * 0.18
            fan.addChildNode(node)
        }
        scene.rootNode.addChildNode(fan)
    }

    /// 添加漂浮光点以增强动漫感。
    private func addFloatingLights() {
        for index in 0..<18 {
            let sphere = SCNSphere(radius: 0.018)
            sphere.segmentCount = 8
            let material = SCNMaterial()
            material.diffuse.contents = GamePalette.gold
            material.emission.contents = UIColor(red: 1.0, green: 0.58, blue: 0.15, alpha: 0.65)
            sphere.materials = [material]
            let node = SCNNode(geometry: sphere)
            node.position = SCNVector3(Float.random(in: -2.1...2.1), Float.random(in: -0.8...1.8), Float.random(in: -0.65...0.25))
            let float = SCNAction.moveBy(x: 0, y: 0.14, z: 0, duration: TimeInterval.random(in: 1.4...2.8))
            let fade = SCNAction.sequence([.fadeOpacity(to: 0.25, duration: 0.7), .fadeOpacity(to: 1.0, duration: 0.7)])
            node.runAction(.repeatForever(.group([.sequence([float, float.reversed()]), fade])))
            scene.rootNode.addChildNode(node)
            node.name = "floating_light_\(index)"
        }
    }

    /// 添加竹影风格的竖向装饰。
    private func addBambooShadows() {
        for x in [-2.15, 2.12] {
            for offset in 0..<4 {
                let stem = SCNCylinder(radius: 0.015, height: 1.7)
                let material = SCNMaterial()
                material.diffuse.contents = UIColor(red: 0.18, green: 0.46, blue: 0.32, alpha: 0.28)
                stem.materials = [material]
                let node = SCNNode(geometry: stem)
                node.position = SCNVector3(Float(x) + Float(offset) * 0.06, -0.45, -0.85)
                node.eulerAngles.z = Float.random(in: -0.08...0.08)
                scene.rootNode.addChildNode(node)
            }
        }
    }

    /// 重建五个拥有不同节奏的月亮门。
    private func rebuildGates() {
        gates.forEach { $0.removeFromParentNode() }
        gates.removeAll()

        let styles: [GateStyle] = [.quick, .balanced, .trick, .lazy, .quick]
        let sideColumnX: Float = 0.60
        let positions = [
            SCNVector3(-sideColumnX, 0.96, 0),
            SCNVector3(sideColumnX, 0.96, 0),
            SCNVector3(0, 0.18, 0),
            SCNVector3(-sideColumnX, -0.60, 0),
            SCNVector3(sideColumnX, -0.60, 0)
        ]

        for index in 0..<positions.count {
            let gate = MahjongGateNode(gateID: index, style: styles[index])
            gate.position = positions[index]
            gate.scale = SCNVector3(0.62, 0.62, 0.62)
            scene.rootNode.addChildNode(gate)
            gates.append(gate)
        }
    }

    /// 重置单局数据。
    private func resetGameValues() {
        invalidateAllTimers()
        score = 0
        combo = 0
        maxCombo = 0
        timeRemaining = mode.duration
        correctTaps = 0
        wrongTaps = 0
        targetHint = defaultHint()
        eventText = ""
        isLuckyStreakActive = false
        lastResult = nil
        currentTarget = nil
    }

    /// 返回当前模式下的默认提示文案。
    private func defaultHint() -> String {
        switch mode {
        case .classic:
            return "Tap Number Tiles Only"
        case .target:
            return "Tap Only The Called Tile"
        case .frenzy:
            return "Blitz! Tap Number Tiles Fast"
        }
    }

    /// 开启倒计时。
    private func startCountdown() {
        gameTimer?.invalidate()
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tickGameClock()
        }
        RunLoop.main.add(gameTimer!, forMode: .common)
    }

    /// 处理每秒倒计时。
    private func tickGameClock() {
        guard state == .playing else { return }
        timeRemaining -= 1
        if timeRemaining <= 0 {
            finishGame()
        }
    }

    /// 为所有门安排下一次随机开启。
    private func scheduleAllGates() {
        for gate in gates {
            scheduleNextOpen(for: gate)
        }
    }

    /// 安排指定门的下一次开启。
    private func scheduleNextOpen(for gate: MahjongGateNode) {
        guard state == .playing else { return }
        let delay = gate.style.nextDelay() * mode.paceScale
        gateTimers[gate.gateID]?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self, weak gate] _ in
            guard let self = self, let gate = gate else { return }
            self.openGate(gate)
        }
        gateTimers[gate.gateID] = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    /// 打开指定门并展示一张随机麻将牌。
    private func openGate(_ gate: MahjongGateNode) {
        guard state == .playing else { return }
        if gate.currentTile != nil {
            gate.hideTile()
            gate.setRare(false)
            scheduleNextOpen(for: gate)
            return
        }

        let isRareGate = Int.random(in: 0..<100) < mode.rareGateChance
        let tile = MahjongTileNode(tileType: tileTypeForNextReveal())
        gate.setRare(isRareGate)
        gate.setTile(tile)
        triggerGateOpenFeedback(isRare: isRareGate)
        gate.revealTile()

        closeTimers[gate.gateID]?.invalidate()
        let closeTimer = Timer.scheduledTimer(withTimeInterval: gate.style.visibleDuration() * mode.paceScale, repeats: false) { [weak self, weak gate] _ in
            guard let self = self, let gate = gate else { return }
            gate.hideTile()
            gate.setRare(false)
            self.scheduleNextOpen(for: gate)
        }
        closeTimers[gate.gateID] = closeTimer
        RunLoop.main.add(closeTimer, forMode: .common)
    }

    /// 决定下一张要出现的牌。指定目标模式下会有较高概率直接刷出当前目标牌，
    /// 保证目标始终可达；其余情况沿用原始随机逻辑。
    private func tileTypeForNextReveal() -> MahjongTileType {
        if mode.usesTargetRule, let target = currentTarget, Int.random(in: 0..<100) < 38 {
            return target
        }
        return MahjongTileType.randomTile()
    }

    /// 处理玩家点中牌后的得分与反馈。
    private func handleTileTap(_ tile: MahjongTileNode) {
        tile.isTouchable = false
        guard let gate = gates.first(where: { $0.currentTile === tile }) else { return }
        closeTimers[gate.gateID]?.invalidate()

        if isCorrectTap(tile.tileType) {
            correctTaps += 1
            let previousCombo = combo
            let baseScore = isLuckyStreakActive ? 20 : 10
            let comboBonus = comboBonusScore(for: previousCombo + 1)
            let normalScore = (baseScore + comboBonus) * mode.scoreMultiplier
            let gained = gate.isRare ? normalScore * 2 : normalScore
            score += gained
            combo += 1
            maxCombo = max(maxCombo, combo)
            updatePositiveHint()
            showEventTextAfterCorrectTap(isRareGate: gate.isRare)
            spawnCorrectEffect(at: tile.presentation.worldPosition)
            spawnComboEffect(at: tile.presentation.worldPosition, combo: combo)
            if gate.isRare {
                gate.playRareCaptureFeedback()
                spawnRareCaptureEffect(at: tile.presentation.worldPosition)
            }
            if combo >= 5 && combo % 5 == 0 {
                activateLuckyStreak()
            }
            if mode.usesTargetRule {
                rollNewTarget()
            }
        } else {
            wrongTaps += 1
            score = max(0, score - 12)
            combo = 0
            targetHint = defaultHint()
            showEvent("Watch Out!")
            deactivateLuckyStreak()
            spawnWrongEffect(at: tile.presentation.worldPosition)
        }

        gate.hideTile()
        gate.setRare(false)
        scheduleNextOpen(for: gate)
    }

    /// 按当前模式判定这次点击是否算“正确”。
    /// 经典 / 疯狂：点数字牌为正确；指定目标：点中当前目标牌为正确。
    private func isCorrectTap(_ tileType: MahjongTileType) -> Bool {
        if mode.usesTargetRule {
            guard let target = currentTarget else { return tileType.kind == .number }
            return tileType == target
        }
        return tileType.kind == .number
    }

    /// 根据当前连击返回额外分，鼓励连续命中。
    private func comboBonusScore(for combo: Int) -> Int {
        switch combo {
        case 12...:
            return 10
        case 6...:
            return 5
        default:
            return 0
        }
    }

    /// 根据正确点击的上下文展示事件文案。
    private func showEventTextAfterCorrectTap(isRareGate: Bool) {
        if mode.usesTargetRule {
            showEvent(isRareGate ? "Rare Target!" : "Target Hit!")
        } else if isRareGate {
            showEvent("Rare Bonus!")
        } else if combo >= 5 && combo % 5 == 0 {
            showEvent("Lucky Streak!")
        } else if combo >= 10 {
            showEvent("Combo x\(combo)!")
        } else {
            showEvent("Great Flow!")
        }
    }

    /// 根据当前连击更新鼓励提示。
    private func updatePositiveHint() {
        if combo >= 12 {
            targetHint = "Perfect Timing!"
        } else if combo >= 6 {
            targetHint = "Great Flow!"
        } else {
            targetHint = defaultHint()
        }
    }

    /// 抽取一个新的目标牌（指定目标模式）并刷新提示与顶部事件。
    private func rollNewTarget() {
        var next = MahjongTileType.randomTile()
        // 避免与当前目标完全相同，让目标切换更有辨识度。
        if let current = currentTarget {
            var guardCount = 0
            while next == current && guardCount < 6 {
                next = MahjongTileType.randomTile()
                guardCount += 1
            }
        }
        currentTarget = next
        targetHint = "Target: \(next.displayText)"
        showEvent("New Target: \(next.displayText)")
    }

    /// 安排下一次目标切换，让玩家保持专注（指定目标模式）。
    private func scheduleNextTargetRoll() {
        guard state == .playing, mode.usesTargetRule else { return }
        targetTimer?.invalidate()
        let delay = TimeInterval.random(in: 4.5...7.0)
        let timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self = self, self.state == .playing else { return }
            self.rollNewTarget()
            self.scheduleNextTargetRoll()
        }
        targetTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    /// 激活短暂 Lucky Streak 加分状态。
    private func activateLuckyStreak() {
        isLuckyStreakActive = true
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        luckyTimer?.invalidate()
        luckyTimer = Timer.scheduledTimer(withTimeInterval: 6.0, repeats: false) { [weak self] _ in
            self?.deactivateLuckyStreak()
        }
        if let luckyTimer = luckyTimer {
            RunLoop.main.add(luckyTimer, forMode: .common)
        }
    }

    /// 关闭 Lucky Streak 状态。
    private func deactivateLuckyStreak() {
        luckyTimer?.invalidate()
        luckyTimer = nil
        isLuckyStreakActive = false
    }

    /// 展示短暂的顶部事件文案。
    private func showEvent(_ text: String) {
        eventText = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            if self?.eventText == text {
                self?.eventText = ""
            }
        }
    }

    /// 创建正确点击的星星、花瓣和金色光点反馈。
    private func spawnCorrectEffect(at position: SCNVector3) {
        UIImpactFeedbackGenerator(style: combo >= 8 ? .medium : .light).impactOccurred()
        for index in 0..<10 {
            let star = makeSparkNode(color: index % 2 == 0 ? GamePalette.gold : UIColor(red: 1.0, green: 0.62, blue: 0.78, alpha: 1.0))
            star.position = position
            scene.rootNode.addChildNode(star)
            let dx = Float.random(in: -0.32...0.32)
            let dy = Float.random(in: 0.12...0.46)
            let dz = Float.random(in: -0.08...0.12)
            let move = SCNAction.moveBy(x: CGFloat(dx), y: CGFloat(dy), z: CGFloat(dz), duration: 0.55)
            let fade = SCNAction.fadeOut(duration: 0.55)
            let rotate = SCNAction.rotateBy(x: 0, y: 0, z: CGFloat(Float.pi * 1.6), duration: 0.55)
            star.runAction(.sequence([.group([move, fade, rotate]), .removeFromParentNode()]))
        }
    }

    /// 创建连击阶段性的放大波纹和星光反馈。
    private func spawnComboEffect(at position: SCNVector3, combo: Int) {
        guard combo >= 3 else { return }
        let ring = SCNTorus(ringRadius: 0.16 + CGFloat(min(combo, 12)) * 0.008, pipeRadius: 0.008)
        let material = SCNMaterial()
        material.diffuse.contents = combo >= 10 ? UIColor.white : GamePalette.gold
        material.emission.contents = combo >= 10 ? UIColor(white: 1.0, alpha: 0.65) : UIColor(red: 1.0, green: 0.66, blue: 0.12, alpha: 0.48)
        ring.materials = [material]

        let node = SCNNode(geometry: ring)
        node.position = SCNVector3(position.x, position.y, position.z + 0.02)
        scene.rootNode.addChildNode(node)

        let scale: CGFloat = combo >= 10 ? 2.8 : 2.0
        node.runAction(.sequence([
            .group([.scale(to: scale, duration: 0.36), .fadeOut(duration: 0.36)]),
            .removeFromParentNode()
        ]))

        if combo % 5 == 0 {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    /// 创建稀有门命中时的金币感爆发反馈。
    private func spawnRareCaptureEffect(at position: SCNVector3) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        for _ in 0..<16 {
            let spark = makeSparkNode(color: GamePalette.gold)
            spark.position = position
            spark.scale = SCNVector3(1.35, 1.35, 1.35)
            scene.rootNode.addChildNode(spark)

            let dx = Float.random(in: -0.46...0.46)
            let dy = Float.random(in: 0.18...0.58)
            let dz = Float.random(in: -0.1...0.16)
            let move = SCNAction.moveBy(x: CGFloat(dx), y: CGFloat(dy), z: CGFloat(dz), duration: 0.68)
            let fade = SCNAction.fadeOut(duration: 0.68)
            let spin = SCNAction.rotateBy(x: 0, y: 0, z: CGFloat(Float.pi * 2), duration: 0.68)
            spark.runAction(.sequence([.group([move, fade, spin]), .removeFromParentNode()]))
        }
    }

    /// 创建错误点击的红色波纹反馈。
    private func spawnWrongEffect(at position: SCNVector3) {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        let torus = SCNTorus(ringRadius: 0.16, pipeRadius: 0.012)
        let material = SCNMaterial()
        material.diffuse.contents = GamePalette.coral
        material.emission.contents = UIColor(red: 0.8, green: 0.05, blue: 0.05, alpha: 0.5)
        torus.materials = [material]
        let ripple = SCNNode(geometry: torus)
        ripple.position = position
        scene.rootNode.addChildNode(ripple)
        ripple.runAction(.sequence([
            .group([.scale(to: 2.2, duration: 0.42), .fadeOut(duration: 0.42)]),
            .removeFromParentNode()
        ]))
    }

    /// 创建一个小型星光节点。
    private func makeSparkNode(color: UIColor) -> SCNNode {
        let box = SCNBox(width: 0.035, height: 0.035, length: 0.008, chamferRadius: 0.006)
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.emission.contents = color.withAlphaComponent(0.35)
        box.materials = [material]
        return SCNNode(geometry: box)
    }

    /// 在月亮门开启时触发设备震动，稀有门使用更强反馈。
    private func triggerGateOpenFeedback(isRare: Bool) {
        let generator = UIImpactFeedbackGenerator(style: isRare ? .medium : .soft)
        generator.prepare()
        generator.impactOccurred()
    }

    /// 从命中的子节点向上查找麻将牌节点。
    private func findTileNode(from node: SCNNode) -> MahjongTileNode? {
        var current: SCNNode? = node
        while let candidate = current {
            if let tile = candidate as? MahjongTileNode {
                return tile
            }
            current = candidate.parent
        }
        return nil
    }

    /// 收起所有当前可见的牌。
    private func closeVisibleTiles() {
        for gate in gates where gate.currentTile != nil {
            gate.hideTile()
            gate.setRare(false)
        }
    }

    /// 完成游戏并生成结算数据。
    private func finishGame() {
        invalidateAllTimers()
        state = .gameOver
        scene.isPaused = true
        isLuckyStreakActive = false
        gates.forEach { $0.setRare(false) }
        bestScore = max(bestScore, score)
        UserDefaults.standard.set(bestScore, forKey: Self.bestScoreKey)
        let result = GameResult(finalScore: score, bestScore: bestScore, accuracy: accuracyValue(), maxCombo: maxCombo, mode: mode)
        lastResult = result
        saveGameRecord(from: result)
    }

    /// 将一局结算结果追加保存到本地记录。
    private func saveGameRecord(from result: GameResult) {
        let record = GameRecord(finalScore: result.finalScore, accuracy: result.accuracy, maxCombo: result.maxCombo, mode: result.mode)
        gameRecords.insert(record, at: 0)
        if gameRecords.count > 30 {
            gameRecords = Array(gameRecords.prefix(30))
        }
        if let data = try? JSONEncoder().encode(gameRecords) {
            UserDefaults.standard.set(data, forKey: Self.recordsKey)
        }
    }

    /// 从本地存储读取历史游戏记录。
    private static func loadGameRecords() -> [GameRecord] {
        guard let data = UserDefaults.standard.data(forKey: recordsKey),
              let records = try? JSONDecoder().decode([GameRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.playedAt > $1.playedAt }
    }

    /// 清理所有门相关计时器。
    private func invalidateGateTimers() {
        gateTimers.values.forEach { $0.invalidate() }
        closeTimers.values.forEach { $0.invalidate() }
        gateTimers.removeAll()
        closeTimers.removeAll()
    }

    /// 清理所有计时器。
    private func invalidateAllTimers() {
        invalidateGateTimers()
        gameTimer?.invalidate()
        gameTimer = nil
        luckyTimer?.invalidate()
        luckyTimer = nil
        targetTimer?.invalidate()
        targetTimer = nil
    }
}
