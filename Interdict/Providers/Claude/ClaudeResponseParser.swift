import Foundation

/// Turns a successful Messages API response into a lookup outcome.
internal enum ClaudeResponseParser {
    /// Senses kept for a term without context. With context, and for a passage, Claude returns one sense.
    internal static let maximumSenses = 3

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
        DiagnosticLog.claude.notice("Claude response: \(response.diagnosticSummary, privacy: .public)")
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
        let answer: ClaudeLookupAnswer
        do {
            answer = try decoder.decode(ClaudeLookupAnswer.self, from: Data(text.utf8))
        }
        catch {
            throw LookupError.unusableResponse
        }
        return try Self.outcome(of: answer, singleSense: query.context != nil || query.textKind == .passage)
    }

    internal static func outcome(of answer: ClaudeLookupAnswer, singleSense: Bool) throws(LookupError) -> ProviderOutcome {
        if answer.result == "no_match" {
            return .noMatch
        }
        guard answer.result == "found" else {
            throw LookupError.unusableResponse
        }
        let limit = (singleSense == true) ? 1 : Self.maximumSenses
        var senses: [Sense] = []
        for answerSense in answer.senses.prefix(limit) {
            senses.append(Sense(label: answerSense.sense, translation: answerSense.translation, explanation: answerSense.explanation))
        }
        if senses.isEmpty == true {
            return .noMatch
        }
        return .senses(senses, uncertain: answer.uncertain)
    }
}
