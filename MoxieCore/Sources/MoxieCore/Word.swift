public struct Word: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let hanzi: String
    public let pinyin: String
    public let meaning: String
    public let level: Int
    /// 例文はすべての語にあるとは限らない(辞書から選んだ語など)。
    public let example: Example?

    /// 語を穴にした例文。語の前後で持つので、穴のない例文は作れない。
    public struct Example: Codable, Hashable, Sendable {
        public let before: String
        public let after: String
        public let translation: String

        public init(before: String, after: String, translation: String) {
            self.before = before
            self.after = after
            self.translation = translation
        }
    }

    public init(id: String, hanzi: String, pinyin: String, meaning: String, level: Int, example: Example? = nil) {
        self.id = id
        self.hanzi = hanzi
        self.pinyin = pinyin
        self.meaning = meaning
        self.level = level
        self.example = example
    }
}
