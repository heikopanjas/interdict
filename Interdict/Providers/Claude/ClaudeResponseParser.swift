import Foundation

/// Turns a successful Messages API response into a lookup outcome.
internal enum ClaudeResponseParser {
    internal static func outcome(from data: Data, query: ProviderQuery) throws(LookupError) -> ProviderOutcome {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response: ClaudeMessagesResponse
        do {
            response = try decoder.decode(ClaudeMessagesResponse.self, from: data)
        }
        catch {
            throw LookupError.unusableResponse
        }
        DiagnosticLog.providers.notice("Claude response: \(response.diagnosticSummary, privacy: .public)")
        if response.stopReason == "refusal" {
            throw LookupError.refused
        }
        if response.stopReason == "max_tokens" {
            throw LookupError.answerTooLong
        }
        guard response.stopReason == "end_turn" else {
            throw LookupError.unusableResponse
        }
        // A response can start with thinking blocks, so the answer is the first text block, wherever it is.
        guard let text = response.content.first(where: { $0.type == "text" })?.text else {
            throw LookupError.unusableResponse
        }
        return try AnswerParser.outcome(fromAnswerText: text, query: query)
    }
}
