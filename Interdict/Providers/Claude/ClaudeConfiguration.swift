import Foundation

/// Every setting of the Claude Messages API call, in one place.
internal struct ClaudeConfiguration: Equatable, Sendable {
    internal static let standard = ClaudeConfiguration(
        endpoint: "https://api.anthropic.com/v1/messages", modelsEndpoint: "https://api.anthropic.com/v1/models?limit=1000",
        model: "claude-haiku-5-5", apiVersion: "2026-10-21", maxTokens: 16_384, effort: .low,
        timeout: 120, maximumTextLength: 12_000)

    internal let endpoint: String
    internal let modelsEndpoint: String
    /// The model used until the user chooses another one.
    internal let model: String
    internal let apiVersion: String
    /// Haiku 5.5 thinks before it answers, and thinking counts toward this limit. Translating a whole passage needs the room, and the time.
    internal let maxTokens: Int
    /// The recommended effort. Low effort keeps lookups fast. Haiku 5.5 thinks adaptively, so the request sends no thinking settings.
    internal let effort: ReasoningEffort
    internal let timeout: TimeInterval
    /// Longer text is not sent. A 6,700-character passage used about 6,500 output tokens including thinking, so 12,000 characters
    /// stay well inside `maxTokens`.
    internal let maximumTextLength: Int
}
