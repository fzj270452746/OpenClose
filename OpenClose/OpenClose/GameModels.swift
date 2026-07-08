import Foundation
import SceneKit
import SwiftUI

/// 表示麻将牌的玩法类别。
enum TileKind {
    case number
    case honor
}

/// 表示游戏中会出现的原创麻将元素牌型。
enum MahjongTileType: Equatable {
    case number(Int)
    case honor(String)

    /// 返回牌面的玩法类别。
    var kind: TileKind {
        switch self {
        case .number:
            return .number
        case .honor:
            return .honor
        }
    }

    /// 返回展示在 3D 牌面上的英文文本。
    var displayText: String {
        switch self {
        case .number(let value):
            return "\(value)"
        case .honor(let value):
            return value
        }
    }

    /// 返回数字牌的辅助英文风格名称。
    var subtitle: String {
        switch self {
        case .number(let value):
            let suits = ["Dot", "Bamboo", "Character"]
            return "\(value) \(suits[(value - 1) % suits.count])"
        case .honor:
            return "Charm"
        }
    }

    /// 随机生成一张牌，数字牌占比更高以保证休闲节奏。
    static func randomTile() -> MahjongTileType {
        let honorNames = ["East", "South", "West", "North", "Red", "Green", "White"]
        if Int.random(in: 0..<100) < 68 {
            return .number(Int.random(in: 1...9))
        }
        return .honor(honorNames.randomElement() ?? "East")
    }
}

/// 表示主游戏流程状态。
enum GameState {
    case menu
    case playing
    case paused
    case gameOver
    case records
    case howToPlay
}

/// 表示可选择的玩法模式。不同模式复用同一套月亮门 / 麻将牌 / 3D 引擎，
/// 仅通过时长、节奏、稀有概率、计分规则的差异衍生出不同体验。
enum GameMode: String, CaseIterable, Codable {
    /// 经典模式：60 秒，点数字牌避字牌，数值与原始玩法完全一致。
    case classic
    /// 指定目标模式：顶部随机指定“只点某张牌”，命中目标高分，其余牌扣分。
    case target
    /// 限时疯狂模式：30 秒短局，门开合极快、稀有门更多、基础分更高。
    case frenzy

    /// 返回模式的英文展示名称。
    var title: String {
        switch self {
        case .classic:
            return "Classic"
        case .target:
            return "Target Hunt"
        case .frenzy:
            return "Frenzy 30"
        }
    }

    /// 返回菜单中展示的一句话玩法说明。
    var subtitle: String {
        switch self {
        case .classic:
            return "Tap number tiles, dodge honors. 60s."
        case .target:
            return "Only tap the called tile. It keeps changing!"
        case .frenzy:
            return "30s blitz. Faster gates, richer rewards."
        }
    }

    /// 返回菜单卡片使用的图标符号。
    var symbol: String {
        switch self {
        case .classic:
            return "🀄️"
        case .target:
            return "🎯"
        case .frenzy:
            return "⚡️"
        }
    }

    /// 返回该模式一局的总时长（秒）。
    var duration: Int {
        switch self {
        case .classic, .target:
            return 60
        case .frenzy:
            return 30
        }
    }

    /// 返回门开合节奏的缩放系数，越小门开合越快。
    var paceScale: Double {
        switch self {
        case .classic, .target:
            return 1.0
        case .frenzy:
            return 0.62
        }
    }

    /// 返回该模式的稀有门出现概率（百分比）。
    var rareGateChance: Int {
        switch self {
        case .classic, .target:
            return 14
        case .frenzy:
            return 26
        }
    }

    /// 返回正确点击的基础分倍率。
    var scoreMultiplier: Int {
        switch self {
        case .classic, .target:
            return 1
        case .frenzy:
            return 2
        }
    }

    /// 该模式是否使用“指定目标”判定逻辑。
    var usesTargetRule: Bool {
        return self == .target
    }
}

/// 表示不同月亮门的个性节奏。
enum GateStyle: CaseIterable {
    case quick
    case lazy
    case trick
    case balanced

    /// 返回门的英文展示名称。
    var title: String {
        switch self {
        case .quick:
            return "Quick Gate"
        case .lazy:
            return "Lazy Gate"
        case .trick:
            return "Trick Gate"
        case .balanced:
            return "Flow Gate"
        }
    }

    /// 返回下一次开启前的随机等待时间。
    func nextDelay() -> TimeInterval {
        switch self {
        case .quick:
            return TimeInterval.random(in: 0.35...0.9)
        case .lazy:
            return TimeInterval.random(in: 1.0...1.9)
        case .trick:
            return TimeInterval.random(in: 0.45...1.5)
        case .balanced:
            return TimeInterval.random(in: 0.7...1.3)
        }
    }

    /// 返回门保持开启的随机时间。
    func visibleDuration() -> TimeInterval {
        switch self {
        case .quick:
            return TimeInterval.random(in: 0.8...1.15)
        case .lazy:
            return TimeInterval.random(in: 1.35...1.85)
        case .trick:
            return TimeInterval.random(in: 0.65...1.35)
        case .balanced:
            return TimeInterval.random(in: 1.0...1.45)
        }
    }

    /// 返回门开启动画时长。
    var openAnimationDuration: TimeInterval {
        switch self {
        case .quick:
            return 0.18
        case .lazy:
            return 0.34
        case .trick:
            return 0.22
        case .balanced:
            return 0.26
        }
    }
}

/// 表示分数反馈事件。
enum ScoreEvent {
    case correct
    case wrong
    case combo
    case luckyStreak
}

/// 表示一局游戏的结算结果。
struct GameResult {
    let finalScore: Int
    let bestScore: Int
    let accuracy: Double
    let maxCombo: Int
    let mode: GameMode
}

/// 表示一条可持久化的游戏记录。
struct GameRecord: Identifiable, Codable {
    let id: UUID
    let playedAt: Date
    let finalScore: Int
    let accuracy: Double
    let maxCombo: Int
    let mode: GameMode

    /// 使用结算数据创建一条新的游戏记录。
    init(id: UUID = UUID(), playedAt: Date = Date(), finalScore: Int, accuracy: Double, maxCombo: Int, mode: GameMode = .classic) {
        self.id = id
        self.playedAt = playedAt
        self.finalScore = finalScore
        self.accuracy = accuracy
        self.maxCombo = maxCombo
        self.mode = mode
    }

    /// 兼容旧存档：早期记录不含 mode 字段时按经典模式解码。
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        playedAt = try container.decode(Date.self, forKey: .playedAt)
        finalScore = try container.decode(Int.self, forKey: .finalScore)
        accuracy = try container.decode(Double.self, forKey: .accuracy)
        maxCombo = try container.decode(Int.self, forKey: .maxCombo)
        mode = try container.decodeIfPresent(GameMode.self, forKey: .mode) ?? .classic
    }
}

/// 提供游戏内复用的颜色。
enum GamePalette {
    static let skyTop = Color(red: 0.54, green: 0.83, blue: 1.0)
    static let skyBottom = Color(red: 1.0, green: 0.78, blue: 0.88)
    static let jade = UIColor(red: 0.18, green: 0.72, blue: 0.62, alpha: 1.0)
    static let ivory = UIColor(red: 1.0, green: 0.96, blue: 0.84, alpha: 1.0)
    static let gold = UIColor(red: 1.0, green: 0.78, blue: 0.24, alpha: 1.0)
    static let coral = UIColor(red: 1.0, green: 0.33, blue: 0.34, alpha: 1.0)
}
