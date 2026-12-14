public struct DailyProgress: Equatable, Sendable {
    public let answered: Int
    public let goal: Int

    public var isAchieved: Bool { answered >= goal }
}

public struct LearningProgress: Equatable, Sendable {
    public var dailyGoal: Int
    private var cards: [Word.ID: Card] = [:]
    private var days: [Day: DailyProgress] = [:]

    public init(dailyGoal: Int = 30) {
        self.dailyGoal = dailyGoal
    }

    public func recordingAnswer(_ quality: AnswerQuality, for word: Word.ID, on day: Day) -> LearningProgress {
        var next = self
        next.cards[word] = Card(answering: quality, on: day, after: cards[word])
        let progress = dailyProgress(on: day)
        next.days[day] = DailyProgress(answered: progress.answered + 1, goal: progress.goal)
        return next
    }

    public func recording(_ answer: Answer) -> LearningProgress {
        var next = self
        next.dailyGoal = answer.dailyGoal
        return next.recordingAnswer(answer.quality, for: answer.word, on: answer.day)
    }

    public func nextWord(on day: Day, in deck: [Word], after previous: Word.ID?) -> Word? {
        let reviews = deck.enumerated()
            .compactMap { index, word in
                cards[word.id].flatMap { $0.due <= day ? (word: word, due: $0.due, index: index) : nil }
            }
            .sorted { ($0.due, $0.index) < ($1.due, $1.index) }
            .map(\.word)
        let newWords = deck.lazy.filter { cards[$0.id] == nil }
        // 忘れた語をすぐ出し直すと、見たばかりの答えを写すだけになる。
        return reviews.first { $0.id != previous }
            ?? newWords.first { $0.id != previous }
            ?? reviews.first
            ?? newWords.first
    }

    public func isNew(_ word: Word.ID) -> Bool {
        cards[word] == nil
    }

    public func daysUntilNextReview(afterAnswering quality: AnswerQuality, for word: Word.ID, on day: Day) -> Int {
        Card(answering: quality, on: day, after: cards[word]).interval
    }

    public func dailyProgress(on day: Day) -> DailyProgress {
        days[day] ?? DailyProgress(answered: 0, goal: dailyGoal)
    }

    public func streak(asOf today: Day) -> Int {
        // 今日はまだ達成でき、昨日は今日のうちに取り戻せる。決着していないこの 2 日は、欠けていても途切れとしない。
        let undecided = today.advanced(by: -1)...today
        var count = 0
        var day = today
        while isAttended(day) || undecided.contains(day) {
            if isAttended(day) { count += 1 }
            day = day.advanced(by: -1)
        }
        return count
    }

    public func answersToRescueYesterday(on today: Day) -> Int? {
        let yesterday = today.advanced(by: -1)
        guard !isAttended(yesterday), isAttended(yesterday.advanced(by: -1)) else { return nil }
        let progress = dailyProgress(on: today)
        return progress.goal * 2 - progress.answered
    }

    private func isAttended(_ day: Day) -> Bool {
        let nextDay = dailyProgress(on: day.advanced(by: 1))
        return dailyProgress(on: day).isAchieved || nextDay.answered >= nextDay.goal * 2
    }
}
