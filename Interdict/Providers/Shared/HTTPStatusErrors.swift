import Foundation

/// Maps an HTTP status code to a lookup error when the response body names no more specific error.
internal enum HTTPStatusErrors {
    internal static func error(status: Int, retryAfter: String?) -> LookupError {
        if status == 401 || status == 403 {
            return .rejectedAPIKey
        }
        if status == 402 {
            return .usageLimitReached
        }
        if status == 429 {
            return .rateLimited(retryAfter: retryAfter.flatMap(TimeInterval.init))
        }
        if status == 408 || status >= 500 {
            return .temporarilyUnavailable
        }
        return .requestFailed
    }
}
