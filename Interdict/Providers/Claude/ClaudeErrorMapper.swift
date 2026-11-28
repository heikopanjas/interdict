import Foundation

/// Maps failed Messages API calls to lookup errors, by error type when the body names one and by status code otherwise.
internal enum ClaudeErrorMapper {
    internal static func error(status: Int, body: Data, retryAfter: String?) -> LookupError {
        let errorType = (try? JSONDecoder().decode(ClaudeErrorResponse.self, from: body))?.error.type
        if let errorType = errorType {
            if let error = Self.error(type: errorType, retryAfter: retryAfter) {
                return error
            }
        }
        return Self.error(status: status, retryAfter: retryAfter)
    }

    private static func error(type: String, retryAfter: String?) -> LookupError? {
        switch type {
            case "authentication_error":
                return .rejectedAPIKey
            case "permission_error":
                return .rejectedAPIKey
            case "billing_error":
                return .usageLimitReached
            case "rate_limit_error":
                return .rateLimited(retryAfter: retryAfter.flatMap(TimeInterval.init))
            case "overloaded_error":
                return .temporarilyUnavailable
            case "api_error":
                return .temporarilyUnavailable
            default:
                return nil
        }
    }

    private static func error(status: Int, retryAfter: String?) -> LookupError {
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
