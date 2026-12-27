import Foundation

/// Maps failed calls to APIs with bearer keys, such as OpenAI, to lookup errors. An exhausted OpenAI quota arrives as a 429 with the code
/// "insufficient_quota", which retrying cannot fix.
internal enum BearerAPIErrorMapper {
    private struct ErrorResponse: Decodable {
        struct Body: Decodable {
            let code: String?
        }

        let error: Body
    }

    internal static func error(status: Int, body: Data, retryAfter: String?) -> LookupError {
        let code = (try? JSONDecoder().decode(ErrorResponse.self, from: body))?.error.code
        if code == "insufficient_quota" {
            return .usageLimitReached
        }
        return HTTPStatusErrors.error(status: status, retryAfter: retryAfter)
    }
}
