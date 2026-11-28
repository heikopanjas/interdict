/// Claude's structured answer, as described by `ClaudeSchema`.
internal struct ClaudeLookupAnswer: Decodable, Sendable {
    internal struct AnswerSense: Decodable, Sendable {
        internal let sense: String
        internal let translation: String?
        internal let explanation: String?
    }

    internal let result: String
    internal let uncertain: Bool
    internal let senses: [AnswerSense]
}
