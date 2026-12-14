import Testing

import MoxieCore

@Suite struct WritingJudgmentTests {
    @Test func 正解が1位なら書けたとみなす() {
        #expect(WritingJudgment.isWritten("学习", candidates: ["学习", "学刁", "字习"]))
    }

    @Test func 簡体字の候補のうち正解が2位以下なら書けたとみなさない() {
        #expect(!WritingJudgment.isWritten("学", candidates: ["字", "学"]))
    }

    @Test func 繁体字の候補は飛ばして_簡体字の候補だけで判定する() {
        #expect(WritingJudgment.isWritten("学", candidates: ["學", "学", "字"]))
        #expect(!WritingJudgment.isWritten("学", candidates: ["學", "字", "学"]))
    }

    @Test func 漢字でない候補は飛ばして判定する() {
        #expect(WritingJudgment.isWritten("八", candidates: ["ハ", "/\\", "八"]))
        #expect(WritingJudgment.isWritten("工", candidates: ["エ", "I", "工"]))
    }

    @Test func 日本の字体は簡体字の候補として残り_それが1位なら書けたとみなさない() {
        #expect(!WritingJudgment.isWritten("图", candidates: ["図", "图"]))
    }

    @Test func 繁体字からの変換で書き換わる字が正解でも_書けたと判定できる() {
        #expect(WritingJudgment.isWritten("著", candidates: ["著", "着"]))
    }

    @Test func 正解が候補に無ければ書けたとみなさない() {
        #expect(!WritingJudgment.isWritten("学", candidates: ["栄", "荣"]))
    }

    @Test func 候補が空なら書けたとみなさない() {
        #expect(!WritingJudgment.isWritten("学", candidates: []))
    }

    @Test func 単語の一部だけが合っていても書けたとみなさない() {
        #expect(!WritingJudgment.isWritten("学习", candidates: ["学", "学习"]))
    }
}
