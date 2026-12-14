import Testing

import MoxieCore

private let today = Day(rawValue: 1000)

private func answeredAndGoal(_ progress: DailyProgress) -> (Int, Int) {
    (progress.answered, progress.goal)
}

extension LearningProgress {
    func answering(_ count: Int, on day: Day) -> LearningProgress {
        (0..<count).reduce(self) { progress, index in
            progress.recordingAnswer(.recalled, for: "word-\(index)", on: day)
        }
    }
}

@Suite struct DailyProgressTests {
    @Test func まだ答えていない日は0問で_今の目標が示される() {
        #expect(answeredAndGoal(LearningProgress(dailyGoal: 30).dailyProgress(on: today)) == (0, 30))
    }

    @Test func 答えるたびにその日の回答数が1ずつ増える() {
        #expect(LearningProgress().answering(3, on: today).dailyProgress(on: today).answered == 3)
    }

    @Test func 同じ語を同じ日に何度答えても1回ずつ数える() {
        let progress = LearningProgress()
            .recordingAnswer(.forgot, for: "ni", on: today)
            .recordingAnswer(.recalled, for: "ni", on: today)
        #expect(progress.dailyProgress(on: today).answered == 2)
    }

    @Test func ほかの日の回答はその日の回答数に含めない() {
        let progress = LearningProgress().answering(5, on: today.advanced(by: -1))
        #expect(progress.dailyProgress(on: today).answered == 0)
    }

    @Test func 目標の回答数に届くと達成になる() {
        let progress = LearningProgress(dailyGoal: 30)
        #expect(!progress.answering(29, on: today).dailyProgress(on: today).isAchieved)
        #expect(progress.answering(30, on: today).dailyProgress(on: today).isAchieved)
    }

    @Test func 目標を超えても回答数を数え続ける() {
        let progress = LearningProgress(dailyGoal: 30).answering(31, on: today)
        #expect(answeredAndGoal(progress.dailyProgress(on: today)) == (31, 30))
    }

    @Test func 目標を変えても答え始めた日の目標と達成は変わらない() {
        var progress = LearningProgress(dailyGoal: 30).answering(30, on: today.advanced(by: -1))
        progress.dailyGoal = 50
        #expect(answeredAndGoal(progress.dailyProgress(on: today.advanced(by: -1))) == (30, 30))
        #expect(answeredAndGoal(progress.dailyProgress(on: today)) == (0, 50))
        #expect(progress.streak(asOf: today) == 1)
    }
}
