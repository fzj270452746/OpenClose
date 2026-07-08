import SwiftUI

/// 展示本地保存的历史游戏记录页面。
struct RecordsView: View {
    @ObservedObject var controller: MahjongGameController

    /// 构建历史记录页面。
    var body: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [GamePalette.skyTop, GamePalette.skyBottom]), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    headerView

                    if controller.gameRecords.isEmpty {
                        emptyStateView
                    } else {
                        recordsListView
                    }

                    actionButtonsView
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
            }
        }
    }

    /// 构建页面标题区域。
    private var headerView: some View {
        VStack(spacing: 8) {
            Text("Game Records")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(Color(red: 0.12, green: 0.18, blue: 0.30))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("Track your recent rhythm runs and best combos.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color(red: 0.35, green: 0.42, blue: 0.54))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 18)
    }

    /// 构建没有记录时的空状态卡片。
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Text("No Records Yet")
                .font(.system(size: 24, weight: .black))
                .foregroundColor(Color(red: 0.18, green: 0.26, blue: 0.38))

            Text("Finish a game to save your first record.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Color(red: 0.38, green: 0.44, blue: 0.54))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(cardBackground)
        .shadow(color: Color.black.opacity(0.12), radius: 18, x: 0, y: 10)
    }

    /// 构建历史记录列表。
    private var recordsListView: some View {
        VStack(spacing: 12) {
            ForEach(controller.gameRecords) { record in
                recordRow(record)
            }
        }
    }

    /// 构建底部操作按钮。
    private var actionButtonsView: some View {
        VStack(spacing: 12) {
            Button(action: {
                controller.returnToMenu()
            }) {
                primaryButtonText("Main Menu")
            }

            if !controller.gameRecords.isEmpty {
                Button(action: {
                    controller.clearGameRecords()
                }) {
                    secondaryButtonText("Clear Records")
                }
            }
        }
    }

    /// 构建单条游戏记录行。
    private func recordRow(_ record: GameRecord) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("\(record.mode.symbol) \(record.mode.title)")
                            .font(.system(size: 11, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.orange.opacity(0.85)))
                        Text(formattedDate(record.playedAt))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Color(red: 0.38, green: 0.45, blue: 0.56))
                    }
                    Text("\(record.finalScore)")
                        .font(.system(size: 34, weight: .black))
                        .foregroundColor(Color.orange)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    metricText(title: "Accuracy", value: String(format: "%.0f%%", record.accuracy))
                    metricText(title: "Max Combo", value: "x\(record.maxCombo)")
                }
            }
        }
        .padding(18)
        .background(cardBackground)
        .shadow(color: Color.black.opacity(0.10), radius: 14, x: 0, y: 8)
    }

    /// 构建指标文案。
    private func metricText(title: String, value: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(red: 0.40, green: 0.46, blue: 0.56))
            Text(value)
                .font(.system(size: 17, weight: .black))
                .foregroundColor(Color(red: 0.14, green: 0.22, blue: 0.34))
        }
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

    /// 将记录时间格式化为英文日期。
    private func formattedDate(_ date: Date) -> String {
        Self.dateFormatter.string(from: date)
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

    /// 提供记录日期展示格式。
    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
