import MoxieCore
import SwiftUI

struct DailyProgressBar: View {
    let daily: DailyProgress
    /// 正解したがまだ記録していない問題。「書けていなかった」で取り消せるので、記録済みとは色を分ける。
    var pending = 0

    var body: some View {
        HStack(spacing: 16) {
            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.hairline)
                    Capsule().fill(Color.vermilion).frame(width: width * fraction(daily.answered + pending))
                    Capsule().fill(Color.indigoAction).frame(width: width * fraction(daily.answered))
                }
            }
            .frame(height: 14)
            Text("\(daily.answered + pending) / \(daily.goal)")
                .font(.rounded(18, .heavy))
                .monospacedDigit()
                .foregroundStyle(pending > 0 ? Color.vermilion : Color.ink)
                .contentTransition(.numericText())
        }
        .animation(.snappy, value: daily.answered + pending)
    }

    /// 目標を超えても学習は続けられるので、バーは満杯で止める。
    private func fraction(_ answered: Int) -> CGFloat {
        CGFloat(min(answered, daily.goal)) / CGFloat(max(daily.goal, 1))
    }
}

struct StreakChip: View {
    let days: Int

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4).fill(Color.vermilion).frame(width: 14, height: 14).rotationEffect(.degrees(-8))
            Text("\(days)日連続").font(.rounded(15)).foregroundStyle(Color.ink)
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background(.white, in: Capsule())
    }
}
