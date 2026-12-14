import MoxieCore
import SwiftUI

/// 今日の目標に届いた瞬間に学習をいったん止めて見せる画面。
struct GoalAchievedView: View {
    let daily: DailyProgress
    let streak: Int
    /// 昨日の休みを取り戻すのに必要な残りの問題数。取り戻す対象がなければ nil。
    let answersToRescueYesterday: Int?
    let finish: () -> Void
    let keepGoing: () -> Void

    @State private var isStamped = false

    var body: some View {
        VStack(spacing: 28) {
            Text("好")
                .font(.hanzi(120))
                .foregroundStyle(Color.vermilion)
                .frame(width: 200, height: 200)
                .background(Color.rewardTint, in: RoundedRectangle(cornerRadius: 40))
                .overlay { RoundedRectangle(cornerRadius: 40).strokeBorder(Color.vermilion, lineWidth: 10) }
                .rotationEffect(.degrees(-9))
                .scaleEffect(isStamped ? 1 : 2.6)
                .opacity(isStamped ? 1 : 0)
                .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text("今日の目標を達成しました").font(.rounded(40, .heavy))
                Text("おつかれさまでした。\(daily.goal)問を書ききりました。").font(.rounded(20, .medium)).opacity(0.85)
            }

            HStack(spacing: 16) {
                figure("\(daily.answered)", "今日の回答")
                figure("\(streak)", "日連続")
            }

            if let answersToRescueYesterday, answersToRescueYesterday > 0 {
                Text("あと \(answersToRescueYesterday) 問答えると、昨日の休みを取り戻せます")
                    .font(.rounded(18))
                    .foregroundStyle(Color.gold)
            }

            HStack(spacing: 20) {
                Button("もう少し続ける", action: keepGoing)
                    .buttonStyle(SecondaryPadButtonStyle(kind: .plain))
                    .frame(width: 240)
                Button("今日はここまで", action: finish)
                    .buttonStyle(PrimaryPadButtonStyle())
                    .frame(width: 280, height: 72)
            }
            .padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.ink.opacity(0.96).ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.45).delay(0.25)) { isStamped = true }
        }
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.rounded(44, .heavy)).monospacedDigit()
            Text(label).font(.rounded(15)).opacity(0.8)
        }
        .frame(width: 170, height: 104)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 24))
    }
}
