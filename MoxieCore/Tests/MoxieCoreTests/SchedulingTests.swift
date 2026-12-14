import Testing

import MoxieCore

private let word = Word(id: "xuexi", hanzi: "学习", pinyin: "xuéxí", meaning: "勉強する", level: 1)

/// 1 語だけのデッキで、出題された日ごとに答えを順に記録し、答えるたびに次の出題までの日数を返す。
private func intervals(answering qualities: [AnswerQuality]) throws -> [Int] {
    var progress = LearningProgress()
    var day = Day(rawValue: 1000)
    var result: [Int] = []
    for quality in qualities {
        progress = progress.recordingAnswer(quality, for: word.id, on: day)
        let answeredDay = day
        day = try #require(
            (0...1000).lazy
                .map { answeredDay.advanced(by: $0) }
                .first { progress.nextWord(on: $0, in: [word], after: nil) == word }
        )
        result.append(day.rawValue - answeredDay.rawValue)
    }
    return result
}

@Suite struct SchedulingTests {
    @Test func 答える前に示す次の復習までの日数は_実際に次に出題されるまでの日数と一致する() throws {
        let qualities: [AnswerQuality] = [.recalled, .recalledWithHint, .recalled, .forgot, .recalled, .recalled]
        var progress = LearningProgress()
        var day = Day(rawValue: 1000)
        var shown: [Int] = []
        for quality in qualities {
            shown.append(progress.daysUntilNextReview(afterAnswering: quality, for: word.id, on: day))
            progress = progress.recordingAnswer(quality, for: word.id, on: day)
            day = day.advanced(by: shown.last!)
        }
        #expect(try shown == intervals(answering: qualities))
    }

    @Test func 一度でも答えた語は新しい単語ではなくなる() {
        let progress = LearningProgress()
        #expect(progress.isNew(word.id))
        #expect(!progress.recordingAnswer(.forgot, for: word.id, on: Day(rawValue: 1000)).isNew(word.id))
    }

    @Test func 思い出すたびに間隔が1日_3日と延び_以後は易しさ倍で延びる() throws {
        #expect(try intervals(answering: [.recalled, .recalled, .recalled, .recalled]) == [1, 3, 8, 20])
    }

    @Test func 忘れた語はその日のうちにもう一度出題される() throws {
        #expect(try intervals(answering: [.forgot]) == [0])
    }

    @Test func 覚えた語を忘れると間隔が1日からやり直しになり_以後の延びが鈍る() throws {
        #expect(
            try intervals(answering: [.recalled, .recalled, .recalled, .forgot, .recalled, .recalled, .recalled])
                == [1, 3, 8, 0, 1, 3, 7]
        )
    }

    @Test func 覚えた語を忘れるたびに易しさが0_2ずつ下がる() throws {
        let twoLapses: [AnswerQuality] = [.recalled, .forgot, .recalled, .forgot, .recalled, .recalled, .recalled, .recalled]
        // 易しさ 2.1 なら 3 × 2.1 = 6.3 → 6、6 × 2.1 = 12.6 → 13
        #expect(try intervals(answering: twoLapses).suffix(4) == [1, 3, 6, 13])
    }

    @Test func ヒントを見て思い出すと間隔は1_2倍になり_以後の延びが鈍る() throws {
        // 3 × 1.2 = 3.6 → 4、易しさ 2.35 で 4 × 2.35 = 9.4 → 9
        #expect(try intervals(answering: [.recalled, .recalled, .recalledWithHint, .recalled]) == [1, 3, 4, 9])
    }

    @Test func 何度忘れても易しさは1_3より下がらない() throws {
        let lapses = Array(repeating: [AnswerQuality.recalled, .forgot], count: 8).flatMap { $0 }
        // 易しさ 1.3 なら 3 × 1.3 = 3.9 → 4、4 × 1.3 = 5.2 → 5
        #expect(try intervals(answering: lapses + [.recalled, .recalled, .recalled, .recalled]).suffix(4) == [1, 3, 4, 5])
    }

    @Test func 初めて出た語は覚えるまで何度忘れても_以後の延びが鈍らない() throws {
        #expect(try intervals(answering: [.forgot, .forgot, .forgot, .recalled, .recalled, .recalled]) == [0, 0, 0, 1, 3, 8])
    }

    @Test func 初めて出た語をヒントを見て書けても_以後の延びが鈍らない() throws {
        #expect(try intervals(answering: [.recalledWithHint, .recalled, .recalled]) == [1, 3, 8])
    }

    @Test func 覚えた語を同じ日に何度忘れても_易しさは1回分しか下がらない() throws {
        #expect(
            try intervals(answering: [.recalled, .forgot, .forgot, .forgot, .recalled, .recalled, .recalled])
                == [1, 0, 0, 0, 1, 3, 7]
        )
    }
}
