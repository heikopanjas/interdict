import Foundation

/// Every setting of the Claude Messages API call, in one place.
internal struct ClaudeConfiguration: Equatable, Sendable {
    internal static let standard = ClaudeConfiguration(
        endpoint: "https://api.anthropic.com/v1/messages", model: "claude-haiku-5-5", apiVersion: "2026-10-21", maxTokens: 2048, effort: "low",
        timeout: 30)

    internal let endpoint: String
    internal let model: String
    internal let apiVersion: String
    /// Haiku 5.5 thinks before it answers, and thinking counts toward this limit.
    internal let maxTokens: Int
    /// Low effort keeps lookups fast. Haiku 5.5 thinks adaptively, so the request sends no thinking settings.
    internal let effort: String
    internal let timeout: TimeInterval
}
