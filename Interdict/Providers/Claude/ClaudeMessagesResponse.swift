/// The parts of a Messages API response that Interdict reads.
internal struct ClaudeMessagesResponse: Decodable, Sendable {
    internal struct ContentBlock: Decodable, Sendable {
        internal let type: String
        internal let text: String?
    }

    internal struct Usage: Decodable, Sendable {
        internal let outputTokens: Int
    }

    internal let content: [ContentBlock]
    internal let stopReason: String?
    internal let usage: Usage?

    /// The stop reason and output token count, for diagnostics. It never contains the content.
    internal var diagnosticSummary: String {
        var stopReason = "none"
        if let reason = self.stopReason {
            stopReason = reason
        }
        var outputTokens = "unknown"
        if let usage = self.usage {
            outputTokens = String(usage.outputTokens)
        }
        return "stop reason \(stopReason), output tokens \(outputTokens)"
    }
}
