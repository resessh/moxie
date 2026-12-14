import Foundation
import Testing

import MoxieCore

@Suite struct AnswerLogTests {
    private let today = Day(rawValue: 1000)

    private func answer(_ word: Word.ID, _ quality: AnswerQuality = .recalled, failedJudgments: Int = 0, dailyGoal: Int = 30) -> Answer {
        Answer(
            word: word, quality: quality, failedJudgments: failedJudgments,
            answeredAt: Date(timeIntervalSince1970: 1_800_000_000), day: today, dailyGoal: dailyGoal
        )
    }

    @Test func 履歴を古い順に適用すると_今の学習状態になる() {
        let answers = [answer("wo", .forgot), answer("ni", .recalledWithHint)]
        let replayed = answers.reduce(LearningProgress(dailyGoal: 30)) { $0.recording($1) }
        let expected = LearningProgress(dailyGoal: 30)
            .recordingAnswer(.forgot, for: "wo", on: today)
            .recordingAnswer(.recalledWithHint, for: "ni", on: today)
        #expect(replayed == expected)
    }

    @Test func その日の目標は_その日最初の回答に残した目標数で決まる() {
        let progress = LearningProgress(dailyGoal: 30)
            .recording(answer("wo", dailyGoal: 10))
            .recording(answer("ni", dailyGoal: 50))
        #expect(progress.dailyProgress(on: today).answered == 2)
        #expect(progress.dailyProgress(on: today).goal == 10)
        #expect(progress.dailyGoal == 50)
    }

    @Test func 書き取り練習の対象は_その日に答えを見て終えた語で_最初に間違えた順に1回ずつ() {
        let yesterday = Answer(
            word: "ta", quality: .forgot, failedJudgments: 0,
            answeredAt: Date(timeIntervalSince1970: 0), day: today.advanced(by: -1), dailyGoal: 30
        )
        let answers = [
            yesterday,
            answer("wo", .forgot), answer("ni", .recalled), answer("hao", .recalledWithHint, failedJudgments: 2),
            answer("men", .forgot), answer("wo", .forgot), answer("men", .recalled),
        ]
        #expect(answers.wordsMissed(on: today) == ["wo", "men"])
    }

    @Test func 書いた履歴を読み戻すと_同じ回答が同じ順で戻る() throws {
        let answers = [answer("wo", .forgot, failedJudgments: 3), answer("ni", .recalledWithHint), answer("wo")]
        let data = try answers.reduce(Data()) { try $0 + AnswerLog.line(for: $1) }
        let read = try AnswerLog.read(data)
        #expect(read.answers == answers)
        #expect(read.intactByteCount == data.count)
    }

    // 保存済みの履歴は書き換えないので、行の形を変えると過去の記録が読めなくなる。
    @Test func 保存済みの行の形を読める() throws {
        let line = #"{"answeredAt":"2027-01-15T08:00:00Z","dailyGoal":30,"day":1000,"failedJudgments":2,"quality":"recalledWithHint","word":"hsk1-001"}"# + "\n"
        let expected = Answer(
            word: "hsk1-001", quality: .recalledWithHint, failedJudgments: 2,
            answeredAt: Date(timeIntervalSince1970: 1_800_000_000), day: today, dailyGoal: 30
        )
        #expect(try AnswerLog.read(Data(line.utf8)).answers == [expected])
        #expect(try AnswerLog.line(for: expected) == Data(line.utf8))
    }

    @Test func 書き込みの途中で途切れた末尾は捨て_無事な長さを返す() throws {
        let intact = try AnswerLog.line(for: answer("wo")) + AnswerLog.line(for: answer("ni"))
        let torn = try intact + AnswerLog.line(for: answer("ta")).dropLast(10)
        let read = try AnswerLog.read(torn)
        #expect(read.answers == [answer("wo"), answer("ni")])
        #expect(read.intactByteCount == intact.count)
    }

    @Test func 最初の1件が途切れていれば_0件で無事な長さも0() throws {
        let read = try AnswerLog.read(AnswerLog.line(for: answer("wo")).dropLast(1))
        #expect(read.answers.isEmpty)
        #expect(read.intactByteCount == 0)
    }

    @Test func 空の履歴は0件() throws {
        #expect(try AnswerLog.read(Data()).answers.isEmpty)
    }

    @Test func 書き終えた行が読めなければ_黙って飛ばさず失敗する() throws {
        let data = try AnswerLog.line(for: answer("wo")) + Data("{\"word\":\"ni\"}\n".utf8) + AnswerLog.line(for: answer("ta"))
        #expect(throws: (any Error).self) { try AnswerLog.read(data) }
    }
}
