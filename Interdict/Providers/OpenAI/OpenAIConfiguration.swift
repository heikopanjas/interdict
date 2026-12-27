import Foundation

/// Every setting of the OpenAI Responses API call, in one place.
internal struct OpenAIConfiguration: Equatable, Sendable {
    internal static let standard = OpenAIConfiguration(
        endpoint: "https://api.openai.com/v1/responses", modelsEndpoint: "https://api.openai.com/v1/models", maxOutputTokens: 16_384,
        effort: "low", timeout: 120, maximumTextLength: 12_000)

    internal let endpoint: String
    internal let modelsEndpoint: String
    /// Reasoning tokens count toward this limit, like the answer itself.
    internal let maxOutputTokens: Int
    /// Low effort keeps lookups fast. Only models that otherwise reason at medium effort are asked for it.
    internal let effort: String
    internal let timeout: TimeInterval
    internal let maximumTextLength: Int
}
