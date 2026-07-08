import SwiftUI

/// 显示 3D 游戏场景、HUD、暂停层和 Lucky Streak 边缘光效。
struct GameView: View {
    @ObservedObject var controller: MahjongGameController

    /// 构建游戏主界面。
    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [GamePalette.skyTop, GamePalette.skyBottom]), startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            GameSceneView(controller: controller)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                hudView
                    .padding(.top, 12)
                    .padding(.horizontal, 16)

                if controller.mode == .target, let target = controller.currentTarget {
                    targetBanner(target)
                        .padding(.top, 10)
                        .padding(.horizontal, 16)
                }

                Spacer()

                instructionCard
                    .padding(.horizontal, 34)
                    .padding(.bottom, 8)
            }

            if controller.isLuckyStreakActive {
                luckyStreakBorder
            }

            if !controller.eventText.isEmpty {
                eventBadge
            }

            if controller.state == .paused {
                pauseOverlay
            }
        }
    }

    /// 根据当前模式返回底部说明副文案。
    private var instructionDetail: String {
        switch controller.mode {
        case .classic:
            return "Number tiles boost your combo. Honor tiles reset the rhythm."
        case .target:
            return "Tap only the called tile. Anything else breaks your combo."
        case .frenzy:
            return "Gates flip fast and rewards are doubled. Keep tapping!"
        }
    }

    /// 指定目标模式下的目标牌横幅。
    private func targetBanner(_ target: MahjongTileType) -> some View {
        HStack(spacing: 12) {
            Text("🎯 TARGET")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(.white.opacity(0.95))

            Text(target.displayText)
                .font(.system(size: 26, weight: .black))
                .foregroundColor(.white)
                .frame(minWidth: 52)
                .padding(.vertical, 4)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.22))
                )

            Text(target.subtitle)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [Color(red: 0.95, green: 0.35, blue: 0.42), Color(red: 1.0, green: 0.55, blue: 0.28)]),
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 5)
        .id(target.displayText)
        .transition(.scale.combined(with: .opacity))
    }

    /// 顶部 HUD，展示分数、连击、时间和暂停按钮。
    private var hudView: some View {
        HStack(spacing: 10) {
            statCard(title: "Score", value: "\(controller.score)")
            statCard(title: "Combo", value: "x\(controller.combo)")
            statCard(title: "Time", value: "\(controller.timeRemaining)")

            Button(action: {
                controller.pauseGame()
            }) {
                Text("Pause")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color(red: 0.28, green: 0.38, blue: 0.72).opacity(0.86))
                    )
                    .shadow(color: Color.black.opacity(0.16), radius: 8, x: 0, y: 5)
            }
        }
    }

    /// 底部目标说明卡片。
    private var instructionCard: some View {
        VStack(spacing: 4) {
            Text(controller.targetHint)
                .font(.system(size: 15, weight: .black))
                .foregroundColor(Color(red: 0.15, green: 0.22, blue: 0.32))
                .multilineTextAlignment(.center)
            Text(instructionDetail)
                .font(.system(size: 11, weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundColor(Color(red: 0.32, green: 0.38, blue: 0.48))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.86), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)
    }

    /// 构建一个 HUD 数据卡片。
    private func statCard(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color.white.opacity(0.9))
            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.22, green: 0.68, blue: 0.62).opacity(0.9),
                    Color(red: 0.24, green: 0.50, blue: 0.86).opacity(0.88)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: Color.black.opacity(0.14), radius: 8, x: 0, y: 5)
    }

    /// Lucky Streak 时显示的金色边缘流光。
    private var luckyStreakBorder: some View {
        RoundedRectangle(cornerRadius: 36)
            .stroke(
                LinearGradient(
                    gradient: Gradient(colors: [Color.yellow, Color.orange, Color.white, Color.yellow]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 8
            )
            .padding(8)
            .shadow(color: Color.yellow.opacity(0.78), radius: 18, x: 0, y: 0)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    /// 中央事件提示徽章。
    private var eventBadge: some View {
        VStack {
            Spacer()
                .frame(height: 150)
            Text(controller.eventText)
                .font(.system(size: 28, weight: .black))
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 22)
                        .fill(controller.eventText == "Watch Out!" ? Color.red.opacity(0.82) : Color.orange.opacity(0.88))
                )
                .shadow(color: Color.black.opacity(0.22), radius: 14, x: 0, y: 6)
            Spacer()
        }
        .allowsHitTesting(false)
    }

    /// 暂停弹窗层。
    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.34)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Paused")
                    .font(.system(size: 34, weight: .black))
                    .foregroundColor(Color(red: 0.15, green: 0.21, blue: 0.32))
                Text("Keep the rhythm fresh and tap number tiles only.")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(red: 0.35, green: 0.40, blue: 0.50))
                    .multilineTextAlignment(.center)

                Button(action: {
                    controller.resumeGame()
                }) {
                    primaryButtonText("Resume")
                }

                Button(action: {
                    controller.returnToMenu()
                }) {
                    secondaryButtonText("Main Menu")
                }
            }
            .padding(26)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color.white.opacity(0.9))
            )
            .padding(.horizontal, 26)
            .shadow(color: Color.black.opacity(0.22), radius: 22, x: 0, y: 12)
        }
    }

    /// 构建主按钮文本样式。
    private func primaryButtonText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 18, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [Color.orange, Color(red: 1.0, green: 0.48, blue: 0.28)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    /// 构建次级按钮文本样式。
    private func secondaryButtonText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(Color(red: 0.28, green: 0.36, blue: 0.52))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(red: 0.88, green: 0.94, blue: 1.0))
            )
    }
}
