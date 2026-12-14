import MoxieCore
import SwiftUI

struct QuestionCard: View {
    let word: Word
    let step: QuizStep
    let isNew: Bool
    /// 正解したときに示す、次の復習までの日数。
    let daysUntilNextReview: Int?
    let speak: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                tag("HSK \(word.level)", fill: isRewarded ? .white : .ground, text: .mutedInk)
                tag("\(word.hanzi.count)文字", fill: isRewarded ? .white : .ground, text: .mutedInk)
                stateTag
            }
            Group {
                if step.isAnswerVisible { answer } else { prompt }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 22)
        // 影をカード全体に付けると、中の文字やタグにも影が落ちる。
        .background {
            shape.fill(isRewarded ? Color.rewardTint : .white)
                .shadow(color: (isRewarded ? Color.vermilion : Color.ink).opacity(0.14), radius: 16, y: 10)
        }
        .overlay { if isRewarded { shape.strokeBorder(Color.vermilion, lineWidth: 3) } }
        .overlay(alignment: .topTrailing) {
            if isRewarded {
                Seal().padding(.top, 40).padding(.trailing, 48)
                    .transition(.scale(scale: 2.4).combined(with: .opacity))
            }
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 28) }

    /// 朱印は自力(ヒントまで)で書けたときだけ。答えを見て書けたときにも出すと、ごほうびの価値が薄れる。
    private var isRewarded: Bool {
        switch step {
        case .finished(.recalled), .finished(.recalledWithHint): true
        default: false
        }
    }

    @ViewBuilder
    private var stateTag: some View {
        switch step {
        case .finished(.recalled), .finished(.recalledWithHint):
            if let daysUntilNextReview {
                tag(daysUntilNextReview == 1 ? "次の復習は明日" : "次の復習は\(daysUntilNextReview)日後", fill: .ink, text: .white)
            }
        case .revealed, .finished(.forgot):
            tag("答えを見た・今日もう一度出題", fill: .ground, text: .mutedInk)
        case .writing, .hinted:
            if isNew {
                tag("新しい単語", fill: .indigoAction, text: .white)
            } else {
                tag("復習", fill: .ground, text: .mutedInk)
            }
        }
    }

    private func tag(_ label: String, fill: Color, text: Color) -> some View {
        Text(label)
            .font(.rounded(14))
            .foregroundStyle(text)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(fill, in: Capsule())
    }

    @ViewBuilder
    private var prompt: some View {
        if let example = word.example {
            VStack(spacing: 10) {
                Text(word.meaning)
                    .font(.rounded(40, .heavy))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                HStack(spacing: 8) {
                    Text(example.before)
                    // 穴の幅は文字数ぶん。ヒントの拼音はこの穴の中に出す。
                    Text(step == .hinted ? word.pinyin : " ")
                        .font(.rounded(22))
                        .foregroundStyle(Color.indigoAction)
                        .padding(.horizontal, 10)
                        .frame(minWidth: CGFloat(word.hanzi.count) * 40, minHeight: 48)
                        .background(Color.ground, in: RoundedRectangle(cornerRadius: 10))
                    Text(example.after)
                }
                .font(.hanzi(32))
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                Text(example.translation)
                    .font(.rounded(18, .medium))
                    .foregroundStyle(Color.mutedInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        } else {
            promptWithoutExample
        }
    }

    private var promptWithoutExample: some View {
        VStack(spacing: 14) {
            Text(word.meaning)
                .font(.rounded(54, .heavy))
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
            if step == .hinted {
                Text(word.pinyin)
                    .font(.rounded(26))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 20)
                    .frame(height: 40)
                    .background(Color.ground, in: Capsule())
            } else {
                Text("ヒントを押すと拼音がここに出ます")
                    .font(.rounded(16, .medium))
                    .foregroundStyle(Color.mutedInk)
                    .padding(.horizontal, 20)
                    .frame(height: 40)
                    .overlay { Capsule().strokeBorder(Color.hairline, style: StrokeStyle(lineWidth: 2, dash: [6, 5])) }
            }
        }
    }

    private var answer: some View {
        HStack(spacing: 36) {
            VStack(alignment: .leading, spacing: 2) {
                Text(word.pinyin)
                    .font(.rounded(26))
                    .foregroundStyle(isRewarded ? Color.vermilion : Color.mutedInk)
                Text(word.hanzi)
                    .font(.hanzi(92))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(word.meaning)
                    .font(.rounded(30, .heavy))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if let example = word.example {
                    let filled = Text(word.hanzi).foregroundStyle(isRewarded ? Color.vermilion : Color.indigoAction)
                    Text("\(Text(example.before))\(filled)\(Text(example.after))")
                        .font(.hanzi(24))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(example.translation)
                        .font(.rounded(15, .medium))
                        .foregroundStyle(Color.mutedInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Button(action: speak) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                        .overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }
                }
                .accessibilityLabel("発音をもう一度聞く")
            }
            Spacer(minLength: 0)
        }
        // 朱印が重なる右端を空けておく。
        .padding(.trailing, isRewarded ? 190 : 0)
    }
}

private struct Seal: View {
    var body: some View {
        Text("对")
            .font(.hanzi(80))
            .foregroundStyle(Color.vermilion)
            .frame(width: 132, height: 132)
            .background(.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.vermilion, lineWidth: 7) }
            .rotationEffect(.degrees(-9))
            .background { confetti }
            .accessibilityLabel("正解")
    }

    private var confetti: some View {
        ZStack {
            Circle().fill(Color.gold).frame(width: 10, height: 10).offset(x: -96, y: -52)
            Capsule().fill(Color.vermilion).frame(width: 14, height: 6).rotationEffect(.degrees(-30)).offset(x: -108, y: 20)
            RoundedRectangle(cornerRadius: 3).fill(Color.gold).frame(width: 12, height: 12).rotationEffect(.degrees(20)).offset(x: 84, y: 84)
            Circle().fill(Color.indigoAction).frame(width: 8, height: 8).offset(x: -84, y: 82)
            Capsule().fill(Color.indigoAction).frame(width: 14, height: 6).rotationEffect(.degrees(40)).offset(x: 88, y: -72)
        }
    }
}
