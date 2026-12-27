/// The parts of a Messages API stream event that Interdict reads. Which of them are present depends on the type.
internal struct ClaudeStreamEvent: Decodable, Sendable {
    internal struct Delta: Decodable, Sendable {
        internal let type: String?
        internal let text: String?
        internal let stopReason: String?
    }

    internal let type: String
    internal let delta: Delta?
    internal let usage: TokenUsage?
}
