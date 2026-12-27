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
                    ], reliability: 90))
    }

    @Test func withoutContextAtMostThreeSensesAreKept() throws {
        let senses = [ClaudeFixtures.finance, ClaudeFixtures.agriculture, ClaudeFixtures.yielding, ClaudeFixtures.traffic]
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(reliability: 40, senses: senses), thinkingFirst: false)
        guard case .senses(let kept, let reliability) = try ClaudeResponseParser.outcome(from: data, query: Self.noContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.label) == ["finance", "agriculture", "giving way"])
        #expect(reliability == 40)
    }

    @Test(arguments: [(140, 100), (-5, 0), (73, 73)])
    func reliabilityStaysWithinZeroAndHundred(reported: Int, kept: Int) throws {
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(reliability: reported, senses: [ClaudeFixtures.finance]))
        #expect(
            try ClaudeResponseParser.outcome(from: data, query: Self.noContext)
                == .senses(
                    [Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: kept))
    }

    @Test func withContextOneSenseIsKept() throws {
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture]))
        guard case .senses(let kept, _) = try ClaudeResponseParser.outcome(from: data, query: Self.withContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.translation) == ["Rendite"])
    }

    @Test func passageSummaryBecomesTheExplanation() throws {
        let query = ProviderQuery(
            tasks: [.translate, .define], text: "One two three four five six seven eight nine", context: nil, sourceLanguage: .automatic,
            translationLanguage: .german, explanationLanguage: .german)
        let answer = ClaudeFixtures.answer(senses: [["sense": "passage", "translation": "Der ganze Text.", "summary": "Kurz gesagt."]])
        let outcome = try ClaudeResponseParser.outcome(from: ClaudeFixtures.message(answer: answer), query: query)
        #expect(outcome == .senses([Sense(label: "passage", translation: "Der ganze Text.", explanation: "Kurz gesagt.")], reliability: 90))
    }

    @Test func passagesKeepOneSense() throws {
        let query = ProviderQuery(
            tasks: [.translate, .define], text: "One two three four five six seven eight nine", context: nil, sourceLanguage: .automatic,
            translationLanguage: .german, explanationLanguage: .german)
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture]))
        guard case .senses(let kept, _) = try ClaudeResponseParser.outcome(from: data, query: query) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.count == 1)
    }

    @Test(arguments: [ClaudeFixtures.answer(result: "no_match", senses: []), ClaudeFixtures.answer(senses: [])])
    func answersWithoutSensesAreNoMatch(answer: String) throws {
        #expect(try ClaudeResponseParser.outcome(from: ClaudeFixtures.message(answer: answer), query: Self.noContext) == .noMatch)
    }

    @Test func diagnosticSummaryNamesStopReasonAndTokensOnly() throws {
        let withUsage = Data(
            #"{"content":[],"stop_reason":"end_turn","usage":{"output_tokens":321,"output_tokens_details":{"thinking_tokens":200}}}"#.utf8)
        let without = Data(#"{"content":[]}"#.utf8)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        #expect(
            try decoder.decode(ClaudeMessagesResponse.self, from: withUsage).diagnosticSummary
                == "stop reason end_turn, output tokens 321, thinking tokens 200")
        #expect(
            try decoder.decode(ClaudeMessagesResponse.self, from: without).diagnosticSummary
                == "stop reason none, output tokens unknown, thinking tokens unknown")
    }

    @Test func answerAtTheOutputLimitIsTooLong() {
        #expect(throws: LookupError.answerTooLong) {
            try ClaudeResponseParser.outcome(
                from: ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]), stopReason: "max_tokens"),
                query: Self.noContext)
        }
    }

    @Test func refusalIsReported() {
        #expect(throws: LookupError.refused) {
            try ClaudeResponseParser.outcome(from: ClaudeFixtures.message(answer: "", stopReason: "refusal"), query: Self.noContext)
        }
    }

    @Test(arguments: [
        ClaudeFixtures.message(answer: "{not json"),
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(result: "maybe", senses: [])),
        Data("not a response".utf8),
        Data(#"{"content":[{"type":"thinking"}],"stop_reason":"end_turn"}"#.utf8),
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]), stopReason: "pause_turn")
    ])
    func unusableResponsesAreReported(data: Data) {
        #expect(throws: LookupError.unusableResponse) {
            try ClaudeResponseParser.outcome(from: data, query: Self.noContext)
        }
    }
}
