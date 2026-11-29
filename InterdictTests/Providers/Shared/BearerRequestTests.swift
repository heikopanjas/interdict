import Foundation
import Testing

@testable import Interdict

struct BearerRequestTests {
    @Test func invalidEndpointsFailTheRequest() {
        #expect(throws: LookupError.requestFailed) {
            try BearerRequest.request(to: "", apiKey: "key", timeout: 1)
        }
        #expect(throws: LookupError.requestFailed) {
            try BearerRequest.post(to: "", apiKey: "key", timeout: 1, body: .object([:]))
        }
    }

    @Test func postCarriesTheBody() throws {
        let request = try BearerRequest.post(to: "https://example.com/v1", apiKey: "key", timeout: 5, body: .object(["a": .integer(1)]))
        #expect(request.jsonBody["a"] as? Int == 1)
        #expect(request.timeoutInterval == 5)
    }

    @Test func otherErrorCodesFollowTheStatus() {
        let body = APIFixtures.json(["error": ["code": "invalid_api_key"]])
        #expect(BearerAPIErrorMapper.error(status: 401, body: body, retryAfter: nil) == .rejectedAPIKey)
        #expect(BearerAPIErrorMapper.error(status: 500, body: Data("{}".utf8), retryAfter: nil) == .temporarilyUnavailable)
    }
}
