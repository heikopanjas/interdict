import Foundation
import Testing

@testable import Interdict

struct MistralAPITests {
    let api = MistralAPI(configuration: .standard)
    let query = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .english, translationLanguage: .german,
        explanationLanguage: .german)

    @Test func apiNeedsAChosenModel() {
        #expect(self.api.providerID == .mistral)
        #expect(self.api.defaultModel == "")
        #expect(self.api.maximumTextLength == 12_000)
        #expect(self.api.keyProblem(for: "key") == nil)
    }

    @Test func requestAsksChatCompletionsForStructuredOutput() throws {
        let request = try self.api.lookupRequest(for: self.query, model: "mistral-test", apiKey: "key")
        #expect(request.url?.absoluteString == "https://api.mistral.ai/v1/chat/completions")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "authorization") == "Bearer key")
        #expect(request.timeoutInterval == 120)
        let body = request.jsonBody
        #expect(body["model"] as? String == "mistral-test")
        #expect(body["max_tokens"] as? Int == 16_384)
        let messages = try #require(body["messages"] as? [[String: Any]])
        #expect(messages.map { $0["role"] as? String } == ["system", "user"])
        #expect(messages.first?["content"] as? String == LookupPrompt.system)
        #expect(messages.last?["content"] as? String == (try LookupMessage.content(for: self.query)))
        let format = try #require(body["response_format"] as? [String: Any])
        #expect(format["type"] as? String == "json_schema")
        let schema = try #require(format["json_schema"] as? [String: Any])
        #expect(schema["name"] as? String == "lookup")
        #expect(schema["strict"] as? Bool == true)
        #expect(schema["schema"] is [String: Any])
    }

    @Test func finishedAnswerIsParsed() throws {
        let outcome = try self.api.outcome(from: APIFixtures.mistral(finishReason: "stop"), query: self.query)
        #expect(
            outcome == .senses([Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: 90))
    }

    @Test func chunkedAnswerSkipsThinking() throws {
        let data = APIFixtures.mistral(finishReason: "stop", content: APIFixtures.mistralChunks)
        let outcome = try self.api.outcome(from: data, query: self.query)
        #expect(
            outcome == .senses([Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: 90))
    }

    @Test func textChunksAreJoined() throws {
        let half = APIFixtures.answer.count / 2
        let chunks: [[String: Any]] = [
            ["type": "text", "text": String(APIFixtures.answer.prefix(half))],
            ["type": "text", "text": String(APIFixtures.answer.dropFirst(half))]
        ]
        let outcome = try self.api.outcome(from: APIFixtures.mistral(finishReason: "stop", content: chunks), query: self.query)
        #expect(
            outcome == .senses([Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Geldanlage.")], reliability: 90))
    }

    @Test(arguments: ["length", "model_length"])
    func answerAtTheOutputLimitIsTooLong(reason: String) {
        #expect(throws: LookupError.answerTooLong) {
            try self.api.outcome(from: APIFixtures.mistral(finishReason: reason), query: self.query)
        }
    }

    static let unusable: [Data] = [
        Data("not json".utf8),
        APIFixtures.json(["choices": []]),
        APIFixtures.mistral(finishReason: nil),
        APIFixtures.mistral(finishReason: "error"),
        APIFixtures.mistral(finishReason: "stop", content: nil),
        APIFixtures.mistral(finishReason: "stop", content: [["type": "thinking", "thinking": []]]),
        APIFixtures.mistral(finishReason: "stop", content: 42)
    ]

    @Test(arguments: Self.unusable)
    func unusableResponsesAreReported(data: Data) {
        #expect(throws: LookupError.unusableResponse) {
            try self.api.outcome(from: data, query: self.query)
        }
    }

    @Test func errorsFollowTheStatus() {
        #expect(self.api.error(status: 401, body: Data(), retryAfter: nil) == .rejectedAPIKey)
    }

    @Test func modelsRequestUsesTheKey() throws {
        let request = try self.api.modelsRequest(apiKey: "key")
        #expect(request.url?.absoluteString == "https://api.mistral.ai/v1/models")
        #expect(request.value(forHTTPHeaderField: "authorization") == "Bearer key")
    }

    static func model(
        _ id: String, aliases: [String] = [], chat: Bool = true, extra: [String: Bool] = [:], deprecation: String? = nil
    ) -> [String: Any] {
        var capabilities: [String: Any] = ["completion_chat": chat]
        capabilities.merge(extra) { $1 }
        var model: [String: Any] = ["id": id, "aliases": aliases, "capabilities": capabilities]
        if let deprecation = deprecation {
            model["deprecation"] = deprecation
        }
        return model
    }

    @Test func modelListKeepsOneCurrentChatModelPerAliasGroup() throws {
        let data = APIFixtures.json([
            "object": "list",
            "data": [
                Self.model("mistral-small-2603", aliases: ["mistral-small-latest"]),
                Self.model("mistral-small-latest", aliases: ["mistral-small-2603"]),
                Self.model("mistral-large-2512", aliases: ["mistral-large-latest"]),
                Self.model("mistral-large-latest", aliases: ["mistral-large-2512"]),
                Self.model("codestral-embed", chat: false),
                Self.model("mistral-ocr-latest", extra: ["ocr": true]),
                Self.model("mistral-moderation-latest", extra: ["moderation": true]),
                Self.model("classifier", extra: ["classification": true]),
                Self.model("mistral-old", deprecation: "2026-01-01T00:00:00Z"),
                ["id": "open-mistral-nemo", "capabilities": ["completion_chat": true]]
            ]
        ])
        let models = try self.api.models(from: data)
        #expect(models.map(\.id) == ["mistral-large-latest", "mistral-small-latest", "open-mistral-nemo"])
        #expect(models.map(\.name) == models.map(\.id))
        #expect(throws: LookupError.unusableResponse) {
            try self.api.models(from: Data())
        }
    }
}
