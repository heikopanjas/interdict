import Foundation
import Testing

@testable import Interdict

/// Whole Claude answer streams, read and parsed as in a lookup.
struct ClaudeAnswerTests {
    static let api = ClaudeAPI(configuration: .standard)
    static let noContext = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)
    static let withContext = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: "The bond yields 4%.", sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)

    @Test func pairedSensesFollowThinkingBlocks() async throws {
        let outcome = try await Self.api.outcome(from: ClaudeFixtures.paired, query: Self.noContext)
        #expect(
            outcome
                == .senses(
                    [
                        Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage."),
                        Sense(label: "agriculture", translation: "Ernte", explanation: "Die Menge, die ein Feld hervorbringt.")
                    ], reliability: 90))
    }

    @Test func withoutContextAtMostThreeSensesAreKept() async throws {
        let senses = [ClaudeFixtures.finance, ClaudeFixtures.agriculture, ClaudeFixtures.yielding, ClaudeFixtures.traffic]
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(reliability: 40, senses: senses), thinkingFirst: false)
        guard case .senses(let kept, let reliability) = try await Self.api.outcome(from: data, query: Self.noContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.label) == ["finance", "agriculture", "giving way"])
        #expect(reliability == 40)
    }

    @Test(arguments: [(140, 100), (-5, 0), (73, 73)])
    func reliabilityStaysWithinZeroAndHundred(reported: Int, kept: Int) async throws {
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(reliability: reported, senses: [ClaudeFixtures.finance]))
        #expect(
            try await Self.api.outcome(from: data, query: Self.noContext)
                == .senses(
                    [Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: kept))
    }

    @Test func withContextOneSenseIsKept() async throws {
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture]))
        guard case .senses(let kept, _) = try await Self.api.outcome(from: data, query: Self.withContext) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.map(\.translation) == ["Rendite"])
    }

    @Test func passageSummaryBecomesTheExplanation() async throws {
        let query = ProviderQuery(
            tasks: [.translate, .define], text: "One two three four five six seven eight nine", context: nil, sourceLanguage: .automatic,
            translationLanguage: .german, explanationLanguage: .german)
        let answer = ClaudeFixtures.answer(senses: [["sense": "passage", "translation": "Der ganze Text.", "summary": "Kurz gesagt."]])
        let outcome = try await Self.api.outcome(from: ClaudeFixtures.message(answer: answer), query: query)
        #expect(outcome == .senses([Sense(label: "passage", translation: "Der ganze Text.", explanation: "Kurz gesagt.")], reliability: 90))
    }

    @Test func passagesKeepOneSense() async throws {
        let query = ProviderQuery(
            tasks: [.translate, .define], text: "One two three four five six seven eight nine", context: nil, sourceLanguage: .automatic,
            translationLanguage: .german, explanationLanguage: .german)
        let data = ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance, ClaudeFixtures.agriculture]))
        guard case .senses(let kept, _) = try await Self.api.outcome(from: data, query: query) else {
            Issue.record("Expected senses")
            return
        }
        #expect(kept.count == 1)
    }

    @Test(arguments: [ClaudeFixtures.answer(result: "no_match", senses: []), ClaudeFixtures.answer(senses: [])])
    func answersWithoutSensesAreNoMatch(answer: String) async throws {
        #expect(try await Self.api.outcome(from: ClaudeFixtures.message(answer: answer), query: Self.noContext) == .noMatch)
    }

    @Test func eventsWithoutTextOrStopReasonAreIgnored() throws {
        let events = [
            #"{"type":"ping"}"#, #"{"type":"message_delta","delta":{}}"#, #"{"type":"content_block_delta","delta":{"type":"text_delta"}}"#
        ]
        for json in events {
            #expect(try Self.api.event(from: Data(json.utf8)) == .ignored)
        }
    }

    @Test func theEndCarriesTheTokenCounts() throws {
        let usage = TokenUsage(outputTokens: 321, outputTokensDetails: TokenUsage.Details(thinkingTokens: 200, reasoningTokens: nil))
        #expect(try Self.api.event(from: APIFixtures.json(ClaudeFixtures.end("end_turn"))) == .completed(usage))
        #expect(TokenUsage.diagnosticSummary(of: usage) == "output tokens 321, thinking tokens 200")
        let bare = Data(#"{"type":"message_delta","delta":{"stop_reason":"end_turn"}}"#.utf8)
        #expect(try Self.api.event(from: bare) == .completed(nil))
        #expect(TokenUsage.diagnosticSummary(of: nil) == "output tokens unknown, thinking tokens unknown")
    }

    @Test(arguments: [
        ("overloaded_error", LookupError.temporarilyUnavailable), ("rate_limit_error", .rateLimited(retryAfter: nil)),
        ("new_error", .temporarilyUnavailable)
    ])
    func errorsInTheStreamAreMapped(type: String, error: LookupError) async {
        let start = StreamFixtures.events(ClaudeFixtures.events(answer: "{"))
        let body = start + Data("event: error\ndata: ".utf8) + ClaudeFixtures.error(type: type) + Data("\n\n".utf8)
        await #expect(throws: error) {
            try await Self.api.outcome(from: body, query: Self.noContext)
        }
    }

    @Test func answerAtTheOutputLimitIsTooLong() async {
        await #expect(throws: LookupError.answerTooLong) {
            try await Self.api.outcome(
                from: ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]), stopReason: "max_tokens"),
                query: Self.noContext)
        }
    }

    @Test func refusalIsReported() async {
        await #expect(throws: LookupError.refused) {
            try await Self.api.outcome(from: ClaudeFixtures.message(answer: "", stopReason: "refusal"), query: Self.noContext)
        }
    }

    @Test(arguments: [
        ClaudeFixtures.message(answer: "{not json"),
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(result: "maybe", senses: [])),
        Data("not a stream".utf8), Data("data: not json\n\n".utf8), StreamFixtures.events([ClaudeFixtures.end("end_turn")]),
        // Everything but the end has arrived.
        StreamFixtures.events(ClaudeFixtures.events(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]))),
        ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [ClaudeFixtures.finance]), stopReason: "pause_turn")
    ])
    func unusableResponsesAreReported(data: Data) async {
        await #expect(throws: LookupError.unusableResponse) {
            try await Self.api.outcome(from: data, query: Self.noContext)
        }
    }
}
