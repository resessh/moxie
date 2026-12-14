import Foundation
import MoxieCore
import Observation

@MainActor @Observable
final class Learning {
    let deck: [Word]
    private(set) var progress: LearningProgress
    private var answers: [Answer]
    /// 書き取り練習を済ませた語。アプリを開いている間だけ覚えていればよく、開き直せばその日の分をもう一度練習できる。
    private var practiced: Set<Word.ID> = []
    private let answersURL: URL

    private init(deck: [Word], answers: [Answer], answersURL: URL) {
        self.deck = deck
        self.answers = answers
        self.progress = answers.reduce(LearningProgress()) { $0.recording($1) }
        self.answersURL = answersURL
    }

    func wordsToPractice(on day: Day) -> [Word] {
        let missed = answers.wordsMissed(on: day).filter { !practiced.contains($0) }
        return missed.compactMap { id in deck.first { $0.id == id } }
    }

    func markPracticed(_ word: Word) {
        practiced.insert(word.id)
    }

    static func load() throws -> Learning {
        let deckURL = Bundle.main.url(forResource: "hsk1", withExtension: "json")!
        let deck = try JSONDecoder().decode([Word].self, from: Data(contentsOf: deckURL))
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        let answersURL = directory.appending(path: "answers.jsonl")
        return Learning(deck: deck, answers: try readAnswers(at: answersURL), answersURL: answersURL)
    }

    private static func readAnswers(at url: URL) throws -> [Answer] {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
        let log = try AnswerLog.read(data)
        if log.intactByteCount < data.count {
            let file = try FileHandle(forWritingTo: url)
            defer { try? file.close() }
            try file.truncate(atOffset: UInt64(log.intactByteCount))
        }
        return log.answers
    }

    func record(_ quality: AnswerQuality, failedJudgments: Int, for word: Word) throws {
        let answer = Answer(
            word: word.id, quality: quality, failedJudgments: failedJudgments,
            answeredAt: .now, day: .today, dailyGoal: progress.dailyGoal
        )
        let line = try AnswerLog.line(for: answer)
        if FileManager.default.fileExists(atPath: answersURL.path) {
            let file = try FileHandle(forWritingTo: answersURL)
            defer { try? file.close() }
            try file.seekToEnd()
            try file.write(contentsOf: line)
        } else {
            try line.write(to: answersURL)
        }
        answers.append(answer)
        progress = progress.recording(answer)
    }
}
