import Foundation

/// Every setting of the Mistral chat completions call, in one place.
internal struct MistralConfiguration: Equatable, Sendable {
    internal static let standard = MistralConfiguration(
        endpoint: "https://api.mistral.ai/v1/chat/completions", modelsEndpoint: "https://api.mistral.ai/v1/models", maxTokens: 16_384,
        timeout: 120,
        maximumTextLength: 12_000)

    internal let endpoint: String
    internal let modelsEndpoint: String
    internal let maxTokens: Int
    internal let timeout: TimeInterval
    internal let maximumTextLength: Int
}
