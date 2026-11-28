/// Claude's structured answer, as described by `AnswerSchema`.
internal struct LookupAnswer: Decodable, Sendable {
    internal struct AnswerSense: Decodable, Sendable {
        internal let sense: String
        internal let translation: String?
        internal let definition: String?
        internal let summary: String?

        /// The definition of a term or the summary of a passage, whichever the answer holds.
        internal var explanation: String? {
            return self.definition ?? self.summary
        }
    }

    internal let result: String
    internal let reliability: Int
    internal let senses: [AnswerSense]
}
