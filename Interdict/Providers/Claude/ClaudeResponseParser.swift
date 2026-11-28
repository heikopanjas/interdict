import Foundation

/// Turns a successful Messages API response into a lookup outcome.
internal enum ClaudeResponseParser {
    /// Senses kept without context. With context, Claude picks one sense.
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
        if response.stopReason == "refusal" {
            throw LookupError.refused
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
        return try Self.outcome(of: answer, hasContext: query.context != nil)
    }

    internal static func outcome(of answer: ClaudeLookupAnswer, hasContext: Bool) throws(LookupError) -> ProviderOutcome {
        if answer.result == "no_match" {
            return .noMatch
        }
        guard answer.result == "found" else {
            throw LookupError.unusableResponse
        }
        let limit = (hasContext == true) ? 1 : Self.maximumSenses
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
