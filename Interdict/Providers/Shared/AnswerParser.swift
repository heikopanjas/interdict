import Foundation

/// Turns a model's structured answer into a lookup outcome. Every model provider answers in the same JSON shape.
internal enum AnswerParser {
    /// Senses kept for a term without context. With context, and for a passage, the model returns one sense.
    internal static let maximumSenses = 3

    internal static func outcome(fromAnswerText text: String, query: ProviderQuery) throws(LookupError) -> ProviderOutcome {
        let answer: LookupAnswer
        do {
            answer = try JSONDecoder().decode(LookupAnswer.self, from: Data(text.utf8))
        }
        catch {
            throw LookupError.unusableResponse
        }
        return try Self.outcome(of: answer, singleSense: query.context != nil || query.textKind == .passage)
    }

    internal static func outcome(of answer: LookupAnswer, singleSense: Bool) throws(LookupError) -> ProviderOutcome {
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
        return .senses(senses, reliability: min(max(answer.reliability, 0), 100))
    }
}
