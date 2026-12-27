/// The parts of a Messages API response that Interdict reads.
internal struct ClaudeMessagesResponse: Decodable, Sendable {
    internal struct ContentBlock: Decodable, Sendable {
        internal let type: String
        internal let text: String?
    }

    internal let content: [ContentBlock]
    internal let stopReason: String?
    internal let usage: TokenUsage?

    /// The stop reason and token counts, for diagnostics. It never contains the content.
    internal var diagnosticSummary: String {
        var stopReason = "none"
        if let reason = self.stopReason {
            stopReason = reason
        }
        return "stop reason \(stopReason), \(TokenUsage.diagnosticSummary(of: self.usage))"
    }
}
