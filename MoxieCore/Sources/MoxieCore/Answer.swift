import Foundation

/// 1 問に答えた記録。学習状態はこれを古い順に適用して作るので、一度書いたものは書き換えない。
public struct Answer: Codable, Equatable, Sendable {
    public let word: Word.ID
    public let quality: AnswerQuality
    /// 判定を押して不正解だった回数。復習の間隔には使わず、苦手な語の集計にだけ使う。
    public let failedJudgments: Int
    public let answeredAt: Date
    /// `answeredAt` から求め直さない。端末のタイムゾーンが変わると、答えたときとは別の日になる。
    public let day: Day
    /// 答えた時点の 1 日の目標。後から目標を変えても、過ぎた日の達成を変えないために残す。
    public let dailyGoal: Int

    public init(word: Word.ID, quality: AnswerQuality, failedJudgments: Int, answeredAt: Date, day: Day, dailyGoal: Int) {
        self.word = word
        self.quality = quality
        self.failedJudgments = failedJudgments
        self.answeredAt = answeredAt
        self.day = day
        self.dailyGoal = dailyGoal
    }
}

/// 回答を 1 行 1 件で並べた履歴ファイルの読み書き。
public enum AnswerLog {
    private static let newline = UInt8(ascii: "\n")

    public static func line(for answer: Answer) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(answer) + [newline]
    }

    /// 改行で終わっていない末尾は、書き込みの途中で落ちた跡として捨てる。
    /// 残したまま追記すると次の回答とつながって、その行ごと読めなくなるので、無事な長さも返して呼び出し側に切り詰めさせる。
    public static func read(_ data: Data) throws -> (answers: [Answer], intactByteCount: Int) {
        guard let lastNewline = data.lastIndex(of: newline) else { return ([], 0) }
        let intact = data[data.startIndex...lastNewline]
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let answers = try intact.split(separator: newline).map { try decoder.decode(Answer.self, from: $0) }
        return (answers, intact.count)
    }
}

extension Sequence<Answer> {
    /// その日に答えを見て終えた語を、最初にそうなった順に重複なく返す。
    public func wordsMissed(on day: Day) -> [Word.ID] {
        var seen = Set<Word.ID>()
        return filter { $0.day == day && $0.quality == .forgot }
            .map(\.word)
            .filter { seen.insert($0).inserted }
    }
}
