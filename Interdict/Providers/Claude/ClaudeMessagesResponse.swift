/// The parts of a Messages API response that Interdict reads.
internal struct ClaudeMessagesResponse: Decodable, Sendable {
    internal struct ContentBlock: Decodable, Sendable {
        internal let type: String
        internal let text: String?
    }

    internal let content: [ContentBlock]
    internal let stopReason: String?
}
