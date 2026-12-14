import Testing

import MoxieCore

private let deck = [
    Word(id: "ni", hanzi: "你", pinyin: "nǐ", meaning: "あなた", level: 1),
    Word(id: "wo", hanzi: "我", pinyin: "wǒ", meaning: "私", level: 1),
    Word(id: "xiexie", hanzi: "谢谢", pinyin: "xièxie", meaning: "ありがとう", level: 1),
]
private let (ni, wo, xiexie) = (deck[0], deck[1], deck[2])
private let today = Day(rawValue: 1000)

@Suite struct NextWordTests {
    @Test func 復習する語がなければデッキの順に新しい語を出題する() {
        let progress = LearningProgress()
        #expect(progress.nextWord(on: today, in: deck, after: nil) == ni)
        let answered = progress.recordingAnswer(.recalled, for: ni.id, on: today)
        #expect(answered.nextWord(on: today, in: deck, after: ni.id) == wo)
    }

    @Test func 復習の期限が来た語を新しい語より先に出題する() {
        let progress = LearningProgress().recordingAnswer(.recalled, for: wo.id, on: today.advanced(by: -1))
        #expect(progress.nextWord(on: today, in: deck, after: nil) == wo)
    }

    @Test func 期限を過ぎてから長い語ほど先に出題する() {
        let progress = LearningProgress()
            .recordingAnswer(.recalled, for: xiexie.id, on: today.advanced(by: -5))
            .recordingAnswer(.recalled, for: ni.id, on: today.advanced(by: -2))
        #expect(progress.nextWord(on: today, in: deck, after: nil) == xiexie)
    }

    @Test func 忘れた語は_ほかに出題できる語があれば直後には出題しない() {
        let progress = LearningProgress().recordingAnswer(.forgot, for: ni.id, on: today)
        #expect(progress.nextWord(on: today, in: deck, after: ni.id) == wo)
    }

    @Test func 忘れた語は_1問挟めば新しい語より先にもう一度出題する() {
        let progress = LearningProgress()
            .recordingAnswer(.forgot, for: ni.id, on: today)
            .recordingAnswer(.recalled, for: wo.id, on: today)
        #expect(progress.nextWord(on: today, in: deck, after: wo.id) == ni)
    }

    @Test func 忘れた語しか残っていなければ直後でも出題する() {
        let progress = LearningProgress().recordingAnswer(.forgot, for: ni.id, on: today)
        #expect(progress.nextWord(on: today, in: [ni], after: ni.id) == ni)
    }

    @Test func 期限の来た語も新しい語もなければ何も出題しない() {
        let progress = LearningProgress().recordingAnswer(.recalled, for: ni.id, on: today)
        #expect(progress.nextWord(on: today, in: [ni], after: ni.id) == nil)
    }
}
