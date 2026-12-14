public enum QuizStep: Equatable, Sendable {
    case writing
    case hinted
    /// 答えを見た。正しく書けるまで終わらない。
    case revealed
    case finished(AnswerQuality)

    public enum Event: Sendable {
        case showHint
        case written
        case reveal
        /// 正解と判定されたが、実際には書けていなかったという本人の申告。
        case dispute
    }

    public var isAnswerVisible: Bool {
        switch self {
        case .writing, .hinted: false
        case .revealed, .finished: true
        }
    }

    public func applying(_ event: Event) -> QuizStep {
        switch (self, event) {
        case (.writing, .showHint): .hinted
        case (.writing, .written): .finished(.recalled)
        case (.hinted, .written): .finished(.recalledWithHint)
        case (.hinted, .reveal): .revealed
        case (.revealed, .written): .finished(.forgot)
        case (.finished, .dispute): .revealed
        default: self
        }
    }
}
