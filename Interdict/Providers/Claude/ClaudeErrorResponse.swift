/// The error type of a Messages API error response. Its message is never read, so it cannot leak into the interface.
internal struct ClaudeErrorResponse: Decodable, Sendable {
    internal struct ErrorBody: Decodable, Sendable {
        internal let type: String
    }

    internal let error: ErrorBody
}
