import SceneKit
import UIKit

/// 表示一张可点击的 3D 麻将元素牌。
final class MahjongTileNode: SCNNode {
    let tileType: MahjongTileType
    var isTouchable: Bool = true

    private let faceNode = SCNNode()

    /// 表示数字牌在中国麻将中的花色。
    private enum NumberSuit {
        case dots
        case bamboo
        case characters
    }

    /// 使用指定牌型创建程序化麻将牌节点。
    init(tileType: MahjongTileType) {
        self.tileType = tileType
        super.init()
        name = "mahjong_tile"
        buildTileBody()
        buildFaceText()
        buildDecorativeBorder()
        runPersonalityAnimation()
    }

    /// 反序列化入口，本游戏不通过归档创建节点。
    required init?(coder: NSCoder) {
        return nil
    }

    /// 构建带倒角、绿色侧边和内嵌正面的中国麻将牌体。
    private func buildTileBody() {
        let body = SCNBox(width: 0.62, height: 0.86, length: 0.14, chamferRadius: 0.06)
        let front = SCNMaterial()
        front.diffuse.contents = UIColor(red: 1.0, green: 0.97, blue: 0.88, alpha: 1.0)
        front.specular.contents = UIColor.white
        front.shininess = 0.72

        let side = SCNMaterial()
        side.diffuse.contents = UIColor(red: 0.08, green: 0.56, blue: 0.36, alpha: 1.0)
        side.emission.contents = UIColor(red: 0.0, green: 0.12, blue: 0.08, alpha: 0.08)
        side.specular.contents = UIColor(red: 0.72, green: 1.0, blue: 0.84, alpha: 1.0)
        side.shininess = 0.42
        body.materials = [side, side, side, side, front, side]

        let node = SCNNode(geometry: body)
        node.castsShadow = true
        addChildNode(node)

        let face = SCNPlane(width: 0.50, height: 0.70)
        face.cornerRadius = 0.045
        let faceMaterial = SCNMaterial()
        faceMaterial.diffuse.contents = UIColor(red: 1.0, green: 0.99, blue: 0.93, alpha: 0.95)
        faceMaterial.emission.contents = UIColor(red: 0.12, green: 0.09, blue: 0.02, alpha: 0.04)
        faceMaterial.isDoubleSided = false
        face.materials = [faceMaterial]
        faceNode.geometry = face
        faceNode.position = SCNVector3(0, 0, 0.074)
        addChildNode(faceNode)
    }

    /// 构建更贴近中国麻将的牌面图案。
    private func buildFaceText() {
        switch tileType {
        case .number(let value):
            buildNumberFace(value: value)
        case .honor(let name):
            buildHonorFace(name: name)
        }
    }

    /// 构建牌面的双层细边框装饰。
    private func buildDecorativeBorder() {
        let material = borderMaterial(color: UIColor(red: 0.12, green: 0.52, blue: 0.34, alpha: 1.0))
        let innerMaterial = borderMaterial(color: tileType.kind == .number ? GamePalette.gold : GamePalette.coral)

        let top = borderSegment(width: 0.46, height: 0.014, material: material)
        top.position = SCNVector3(0, 0.335, 0.082)
        addChildNode(top)

        let bottom = borderSegment(width: 0.46, height: 0.014, material: material)
        bottom.position = SCNVector3(0, -0.335, 0.082)
        addChildNode(bottom)

        let left = borderSegment(width: 0.014, height: 0.64, material: material)
        left.position = SCNVector3(-0.245, 0, 0.082)
        addChildNode(left)

        let right = borderSegment(width: 0.014, height: 0.64, material: material)
        right.position = SCNVector3(0.245, 0, 0.082)
        addChildNode(right)

        let innerTop = borderSegment(width: 0.32, height: 0.008, material: innerMaterial)
        innerTop.position = SCNVector3(0, 0.29, 0.084)
        addChildNode(innerTop)

        let innerBottom = borderSegment(width: 0.32, height: 0.008, material: innerMaterial)
        innerBottom.position = SCNVector3(0, -0.29, 0.084)
        addChildNode(innerBottom)
    }

    /// 创建一个边框小块节点。
    private func borderSegment(width: CGFloat, height: CGFloat, material: SCNMaterial) -> SCNNode {
        let box = SCNBox(width: width, height: height, length: 0.01, chamferRadius: 0.006)
        box.materials = [material]
        return SCNNode(geometry: box)
    }

