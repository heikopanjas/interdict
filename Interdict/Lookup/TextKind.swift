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
        self = (Self.wordCount(of: text) > Self.maximumTermWords) ? .passage : .term
    }

    /// Words as the system's word segmentation finds them, so Chinese and Japanese, written without spaces, count words too.
    internal static func wordCount(of text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, _, _, _ in
            count += 1
        }
        return count
    }
}
