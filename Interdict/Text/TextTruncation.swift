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
        // Whitespace collapses to single spaces. The cut falls after a whole word, found by the system's word segmentation, so text
        // written without spaces, such as Chinese or Japanese, is cut between words too. Text without words is cut between characters.
        let flat = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).joined(separator: " ")
        let wordEnds = Self.wordEnds(in: flat)
        let ends = (wordEnds.isEmpty == true) ? Array(flat.indices.dropFirst()) + [flat.endIndex] : wordEnds
        var low = 1
        var high = ends.count
        var best = 1
        while low <= high {
            let middle = (low + high) / 2
            if Self.height(of: Self.prefix(of: flat, to: ends[middle - 1]), font: font, width: width) <= limit {
                best = middle
                low = middle + 1
            }
            else {
                high = middle - 1
            }
        }
        return Self.prefix(of: flat, to: ends[best - 1])
    }

    private static func wordEnds(in text: String) -> [String.Index] {
        var ends: [String.Index] = []
        text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, range, _, _ in
            ends.append(range.upperBound)
        }
        return ends
    }

    private static func prefix(of text: String, to end: String.Index) -> String {
        return String(text[..<end]) + Self.ellipsis
    }

    private static func height(of text: String, font: NSFont, width: CGFloat) -> CGFloat {
        let bounds = NSAttributedString(string: text, attributes: [.font: font]).boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return ceil(bounds.height)
    }
}
