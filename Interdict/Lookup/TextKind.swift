/// Whether the looked-up text is a term or a passage. Terms get definitions, passages get summaries.
internal enum TextKind: String, Sendable {
    /// A word, technical term, idiom, or short phrase.
    case term
    /// A sentence or longer text.
    case passage

    /// More words than this, or a line break, make a passage. Idioms such as "the ball is in your court" stay terms.
    internal static let maximumTermWords = 8

    internal init(classifying text: String) {
        if text.contains(where: \.isNewline) == true {
            self = .passage
            return
        }
        let words = text.split(whereSeparator: \.isWhitespace).count
        self = (words > Self.maximumTermWords) ? .passage : .term
    }
}
