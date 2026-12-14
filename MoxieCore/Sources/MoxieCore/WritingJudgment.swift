import Foundation

/// 手書きの認識候補から、狙った単語が書けたかを決める。
public enum WritingJudgment {
    /// 候補は確からしい順。簡体字の漢字だけでできた候補のうち、最も確からしいものが正解と一致すれば書けたとみなす。
    public static func isWritten(_ expected: String, candidates: [String]) -> Bool {
        // 正解そのものは簡体字かどうかを問わずに残す。繁体字からの変換表は「著」のように
        // 簡体字でも使う字まで書き換えることがあり、表だけで選ぶとその字は永久に不正解になる。
        candidates.first { $0 == expected || isSimplifiedHanzi($0) } == expected
    }

    private static func isSimplifiedHanzi(_ text: String) -> Bool {
        text.unicodeScalars.allSatisfy(\.properties.isIdeographic)
            && text.applyingTransform(StringTransform("Hant-Hans"), reverse: false) == text
    }
}