    /// 创建用于牌面边框的微发光材质。
    private func borderMaterial(color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.emission.contents = color.withAlphaComponent(0.12)
        material.specular.contents = UIColor.white
        material.shininess = 0.35
        return material
    }

    /// 构建数字牌的筒、条、万图案。
    private func buildNumberFace(value: Int) {
        switch numberSuit(for: value) {
        case .dots:
            buildDotFace(value: value)
        case .bamboo:
            buildBambooFace(value: value)
        case .characters:
            buildCharacterFace(value: value)
        }
    }

    /// 构建筒子牌面的圆形图案。
    private func buildDotFace(value: Int) {
        for (index, point) in layoutPoints(for: value).enumerated() {
            let color = [GamePalette.coral, UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0), GamePalette.jade][index % 3]
            let dot = makeDot(radius: value == 1 ? 0.105 : 0.052, color: color)
            dot.position = SCNVector3(Float(point.x), Float(point.y), 0.088)
            addChildNode(dot)
        }
    }

    /// 构建条子牌面的竹节图案。
    private func buildBambooFace(value: Int) {
        for point in layoutPoints(for: value) {
            let bamboo = makeBamboo()
            bamboo.position = SCNVector3(Float(point.x), Float(point.y), 0.088)
            addChildNode(bamboo)
        }
    }

    /// 构建万字牌面的中文数字图案。
    private func buildCharacterFace(value: Int) {
        addFaceText(chineseNumber(for: value), fontSize: 0.22, color: GamePalette.coral, position: SCNVector3(0, 0.11, 0.087), extrusion: 0.006)
        addFaceText("萬", fontSize: 0.17, color: UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0), position: SCNVector3(0, -0.13, 0.087), extrusion: 0.005)
    }

    /// 构建东南西北中发白的字牌图案。
    private func buildHonorFace(name: String) {
        let symbol = honorSymbol(for: name)
        addFaceText(symbol.text, fontSize: 0.25, color: symbol.color, position: SCNVector3(0, 0.04, 0.087), extrusion: 0.007)

        let seal = SCNBox(width: 0.17, height: 0.045, length: 0.008, chamferRadius: 0.006)
        seal.materials = [borderMaterial(color: symbol.color)]
        let sealNode = SCNNode(geometry: seal)
        sealNode.position = SCNVector3(0, -0.23, 0.087)
        addChildNode(sealNode)
    }

    /// 添加凸起的牌面文字。
    private func addFaceText(_ string: String, fontSize: CGFloat, color: UIColor, position: SCNVector3, extrusion: CGFloat) {
        let text = SCNText(string: string, extrusionDepth: extrusion)
        text.font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
        text.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        text.flatness = 0.02

        let material = SCNMaterial()
        material.diffuse.contents = color
        material.specular.contents = UIColor.white
        material.shininess = 0.45
        text.materials = [material]

        let node = SCNNode(geometry: text)
        node.position = position
        centerTextNode(node)
        addChildNode(node)
    }

    /// 创建筒子牌上的彩色圆点。
    private func makeDot(radius: CGFloat, color: UIColor) -> SCNNode {
        let dot = SCNCylinder(radius: radius, height: 0.01)
        dot.radialSegmentCount = 32
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.specular.contents = UIColor.white
        dot.materials = [material]

        let node = SCNNode(geometry: dot)
        node.eulerAngles.x = Float.pi / 2
        return node
    }

    /// 创建条子牌上的单根竹节。
    private func makeBamboo() -> SCNNode {
        let group = SCNNode()
        let stalkMaterial = borderMaterial(color: GamePalette.jade)
        let jointMaterial = borderMaterial(color: UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0))

        let stalk = SCNBox(width: 0.026, height: 0.105, length: 0.01, chamferRadius: 0.012)
        stalk.materials = [stalkMaterial]
        group.addChildNode(SCNNode(geometry: stalk))

        for y in [-0.036, 0.036] {
            let joint = SCNBox(width: 0.06, height: 0.012, length: 0.011, chamferRadius: 0.006)
            joint.materials = [jointMaterial]
            let jointNode = SCNNode(geometry: joint)
            jointNode.position = SCNVector3(0, Float(y), 0.002)
            group.addChildNode(jointNode)
        }

        return group
    }

    /// 返回数字牌对应的中国麻将花色。
    private func numberSuit(for value: Int) -> NumberSuit {
        switch (value - 1) % 3 {
        case 0:
            return .dots
        case 1:
            return .bamboo
        default:
            return .characters
        }
    }

    /// 返回牌面图案在九宫格中的排列位置。
    private func layoutPoints(for value: Int) -> [CGPoint] {
        let left: CGFloat = -0.11
        let right: CGFloat = 0.11
        let top: CGFloat = 0.20
        let midHigh: CGFloat = 0.10
        let center: CGFloat = 0
        let midLow: CGFloat = -0.10
        let bottom: CGFloat = -0.20

        switch value {
        case 1:
            return [CGPoint(x: 0, y: center)]
        case 2:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: bottom)]
        case 3:
            return [CGPoint(x: left, y: top), CGPoint(x: 0, y: center), CGPoint(x: right, y: bottom)]
        case 4:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: top), CGPoint(x: left, y: bottom), CGPoint(x: right, y: bottom)]
        case 5:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: top), CGPoint(x: 0, y: center), CGPoint(x: left, y: bottom), CGPoint(x: right, y: bottom)]
        case 6:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: top), CGPoint(x: left, y: center), CGPoint(x: right, y: center), CGPoint(x: left, y: bottom), CGPoint(x: right, y: bottom)]
        case 7:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: top), CGPoint(x: left, y: center), CGPoint(x: right, y: center), CGPoint(x: 0, y: midLow), CGPoint(x: left, y: bottom), CGPoint(x: right, y: bottom)]
        case 8:
            return [CGPoint(x: left, y: top), CGPoint(x: right, y: top), CGPoint(x: left, y: midHigh), CGPoint(x: right, y: midHigh), CGPoint(x: left, y: midLow), CGPoint(x: right, y: midLow), CGPoint(x: left, y: bottom), CGPoint(x: right, y: bottom)]
        default:
            return [CGPoint(x: left, y: top), CGPoint(x: 0, y: top), CGPoint(x: right, y: top), CGPoint(x: left, y: center), CGPoint(x: 0, y: center), CGPoint(x: right, y: center), CGPoint(x: left, y: bottom), CGPoint(x: 0, y: bottom), CGPoint(x: right, y: bottom)]
        }
    }

    /// 返回万字牌使用的中文数字。
    private func chineseNumber(for value: Int) -> String {
        let numbers = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
        return numbers[max(0, min(value - 1, numbers.count - 1))]
    }

    /// 返回字牌对应的中文牌面和颜色。
    private func honorSymbol(for name: String) -> (text: String, color: UIColor) {
        switch name {
        case "East":
            return ("東", UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0))
        case "South":
            return ("南", UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0))
        case "West":
            return ("西", UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0))
        case "North":
            return ("北", UIColor(red: 0.08, green: 0.42, blue: 0.86, alpha: 1.0))
        case "Green":
            return ("發", GamePalette.jade)
        case "White":
            return ("白", UIColor(red: 0.24, green: 0.26, blue: 0.30, alpha: 1.0))
        default:
            return ("中", GamePalette.coral)
        }
    }

    /// 将文字节点的几何中心对齐到自身原点。
    private func centerTextNode(_ node: SCNNode) {
        let (minBox, maxBox) = node.boundingBox
        let width = maxBox.x - minBox.x
        let height = maxBox.y - minBox.y
        node.pivot = SCNMatrix4MakeTranslation(minBox.x + width / 2.0, minBox.y + height / 2.0, 0)
    }

    /// 根据牌型播放轻微个性动画，数字弹跳，字牌摇摆。
    private func runPersonalityAnimation() {
        switch tileType.kind {
        case .number:
            let up = SCNAction.moveBy(x: 0, y: 0.035, z: 0, duration: 0.34)
            up.timingMode = .easeInEaseOut
            let down = up.reversed()
            runAction(.repeatForever(.sequence([up, down])))
        case .honor:
            let left = SCNAction.rotateBy(x: 0, y: 0, z: 0.075, duration: 0.24)
            let right = SCNAction.rotateBy(x: 0, y: 0, z: -0.15, duration: 0.48)
            let center = SCNAction.rotateBy(x: 0, y: 0, z: 0.075, duration: 0.24)
            runAction(.repeatForever(.sequence([left, right, center, .wait(duration: 0.15)])))
        }
    }
}
