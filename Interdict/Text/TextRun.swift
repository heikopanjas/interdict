import AppKit

/// A piece of text with its attributes, used to build paragraphs.
internal struct TextRun {
    internal let text: String
    internal let attributes: [NSAttributedString.Key: Any]
}
