import SwiftUI

/// 应用根视图，负责在开始页、游戏页和结果页之间切换。
struct ContentView: View {
    @StateObject private var controller = MahjongGameController()
    /// 首页当前选中的玩法模式。
    @State private var selectedMode: GameMode = .classic

    /// 构建应用根界面。
    var body: some View {
        Group {
            switch controller.state {
            case .menu:
                menuView
            case .playing, .paused:
                GameView(controller: controller)
            case .gameOver:
                ResultView(controller: controller)
            case .records:
                RecordsView(controller: controller)
            case .howToPlay:
                HowToPlayView(controller: controller)
            }
        }
    }

    /// 构建开始菜单界面。
    private var menuView: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [GamePalette.skyTop, GamePalette.skyBottom]), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    moonGateCard
                    modeSelectionCard
                    menuButtons
                    bestScoreView
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
            }
        }
    }

    /// 构建玩法模式选择卡片。
    private var modeSelectionCard: some View {
        VStack(spacing: 14) {
            Text("Choose Mode")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))
                .frame(maxWidth: .infinity, alignment: .center)

            VStack(spacing: 10) {
                ForEach(GameMode.allCases, id: \.self) { mode in
                    modeRow(mode)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.white.opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.white.opacity(0.9), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 10)
    }

    /// 构建单个模式选择行。
    private func modeRow(_ mode: GameMode) -> some View {
        let isSelected = selectedMode == mode
        return Button(action: {
            selectedMode = mode
        }) {
            HStack(spacing: 14) {
                Text(mode.symbol)
                    .font(.system(size: 26))
                    .frame(width: 44, height: 44)
                    .background(
                        Circle().fill(Color.white.opacity(isSelected ? 0.0 : 0.55))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.title)
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(isSelected ? .white : Color(red: 0.18, green: 0.26, blue: 0.38))
                    Text(mode.subtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isSelected ? Color.white.opacity(0.92) : Color(red: 0.40, green: 0.46, blue: 0.56))
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(isSelected ? .white : Color(red: 0.62, green: 0.68, blue: 0.76))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(modeRowBackground(isSelected: isSelected))
        }
        .buttonStyle(.plain)
    }

    /// 构建模式行背景，兼容 iOS 14（不使用 AnyShapeStyle）。
    @ViewBuilder
    private func modeRowBackground(isSelected: Bool) -> some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [Color.orange, Color(red: 1.0, green: 0.45, blue: 0.28)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        } else {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.5))
        }
    }

    /// 构建首页菜单按钮组。
    private var menuButtons: some View {
        VStack(spacing: 12) {
            Button(action: {
                controller.startGame(mode: selectedMode)
            }) {
                primaryButtonText("Start Game")
            }

            HStack(spacing: 12) {
                Button(action: {
                    controller.showRecords()
                }) {
                    secondaryButtonText("Records")
                }

                Button(action: {
                    controller.showHowToPlay()
                }) {
                    secondaryButtonText("How To Play")
                }
            }
        }
        .padding(.horizontal, 12)
    }

    /// 构建最高分显示。
    private var bestScoreView: some View {
        Text("Best Score \(controller.bestScore)")
            .font(.system(size: 15, weight: .heavy))
            .foregroundColor(Color(red: 0.25, green: 0.34, blue: 0.48))
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 构建开始页的月亮门主题卡片。
    private var moonGateCard: some View {
        ZStack {
            Circle()
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: [Color.white, Color(red: 0.36, green: 0.86, blue: 0.78), Color.orange]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 16
                )
                .frame(width: 170, height: 170)
                .shadow(color: Color.white.opacity(0.8), radius: 14, x: 0, y: 0)

            RoundedRectangle(cornerRadius: 18)
                .fill(Color(red: 1.0, green: 0.96, blue: 0.84))
                .frame(width: 66, height: 90)
                .rotationEffect(.degrees(-8))
                .shadow(color: Color.black.opacity(0.14), radius: 8, x: 0, y: 5)

            Text("8")
                .font(.system(size: 38, weight: .black))
                .foregroundColor(Color(red: 0.18, green: 0.70, blue: 0.62))

            Text("Lucky Streak!")
                .font(.system(size: 15, weight: .black))
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.orange.opacity(0.9)))
                .offset(y: 102)
        }
        .frame(height: 240)
    }

    /// 构建主按钮文本样式。
    private func primaryButtonText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 22, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [Color.orange, Color(red: 1.0, green: 0.45, blue: 0.28)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .shadow(color: Color.orange.opacity(0.35), radius: 16, x: 0, y: 9)
    }

    /// 构建次级按钮文本样式。
    private func secondaryButtonText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 16, weight: .black))
            .foregroundColor(Color(red: 0.28, green: 0.36, blue: 0.52))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.white.opacity(0.78))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.white.opacity(0.86), lineWidth: 1)
            )
    }
}
