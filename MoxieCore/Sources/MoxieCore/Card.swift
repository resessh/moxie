struct Card: Equatable, Sendable {
    // Double で持つと 2.3 × 5 が 11.4999… になり、四捨五入の結果が規則とずれる。
    let easePercent: Int
    let interval: Int
    let due: Day

    private static let initialEasePercent = 250
    private static let minimumEasePercent = 130

    init(answering quality: AnswerQuality, on day: Day, after previous: Card?) {
        let ease = previous?.easePercent ?? Self.initialEasePercent
        let interval = previous?.interval ?? 0
        // 間隔 0 は初めて出た語か、忘れて覚え直している語。初見で書けないのは当たり前なので、
        // 易しさを下げるのは一度覚えた語(間隔 1 日以上)でつまずいたときだけにする。
        let isLearned = interval > 0
        switch quality {
        case .forgot:
            easePercent = isLearned ? Self.lowered(ease, by: 20) : ease
            self.interval = 0
        case .recalledWithHint:
            easePercent = isLearned ? Self.lowered(ease, by: 15) : ease
            self.interval = max(1, Self.scaled(interval, byPercent: 120))
        case .recalled:
            easePercent = ease
            self.interval = switch interval {
            case 0: 1
            case 1: 3
            default: Self.scaled(interval, byPercent: ease)
            }
        }
        due = day.advanced(by: self.interval)
    }

    private static func lowered(_ ease: Int, by amount: Int) -> Int {
        max(minimumEasePercent, ease - amount)
    }

    private static func scaled(_ days: Int, byPercent percent: Int) -> Int {
        (days * percent + 50) / 100
    }
}
