import Testing

import MoxieCore

@Suite struct QuizStepTests {
    @Test func ヒントを見ずに書けたら_思い出せたことになる() {
        #expect(QuizStep.writing.applying(.written) == .finished(.recalled))
    }

    @Test func ヒントを見てから書けたら_ヒントありで思い出せたことになる() {
        #expect(QuizStep.writing.applying(.showHint).applying(.written) == .finished(.recalledWithHint))
    }

    @Test func ヒントを見る前には答えを見られない() {
        #expect(QuizStep.writing.applying(.reveal) == .writing)
    }

    @Test func 答えを見ただけでは終わらない() {
        #expect(QuizStep.writing.applying(.showHint).applying(.reveal) == .revealed)
    }

    @Test func 答えを見てから書けたら_忘れたことになる() {
        #expect(QuizStep.revealed.applying(.written) == .finished(.forgot))
    }

    @Test(arguments: [AnswerQuality.recalled, .recalledWithHint, .forgot])
    func 正解の判定に本人が異議を出すと_答えを見た状態に戻る(quality: AnswerQuality) {
        #expect(QuizStep.finished(quality).applying(.dispute) == .revealed)
    }

    @Test func 異議を出した後に書けても_忘れたことになる() {
        let step = QuizStep.writing.applying(.written).applying(.dispute).applying(.written)
        #expect(step == .finished(.forgot))
    }

    @Test(arguments: [QuizStep.writing, .hinted, .revealed])
    func 正解と判定される前には異議を出せない(step: QuizStep) {
        #expect(step.applying(.dispute) == step)
    }

    @Test(arguments: [QuizStep.Event.showHint, .written, .reveal])
    func 終わった後は異議以外の操作で結果が変わらない(event: QuizStep.Event) {
        #expect(QuizStep.finished(.recalled).applying(event) == .finished(.recalled))
    }

    @Test func 答えが見えるのは_答えを見た後と終わった後だけ() {
        #expect(!QuizStep.writing.isAnswerVisible)
        #expect(!QuizStep.hinted.isAnswerVisible)
        #expect(QuizStep.revealed.isAnswerVisible)
        #expect(QuizStep.finished(.recalled).isAnswerVisible)
    }
}
