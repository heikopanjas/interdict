/// Claude's structured answer, as described by `ClaudeSchema`.
internal struct ClaudeLookupAnswer: Decodable, Sendable {
    internal struct AnswerSense: Decodable, Sendable {
        internal let sense: String
        internal let translation: String?
        internal let definition: String?
        internal let summary: String?

        /// The definition of a term or the summary of a passage, whichever the answer holds.
        internal var explanation: String? {
            if let definition = self.definition {
                return definition
            }
            return self.summary
        }
    }

    internal let result: String
    internal let uncertain: Bool
    internal let senses: [AnswerSense]
}
