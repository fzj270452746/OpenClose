import SwiftUI

/// 显示一局结束后的成绩、最高分、命中率和最大连击。
struct ResultView: View {
    @ObservedObject var controller: MahjongGameController

    /// 构建结果界面。
    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [GamePalette.skyTop, GamePalette.skyBottom]), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            decorativeCircles

            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Mahjong Pop Gates")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(Color(red: 0.24, green: 0.40, blue: 0.55))
                    Text("\(result.mode.symbol) \(result.mode.title)")
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.orange.opacity(0.9)))
                    Text("Final Score")
                        .font(.system(size: 32, weight: .black))
                        .foregroundColor(Color(red: 0.12, green: 0.18, blue: 0.30))
                    Text("\(result.finalScore)")
                        .font(.system(size: 66, weight: .black))
                        .foregroundColor(Color.orange)
                        .shadow(color: Color.yellow.opacity(0.45), radius: 12, x: 0, y: 5)
                }

                VStack(spacing: 12) {
                    resultRow(title: "Best Score", value: "\(result.bestScore)")
                    resultRow(title: "Accuracy", value: String(format: "%.0f%%", result.accuracy))
                    resultRow(title: "Max Combo", value: "x\(result.maxCombo)")
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color.white.opacity(0.76))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(Color.white.opacity(0.88), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.13), radius: 18, x: 0, y: 10)

                VStack(spacing: 12) {
                    Button(action: {
                        controller.startGame()
                    }) {
                        primaryButtonText("Play Again")
                    }

                    Button(action: {
                        controller.returnToMenu()
                    }) {
                        secondaryButtonText("Main Menu")
                    }
                }
            }
            .padding(.horizontal, 26)
        }
    }

    /// 返回当前结果，缺省时用控制器实时数据兜底。
    private var result: GameResult {
        controller.lastResult ?? GameResult(finalScore: controller.score, bestScore: controller.bestScore, accuracy: controller.accuracyValue(), maxCombo: controller.maxCombo, mode: controller.mode)
    }

    /// 构建背景装饰圆形。
    private var decorativeCircles: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 230, height: 230)
                .offset(x: -120, y: -250)
            Circle()
                .fill(Color.orange.opacity(0.18))
                .frame(width: 190, height: 190)
                .offset(x: 130, y: 250)
            Circle()
                .stroke(Color.white.opacity(0.38), lineWidth: 18)
                .frame(width: 310, height: 310)
                .offset(x: 100, y: -190)
        }
    }

    /// 构建单行结果数据。
    private func resultRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(red: 0.35, green: 0.40, blue: 0.50))
            Spacer()
            Text(value)
                .font(.system(size: 20, weight: .black))
                .foregroundColor(Color(red: 0.14, green: 0.22, blue: 0.34))
        }
        .padding(.horizontal, 4)
    }

    /// 构建主按钮文本样式。
    private func primaryButtonText(_ title: String) -> some View {
        Text(title)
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

    /// 构建次级按钮文本样式。
    private func secondaryButtonText(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(Color(red: 0.28, green: 0.36, blue: 0.52))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.white.opacity(0.78))
            )
    }
}
