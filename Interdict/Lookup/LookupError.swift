import Foundation

/// Why a lookup task failed. Messages built from it never contain the API key, the user's text, or a response body.
internal enum LookupError: Error, Equatable, Sendable {
    case missingAPIKey
    case subscriptionTokenNotSupported
    case rejectedAPIKey
    case keychainUnavailable
    case usageLimitReached
    case rateLimited(retryAfter: TimeInterval?)
    case temporarilyUnavailable
    case networkUnavailable
    case requestFailed
    case refused
    case unusableResponse
    /// The text is longer than one lookup can translate. Nothing was sent.
    case textTooLong(limit: Int)
    /// The answer reached the output limit before it was complete.
    case answerTooLong
    /// The provider has no default model and none was chosen.
    case modelNotSelected
}
