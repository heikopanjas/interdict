import Foundation
import Testing

@testable import Interdict

struct ClaudeResponseParserTests {
    static let noContext = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)
    static let withContext = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: "The bond yields 4%.", sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)

    @Test func pairedSensesFollowThinkingBlocks() throws {
        let outcome = try ClaudeResponseParser.outcome(from: ClaudeFixtures.paired, query: Self.noContext)
        #expect(
            outcome
                == .senses(
                    [
                        Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage."),
                        Sense(label: "agriculture", translation: "Ernte", explanation: "Die Menge, die ein Feld hervorbringt.")
                    ], uncertain: false))
    }

    @Test func withoutContextAtMostThreeSensesAreKept() throws {
        let senses = [ClaudeFixtures.finance, ClaudeFixtures.agriculture, ClaudeFixtures.yielding, ClaudeFixtures.traffic]
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(uncertain: true, senses: senses), thinkingFirst: false)
        guard case .senses(let kept, let uncertain) = try ClaudeResponseParser.outcome(from: data, query: Self.noContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.label) == ["finance", "agriculture", "giving way"])
        #expect(uncertain == true)
    }

    @Test func withContextOneSenseIsKept() throws {
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture]))
        guard case .senses(let kept, _) = try ClaudeResponseParser.outcome(from: data, query: Self.withContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.translation) == ["Rendite"])
    }

    @Test(arguments: [ClaudeFixtures.answer(result: "no_match", senses: []), ClaudeFixtures.answer(senses: [])])
    func answersWithoutSensesAreNoMatch(answer: String) throws {
        #expect(try ClaudeResponseParser.outcome(from: ClaudeFixtures.message(answer: answer), query: Self.noContext) == .noMatch)
    }

    @Test func refusalIsReported() {
        #expect(throws: LookupError.refused) {
            try ClaudeResponseParser.outcome(from: ClaudeFixtures.message(answer: "", stopReason: "refusal"), query: Self.noContext)
        }
    }

    @Test(arguments: [
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]), stopReason: "max_tokens"),
        ClaudeFixtures.message(answer: "{not json"),
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(result: "maybe", senses: [])),
        Data("not a response".utf8),
        Data(#"{"content":[{"type":"thinking"}],"stop_reason":"end_turn"}"#.utf8)
    ])
    func unusableResponsesAreReported(data: Data) {
        #expect(throws: LookupError.unusableResponse) {
            try ClaudeResponseParser.outcome(from: data, query: Self.noContext)
        }
    }
}
