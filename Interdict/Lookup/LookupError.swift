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
}
