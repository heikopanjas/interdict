import Foundation
import Testing

@testable import Interdict

struct ClaudeErrorMapperTests {
    @Test(arguments: [
        ("authentication_error", 401, LookupError.rejectedAPIKey), ("permission_error", 403, .rejectedAPIKey),
        ("billing_error", 402, .usageLimitReached),
        ("rate_limit_error", 429, .rateLimited(retryAfter: 12)), ("overloaded_error", 529, .temporarilyUnavailable),
        ("api_error", 500, .temporarilyUnavailable), ("invalid_request_error", 400, .requestFailed), ("not_found_error", 404, .requestFailed)
    ])
    func errorTypeDecides(type: String, status: Int, error: LookupError) {
        #expect(ClaudeErrorMapper.error(status: status, body: ClaudeFixtures.error(type: type), retryAfter: "12") == error)
    }

    @Test(arguments: [
        (401, LookupError.rejectedAPIKey), (403, .rejectedAPIKey), (402, .usageLimitReached), (429, .rateLimited(retryAfter: nil)),
        (408, .temporarilyUnavailable), (503, .temporarilyUnavailable), (413, .requestFailed)
    ])
    func statusDecidesWithoutAnErrorBody(status: Int, error: LookupError) {
        #expect(ClaudeErrorMapper.error(status: status, body: Data("<html>".utf8), retryAfter: "soon") == error)
    }

    @Test func unknownErrorTypeFallsBackToTheStatus() {
        #expect(ClaudeErrorMapper.error(status: 401, body: ClaudeFixtures.error(type: "future_error"), retryAfter: nil) == .rejectedAPIKey)
    }
}
