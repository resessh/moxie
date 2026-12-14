import Testing

import MoxieCore

private let goal = 2

/// `answers[i]` は今日から数えて `answers.count - 1 - i` 日前の回答数。末尾が今日。
private func makeProgress(answers: [Int]) -> (progress: LearningProgress, today: Day) {
    let today = Day(rawValue: 1000)
    let first = today.advanced(by: 1 - answers.count)
    let progress = answers.enumerated().reduce(LearningProgress(dailyGoal: goal)) { progress, entry in
        progress.answering(entry.element, on: first.advanced(by: entry.offset))
    }
    return (progress, today)
}

private func streak(answers: [Int]) -> Int {
    let (progress, today) = makeProgress(answers: answers)
    return progress.streak(asOf: today)
}

private func answersToRescue(answers: [Int]) -> Int? {
    let (progress, today) = makeProgress(answers: answers)
    return progress.answersToRescueYesterday(on: today)
}

@Suite struct StreakTests {
    @Test func 記録がなければ連続日数は0() {
        #expect(streak(answers: []) == 0)
    }

    @Test func 目標を達成した日が続いた日数を数える() {
        #expect(streak(answers: [2, 3, 2]) == 3)
    }

    @Test func 今日まだ達成していなくても_昨日まで続いていれば途切れない() {
        #expect(streak(answers: [2, 2, 1]) == 2)
    }

    @Test func 目標に届かなかった日を取り戻せないまま過ぎると_そこで途切れる() {
        #expect(streak(answers: [2, 1, 2, 2]) == 2)
    }

    @Test func 休んだ翌日に目標の2倍答えると_休んだ日も続いたとみなす() {
        #expect(streak(answers: [2, 0, 4]) == 3)
    }

    @Test func 休んだ翌日の回答が目標の2倍に1問足りなければ_休んだ日は取り戻せない() {
        #expect(streak(answers: [2, 0, 3, 2]) == 2)
    }

    @Test func 二日続けて休むと_その前の日とはつながらない() {
        #expect(streak(answers: [2, 0, 0, 4]) == 2)
    }

    @Test func 昨日休んでも_今日のうちは取り戻せるので途切れていない() {
        #expect(streak(answers: [2, 2, 0, 0]) == 2)
    }

    @Test func 昨日を取り戻す前でも_今日達成した分は数える() {
        #expect(streak(answers: [2, 2, 0, 2]) == 3)
    }
}

@Suite struct RescueTests {
    @Test func 昨日休んで一昨日まで続いていれば_昨日を取り戻すまでの残り問数を示す() {
        #expect(answersToRescue(answers: [2, 0, 0]) == 4)
        #expect(answersToRescue(answers: [2, 0, 3]) == 1)
    }

    @Test func 今日目標の2倍答えたら_もう取り戻す必要はない() {
        #expect(answersToRescue(answers: [2, 0, 4]) == nil)
    }

    @Test func 昨日達成していれば取り戻す必要はない() {
        #expect(answersToRescue(answers: [2, 2, 0]) == nil)
    }

    @Test func 一昨日も休んでいれば_取り戻してもつながる日がないので示さない() {
        #expect(answersToRescue(answers: [2, 0, 0, 0]) == nil)
    }

    @Test func 記録がなければ示さない() {
        #expect(answersToRescue(answers: []) == nil)
    }
}
