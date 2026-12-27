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

    @Test(arguments: [
        ("o1", true), ("o3", true), ("o3-mini", true), ("o4-mini", true), ("o4-mini-2025-04-16", true), ("gpt-5", true), ("gpt-5-mini", true),
        ("gpt-5-nano", true), ("gpt-5-2025-08-07", true), ("gpt-5-mini-2025-08-07", true), ("gpt-5.5", true), ("gpt-5.5-2026-04-23", true),
        ("gpt-5.6-sol", true), ("gpt-6-luna", true), ("gpt-6.1-terra", true), ("gpt-6.3-astra", true), ("gpt-4o", false), ("gpt-4.1-mini", false),
        ("gpt-5-codex", false), ("gpt-5-chat-latest", false), ("gpt-6-chat-latest", false), ("gpt-5.1", false), ("gpt-5.2", false),
        ("gpt-5.2-2025-12-11", false), ("gpt-5.3-codex", false), ("gpt-5.4", false), ("gpt-5.4-mini", false), ("gpt-5.50", false),
        ("gpt-7", false), ("gpt-60", false), ("o10", false)
    ])
    func modelsThatReasonByDefaultAreRecognized(id: String, reasons: Bool) {
        #expect(OpenAIAPI.reasonsByDefault(id) == reasons)
    }

    @Test func answerFollowsReasoningItems() throws {
        let data = APIFixtures.openAI(
            status: "completed", output: [APIFixtures.openAIReasoning, APIFixtures.openAIMessage([APIFixtures.openAIText])])
        let outcome = try self.api.outcome(from: data, query: self.query)
        #expect(
            outcome == .senses([Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: 90))
    }

    @Test func diagnosticSummaryNamesStatusAndTokensOnly() throws {
        let withUsage = Data(
            #"{"status":"completed","output":[],"usage":{"output_tokens":90,"output_tokens_details":{"reasoning_tokens":64}}}"#.utf8)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        #expect(
            try decoder.decode(OpenAIResponse.self, from: withUsage).diagnosticSummary
                == "status completed, output tokens 90, thinking tokens 64")
        #expect(
            try decoder.decode(OpenAIResponse.self, from: Data(#"{"output":[]}"#.utf8)).diagnosticSummary
                == "status none, output tokens unknown, thinking tokens unknown")
    }

    @Test func refusalIsReported() {
        let data = APIFixtures.openAI(
            status: "completed", output: [APIFixtures.openAIMessage([["type": "refusal", "refusal": "No."]])])
        #expect(throws: LookupError.refused) {
            try self.api.outcome(from: data, query: self.query)
        }
    }

    @Test(arguments: [("max_output_tokens", LookupError.answerTooLong), ("content_filter", .refused)])
    func incompleteAnswersAreReported(reason: String, error: LookupError) {
        let data = APIFixtures.openAI(status: "incomplete", output: [], incompleteReason: reason)
        #expect(throws: error) {
            try self.api.outcome(from: data, query: self.query)
        }
    }

    static let unusable: [Data] = [
        Data("not json".utf8),
        APIFixtures.openAI(status: nil, output: [APIFixtures.openAIMessage([APIFixtures.openAIText])]),
        APIFixtures.openAI(status: "failed", output: []),
        APIFixtures.openAI(status: "completed", output: [["type": "message"]]),
        APIFixtures.openAI(status: "completed", output: [APIFixtures.openAIMessage([["type": "output_text"]])])
    ]

    @Test(arguments: Self.unusable)
    func unusableResponsesAreReported(data: Data) {
        #expect(throws: LookupError.unusableResponse) {
            try self.api.outcome(from: data, query: self.query)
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
