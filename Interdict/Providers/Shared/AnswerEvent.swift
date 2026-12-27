/// What one event of a vendor's answer stream means for the answer. Failures are thrown instead.
internal enum AnswerEvent: Equatable, Sendable {
    /// The next piece of the answer text.
    case text(String)
    /// The answer is complete.
    case completed(TokenUsage?)
    /// Anything else, such as reasoning, keep-alive events, and kinds of events added later.
    case ignored
}
