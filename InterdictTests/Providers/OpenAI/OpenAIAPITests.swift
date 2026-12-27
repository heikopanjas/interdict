import Foundation
import Testing

@testable import Interdict

struct OpenAIAPITests {
    let api = OpenAIAPI(configuration: .standard)
    let query = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .english, translationLanguage: .german,
        explanationLanguage: .german)

    @Test func apiNeedsAChosenModel() {
        #expect(self.api.providerID == .openAI)
        #expect(self.api.defaultModel == "")
        #expect(self.api.maximumTextLength == 12_000)
        #expect(self.api.keyProblem(for: "sk-test") == nil)
    }

    @Test func requestAsksTheResponsesAPIForStructuredOutput() throws {
        let request = try self.api.lookupRequest(for: self.query, model: "gpt-test", apiKey: "sk-test")
        #expect(request.url?.absoluteString == "https://api.openai.com/v1/responses")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "authorization") == "Bearer sk-test")
        #expect(request.value(forHTTPHeaderField: "content-type") == "application/json")
        #expect(request.timeoutInterval == 120)
        let body = request.jsonBody
        #expect(body["model"] as? String == "gpt-test")
        #expect(body["instructions"] as? String == LookupPrompt.system)
        #expect(body["max_output_tokens"] as? Int == 16_384)
        #expect(body["stream"] as? Bool == true)
        #expect(body["input"] as? String == (try LookupMessage.content(for: self.query)))
        let format = try #require((body["text"] as? [String: Any])?["format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema")
        #expect(format["name"] as? String == "lookup")
        #expect(format["strict"] as? Bool == true)
        #expect(format["schema"] is [String: Any])
        #expect(body["reasoning"] == nil)
    }

    @Test func modelsThatReasonByDefaultAreAskedForLowEffort() throws {
        let body = try self.api.lookupRequest(for: self.query, model: "gpt-6-luna", apiKey: "sk-test").jsonBody
        #expect(body["reasoning"] as? [String: String] == ["effort": "low"])
    }

    @Test func chosenEffortReplacesTheRecommendedOne() throws {
        var query = self.query
        query.effort = .high
        let body = try self.api.lookupRequest(for: query, model: "gpt-6-luna", apiKey: "sk-test").jsonBody
        #expect(body["reasoning"] as? [String: String] == ["effort": "high"])
    }

    @Test func answerFollowsReasoningItems() async throws {
        let outcome = try await self.api.outcome(from: APIFixtures.openAI(end: APIFixtures.openAICompleted), query: self.query)
        #expect(
            outcome == .senses([Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: 90))
    }

    @Test func theEndCarriesTheTokenCounts() throws {
        let usage = TokenUsage(outputTokens: 90, outputTokensDetails: TokenUsage.Details(thinkingTokens: nil, reasoningTokens: 64))
        #expect(try self.api.event(from: APIFixtures.json(APIFixtures.openAICompleted)) == .completed(usage))
        #expect(usage.thinkingTokens == 64)
        #expect(try self.api.event(from: Data(#"{"type":"response.completed"}"#.utf8)) == .completed(nil))
        #expect(try self.api.event(from: Data(#"{"type":"response.output_text.delta"}"#.utf8)) == .text(""))
    }

    static let failures: [([String: any Sendable], LookupError)] = [
        (["type": "response.refusal.delta", "delta": "No."], .refused),
        (["type": "response.incomplete", "response": ["incomplete_details": ["reason": "max_output_tokens"]]], .answerTooLong),
        (["type": "response.incomplete", "response": ["incomplete_details": ["reason": "content_filter"]]], .refused),
        (["type": "response.failed", "response": ["error": ["code": "server_error"]]], .temporarilyUnavailable),
        (["type": "response.failed"], .unusableResponse),
        (["type": "error", "code": "insufficient_quota"], .usageLimitReached),
        (["type": "error", "code": "rate_limit_exceeded"], .rateLimited(retryAfter: nil)),
        // A stream that simply stops was cut off, even after a whole answer.
        (["type": "response.output_text.done"], .unusableResponse)
    ]

    @Test(arguments: Self.failures)
    func answersThatDoNotCompleteAreReported(end: [String: any Sendable], error: LookupError) async {
        await #expect(throws: error) {
            try await self.api.outcome(from: APIFixtures.openAI(end: end), query: self.query)
        }
    }

    @Test(arguments: [APIFixtures.openAI(answer: "{not json", end: APIFixtures.openAICompleted), Data("data: not json\n".utf8), Data()])
    func unusableResponsesAreReported(body: Data) async {
        await #expect(throws: LookupError.unusableResponse) {
            try await self.api.outcome(from: body, query: self.query)
        }
    }

    @Test func exhaustedQuotaIsAUsageLimit() {
        let body = APIFixtures.json(["error": ["code": "insufficient_quota", "message": "Synthetic"]])
        #expect(self.api.error(status: 429, body: body, retryAfter: nil) == .usageLimitReached)
        #expect(self.api.error(status: 429, body: Data(), retryAfter: "3") == .rateLimited(retryAfter: 3))
    }

    @Test func modelsRequestUsesTheKey() throws {
        let request = try self.api.modelsRequest(apiKey: "sk-test")
        #expect(request.url?.absoluteString == "https://api.openai.com/v1/models")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "authorization") == "Bearer sk-test")
    }

    static func model(_ id: String, created: Int) -> [String: Any] {
        return ["id": id, "created": created, "object": "model", "owned_by": "openai"]
    }

    @Test func modelListKeepsSuitableModelsNewestFirstWithoutDuplicateSnapshots() throws {
        let data = APIFixtures.json([
            "object": "list",
            "data": [
                Self.model("gpt-4.1", created: 1), Self.model("gpt-4.1-2025-04-14", created: 1), Self.model("gpt-5", created: 3),
                Self.model("o4-mini", created: 2), Self.model("gpt-5-mini-2025-08-07", created: 4), Self.model("gpt-3.5-turbo", created: 5),
                Self.model("gpt-audio", created: 6)
            ]
        ])
        let models = try self.api.models(from: data)
        #expect(models.map(\.id) == ["gpt-5-mini-2025-08-07", "gpt-5", "o4-mini", "gpt-4.1"])
        #expect(models.map(\.name) == models.map(\.id))
        #expect(models.map(\.effort.recommended) == [.low, .low, .low, nil])
        #expect(throws: LookupError.unusableResponse) {
            try self.api.models(from: Data())
        }
    }

    @Test(arguments: [
        ("gpt-5", true), ("gpt-5.2-mini", true), ("gpt-4.1-nano", true), ("gpt-4o", true), ("gpt-4o-mini", true), ("o3", true), ("o4-mini", true),
        ("gpt-12", true), ("gpt-4", false), ("gpt-4-turbo", false), ("gpt-3.5-turbo", false), ("chatgpt-4o-latest", false), ("omni", false),
        ("o1-mini", false), ("o1-preview", false), ("gpt-4o-2024-05-13", false), ("o3-pro", false), ("o3-deep-research", false),
        ("gpt-realtime", false), ("gpt-image-1", false), ("gpt-4o-mini-tts", false), ("computer-use-preview", false), ("dall-e-3", false)
    ])
    func suitableModelsAreRecognized(id: String, isSuitable: Bool) {
        #expect(OpenAIAPI.isSuitable(id) == isSuitable)
    }

    @Test func snapshotsAreHiddenOnlyWhenTheirAliasIsListed() {
        #expect(OpenAIAPI.isSnapshot("gpt-4.1-2025-04-14", of: ["gpt-4.1"]) == true)
        #expect(OpenAIAPI.isSnapshot("gpt-4.1-2025-04-14", of: ["gpt-5"]) == false)
        #expect(OpenAIAPI.isSnapshot("gpt-4.1", of: ["gpt-4.1"]) == false)
    }
}
