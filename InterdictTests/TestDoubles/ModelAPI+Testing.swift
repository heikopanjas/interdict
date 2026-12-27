import Foundation

@testable import Interdict

extension ModelAPI {
    /// Reads a scripted answer stream the way a lookup does.
    func outcome(from body: Data, query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        let http = HTTPClientStub(replies: [.response(body, status: 200, headers: [:])])
        let request = try self.lookupRequest(for: query, model: "test", apiKey: "key")
        let answer = try await AnswerReader(api: self, http: http).answer(to: request) { _ in }
        return try AnswerParser.outcome(fromAnswerText: answer.text, query: query)
    }
}
