import AppKit

/// Shortens text to the whole words that fit in a number of lines, followed by an ellipsis.
@MainActor
internal enum TextTruncation {
    internal static let ellipsis = "…"

    /// The height of one line of text in the font.
    internal static func lineHeight(of font: NSFont) -> CGFloat {
        return Self.height(of: "X", font: font, width: .greatestFiniteMagnitude)
    }

    /// The text unchanged when it fits, otherwise the longest run of whole words that fits, ending in an ellipsis.
    /// Line breaks are joined into spaces, because the shortened text reads as one continuous line.
    internal static func truncated(_ text: String, font: NSFont, width: CGFloat, lines: Int) -> String {
        let limit = CGFloat(lines) * Self.lineHeight(of: font) + 1
        if Self.height(of: text, font: font, width: width) <= limit {
            return text
        }
        let words = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).map(String.init)
        var low = 1
        var high = words.count
        var best = 1
        while low <= high {
            let middle = (low + high) / 2
            if Self.height(of: Self.prefix(of: words, count: middle), font: font, width: width) <= limit {
                best = middle
                low = middle + 1
            }
            else {
                high = middle - 1
            }
        }
        return Self.prefix(of: words, count: best)
    }

    private static func prefix(of words: [String], count: Int) -> String {
        return words.prefix(count).joined(separator: " ") + Self.ellipsis
    }

    private static func height(of text: String, font: NSFont, width: CGFloat) -> CGFloat {
        let bounds = NSAttributedString(string: text, attributes: [.font: font]).boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return ceil(bounds.height)
    }
}
