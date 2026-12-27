/// The parts of a Responses API answer that Interdict reads.
internal struct OpenAIResponse: Decodable, Sendable {
    internal struct IncompleteDetails: Decodable, Sendable {
        internal let reason: String?
    }

    internal struct OutputItem: Decodable, Sendable {
        internal let type: String
        internal let content: [Content]?
    }

    internal struct Content: Decodable, Sendable {
        internal let type: String
        internal let text: String?
        internal let refusal: String?
    }

    internal let status: String?
    internal let incompleteDetails: IncompleteDetails?
    internal let output: [OutputItem]
    internal let usage: TokenUsage?

    /// The status and token counts, for diagnostics. It never contains the content.
    internal var diagnosticSummary: String {
        return "status \(self.status ?? "none"), \(TokenUsage.diagnosticSummary(of: self.usage))"
    }
}
