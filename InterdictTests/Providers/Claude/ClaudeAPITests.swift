import Foundation
import Testing

@testable import Interdict

struct ClaudeAPITests {
    let api = ClaudeAPI(configuration: .standard)

    @Test func apiDefaultsToHaiku() {
        #expect(self.api.providerID == .claude)
        #expect(self.api.defaultModel == "claude-haiku-5-5")
        #expect(self.api.maximumTextLength == 12_000)
        #expect(self.api.keyProblem(for: "sk-ant-oat01-token") == .subscriptionTokenNotSupported)
        #expect(self.api.keyProblem(for: "sk-ant-api03-key") == nil)
        #expect(self.api.error(status: 402, body: Data(), retryAfter: nil) == .usageLimitReached)
    }

    static func model(_ id: String, structuredOutputs: Bool?, lowEffort: Bool?) -> [String: Any] {
        var capabilities: [String: Any] = [:]
        if let structuredOutputs = structuredOutputs {
            capabilities["structured_outputs"] = ["supported": structuredOutputs]
        }
        if let lowEffort = lowEffort {
            capabilities["effort"] = [
                "supported": lowEffort, "low": ["supported": lowEffort], "medium": ["supported": false], "high": ["supported": true]
            ]
        }
        return ["id": id, "display_name": id.uppercased(), "type": "model", "capabilities": capabilities]
    }

    @Test func modelListKeepsModelsWithStructuredOutputsAndLowEffort() throws {
        let data = APIFixtures.json([
            "data": [
                Self.model("claude-opus-5-5", structuredOutputs: true, lowEffort: true),
                Self.model("claude-haiku-4-5", structuredOutputs: true, lowEffort: false),
                Self.model("claude-3-haiku", structuredOutputs: false, lowEffort: nil),
                Self.model("claude-old", structuredOutputs: nil, lowEffort: true),
                ["id": "claude-bare", "display_name": "Bare", "type": "model"]
            ],
            "has_more": false
        ])
        #expect(
            try self.api.models(from: data)
                == [
                    ModelInfo(
                        id: "claude-opus-5-5", name: "CLAUDE-OPUS-5-5", effort: EffortSupport(levels: [.low, .high], recommended: .low))
                ])
        #expect(throws: LookupError.unusableResponse) {
            try self.api.models(from: Data())
        }
    }
}
