import Foundation
import Testing

@testable import Interdict

struct PartialAnswerTests {
    static func senses(_ text: String, maximumSenses: Int = 3) -> [Sense] {
        return PartialAnswer(text: text, maximumSenses: maximumSenses).senses
    }

    static let start = #"{"result":"found","senses":[{"sense":"finance","#

    static let cases: [(String, [Sense])] = [
        ("", []), ("{", []), (#"{"result":"fou"#, []), (#"{"result":"found","senses":["#, []),
        // Nothing to show until a translation or definition has begun.
        (Self.start, []), (Self.start + #""translation":""#, []),
        (Self.start + #""translation":"Ren"#, [Sense(label: "finance", translation: "Ren", explanation: nil)]),
        (Self.start + #""translation":"Rendite""#, [Sense(label: "finance", translation: "Rendite", explanation: nil)]),
        (Self.start + #""translation":"Rendite","#, [Sense(label: "finance", translation: "Rendite", explanation: nil)]),
        (Self.start + #""translation":"Rendite","defin"#, [Sense(label: "finance", translation: "Rendite", explanation: nil)]),
        (Self.start + #""translation":"Rendite","definition""#, [Sense(label: "finance", translation: "Rendite", explanation: nil)]),
        (Self.start + #""translation":"Rendite","definition":"#, [Sense(label: "finance", translation: "Rendite", explanation: nil)]),
        (Self.start + #""summary":"Kurz"#, [Sense(label: "finance", translation: nil, explanation: "Kurz")]),
        (#"{"result":"found","senses":[{"translation":"Rendite"},"#, [Sense(label: "", translation: "Rendite", explanation: nil)]),
        (#"{"result":"found","senses":[{"translation":"Rendite"}],"reliability":9"#, [Sense(label: "", translation: "Rendite", explanation: nil)]),
        (#"{"result":"no_match","senses":[{"translation":"Rendite"}"#, []), (#"{"result":"found","reliability":9"#, []), ("not json", [])
    ]

    @Test(arguments: Self.cases)
    func whatHasArrivedIsShown(text: String, senses: [Sense]) {
        #expect(Self.senses(text) == senses)
    }

    static let escapes: [(String, String)] = [
        (#"a\"#, "a"), (#"a\n"#, "a\n"), (#"a\""#, "a\""), (#"a\u"#, "a"), (#"a\u00"#, "a"), (#"a\u00e4"#, "aä"),
        // Half a surrogate pair waits for the other half.
        (#"a\ud83d"#, "a"), (#"a\ud83d\"#, "a"), (#"a\ud83d\ude0"#, "a"), (#"a\ud83d\ude00"#, "a😀"), (#"a\\"#, "a\\")
    ]

    @Test(arguments: Self.escapes)
    func unfinishedEscapesAreLeftOut(escaped: String, readable: String) {
        #expect(Self.senses(Self.start + #""translation":""# + escaped).first?.translation == readable)
    }

    @Test func onlyTheAllowedSensesAreShown() {
        let text = ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture])
        #expect(Self.senses(text).count == 2)
        #expect(Self.senses(text, maximumSenses: 1).map(\.label) == ["finance"])
    }

    /// An answer cut anywhere decodes, and what it shows only ever grows.
    @Test func everyCutShowsAPrefixOfTheAnswer() throws {
        let text =
            #"{"result":"found","senses":[{"sense":"a \"b\"","translation":"Zür\u00fc \ud83d\ude00 日本\n[x]{y}","definition":"d, e: f"},"#
            + #"{"sense":"c","translation":"","definition":"\\"}],"reliability":87}"#
        let whole = Self.senses(text)
        #expect(whole.count == 2)
        var shown = ""
        for end in text.indices {
            let part = String(text[..<end])
            #expect(throws: Never.self) {
                if part.isEmpty == false {
                    _ = try JSONSerialization.jsonObject(with: PartialJSON.closed(part))
                }
            }
            let first = Self.senses(part).first
            let now = (first?.translation ?? "") + (first?.explanation ?? "")
            #expect(now.unicodeScalars.starts(with: shown.unicodeScalars) == true)
            shown = now
        }
        #expect(shown == (whole.first?.translation ?? "") + (whole.first?.explanation ?? ""))
    }
}
