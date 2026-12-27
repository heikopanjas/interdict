/// A complete answer as the model wrote it, before parsing.
internal struct ModelAnswer: Equatable, Sendable {
    internal let text: String
    internal let usage: TokenUsage?
}
