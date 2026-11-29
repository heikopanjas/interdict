import AppKit
import Testing

@testable import Interdict

@MainActor
struct TextTruncationTests {
    let font = NSFont.systemFont(ofSize: 20)
    static let passage = """
        In the temporarily occupied city of Berdiansk in the Zaporizhzhia region, the Ukrainian Defence Forces struck the permanent base \
        of the unit, part of the test centre for advanced unmanned technologies, the statement reads.

        According to available intelligence, a training base, personnel quarters and storage facilities were destroyed.
        """

    func height(_ text: String, width: CGFloat) -> CGFloat {
        let bounds = NSAttributedString(string: text, attributes: [.font: self.font]).boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return ceil(bounds.height)
    }

    @Test func textThatFitsIsUnchanged() {
        #expect(TextTruncation.truncated("yield\nbond", font: self.font, width: 400, lines: 2) == "yield\nbond")
    }

    @Test func longTextKeepsTheWholeWordsThatFit() {
        let shortened = TextTruncation.truncated(Self.passage, font: self.font, width: 400, lines: 2)
        let limit = 2 * TextTruncation.lineHeight(of: self.font) + 1
        #expect(shortened.hasSuffix("…") == true)
        let words = shortened.dropLast().split(separator: " ").map(String.init)
        let allWords = Self.passage.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).map(String.init)
        #expect(Array(allWords.prefix(words.count)) == words)
        #expect(self.height(shortened, width: 400) <= limit)
        let oneMore = allWords.prefix(words.count + 1).joined(separator: " ") + "…"
        #expect(self.height(oneMore, width: 400) > limit)
    }

    @Test func singleOverlongWordStillShowsTheWord() {
        let word = String(repeating: "Donaudampfschifffahrt", count: 6)
        #expect(TextTruncation.truncated(word + " end", font: self.font, width: 120, lines: 1) == word + "…")
    }

    @Test func textWithoutSpacesIsCutBetweenWords() {
        let chinese = String(repeating: "我们明天早上一起去公园散步然后在湖边的咖啡馆喝咖啡聊天。", count: 8)
        let shortened = TextTruncation.truncated(chinese, font: self.font, width: 200, lines: 2)
        #expect(shortened.hasSuffix("…") == true)
        #expect(chinese.hasPrefix(String(shortened.dropLast())) == true)
        #expect(shortened.count < chinese.count)
        #expect(self.height(shortened, width: 200) <= 2 * TextTruncation.lineHeight(of: self.font) + 1)
    }

    @Test func textWithoutWordsIsCutBetweenCharacters() {
        let symbols = String(repeating: "★ ", count: 200)
        let shortened = TextTruncation.truncated(symbols, font: self.font, width: 120, lines: 1)
        #expect(shortened.hasSuffix("…") == true)
        #expect(shortened.count < symbols.count)
        #expect(self.height(shortened, width: 120) <= TextTruncation.lineHeight(of: self.font) + 1)
    }

    @Test func lineHeightMatchesOneLine() {
        #expect(TextTruncation.lineHeight(of: self.font) == self.height("yield", width: 400))
    }
}
