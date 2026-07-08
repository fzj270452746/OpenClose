import SwiftUI

/// 展示游戏玩法说明和得分规则页面。
struct HowToPlayView: View {
    @ObservedObject var controller: MahjongGameController

    private let ruleSections: [RuleSection] = [
        RuleSection(title: "Goal", detail: "Tap number tiles as they pop out from the moon gates before they close."),
        RuleSection(title: "Avoid Honors", detail: "Do not tap East, South, West, North, Red, Green, or White tiles."),
        RuleSection(title: "Combo", detail: "Each correct tap adds to your combo. A wrong tap resets your rhythm."),
        RuleSection(title: "Lucky Streak", detail: "Every 5-hit combo starts a short bonus window with doubled score."),
        RuleSection(title: "Time", detail: "You have 60 seconds to score as high as possible.")
    ]

    /// 构建游戏说明页面。
    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [GamePalette.skyTop, GamePalette.skyBottom]), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    headerView
                    rulesCardView
                    modesCardView
                    tileGuideView
                    mainMenuButton
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
            }
        }
    }

    /// 构建页面标题区域。
    private var headerView: some View {
        VStack(spacing: 8) {
            Text("How To Play")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(Color(red: 0.12, green: 0.18, blue: 0.30))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("Learn the rhythm, pick the safe tiles, and build a streak.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color(red: 0.35, green: 0.42, blue: 0.54))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 18)
    }

    /// 构建玩法规则卡片。
    private var rulesCardView: some View {
        VStack(spacing: 14) {
            ForEach(ruleSections) { section in
                ruleRow(section)
            }
        }
        .padding(20)
        .background(cardBackground)
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 10)
    }

    /// 构建玩法模式介绍卡片。
    private var modesCardView: some View {
        VStack(spacing: 14) {
            Text("Game Modes")
                .font(.system(size: 24, weight: .black))
                .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(GameMode.allCases, id: \.self) { mode in
                HStack(alignment: .top, spacing: 12) {
                    Text(mode.symbol)
                        .font(.system(size: 22))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(red: 1.0, green: 0.96, blue: 0.84)))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(mode.title)
                            .font(.system(size: 18, weight: .black))
                            .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))
                        Text(mode.subtitle)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Color(red: 0.38, green: 0.44, blue: 0.54))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(20)
        .background(cardBackground)
        .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 8)
    }

    /// 构建牌型提示卡片。
    private var tileGuideView: some View {
        VStack(spacing: 14) {
            Text("Tile Guide")
                .font(.system(size: 24, weight: .black))
                .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                guideTile(title: "1-9", subtitle: "Tap", color: Color(red: 0.18, green: 0.70, blue: 0.62))
                guideTile(title: "Honor", subtitle: "Avoid", color: Color(red: 1.0, green: 0.33, blue: 0.34))
            }
        }
        .padding(20)
        .background(cardBackground)
        .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 8)
    }

    /// 构建返回首页按钮。
    private var mainMenuButton: some View {
        Button(action: {
            controller.returnToMenu()
        }) {
            Text("Main Menu")
                .font(.system(size: 19, weight: .black))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [Color.orange, Color(red: 1.0, green: 0.42, blue: 0.27)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.orange.opacity(0.3), radius: 12, x: 0, y: 7)
        }
    }

    /// 构建单条规则行。
    private func ruleRow(_ section: RuleSection) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(section.title.prefix(1))
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.orange.opacity(0.9)))

            VStack(alignment: .leading, spacing: 4) {
                Text(section.title)
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))

                Text(section.detail)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(red: 0.38, green: 0.44, blue: 0.54))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 构建牌型示意块。
    private func guideTile(title: String, subtitle: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 28, weight: .black))
                .foregroundColor(color)
                .minimumScaleFactor(0.75)
                .lineLimit(1)

            Text(subtitle)
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Color(red: 0.38, green: 0.44, blue: 0.54))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(red: 1.0, green: 0.96, blue: 0.84))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(color.opacity(0.35), lineWidth: 2)
        )
    }

    /// 构建复用的卡片背景。
    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(Color.white.opacity(0.76))
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(Color.white.opacity(0.88), lineWidth: 1)
            )
    }
}

/// 表示一段游戏说明内容。
private struct RuleSection: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
}
