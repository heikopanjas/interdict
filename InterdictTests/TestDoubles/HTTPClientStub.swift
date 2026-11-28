import Foundation
import Synchronization

@testable import Interdict

/// Answers HTTP requests with scripted replies and records every request. It never touches the network.
final class HTTPClientStub: HTTPClient {
    enum Reply: Sendable {
        case response(Data, status: Int, headers: [String: String])
        case failure(any Error & Sendable)
        case notHTTP
    }

    private let state: Mutex<(replies: [Reply], requests: [URLRequest])>

    init(replies: [Reply]) {
        self.state = Mutex((replies: replies, requests: []))
    }

    var requests: [URLRequest] {
        return self.state.withLock { $0.requests }
    }

    func data(for request: URLRequest, delegate: (any URLSessionTaskDelegate)?) async throws -> (Data, URLResponse) {
        let reply = self.state.withLock { state -> Reply in
            state.requests.append(request)
            if state.replies.count > 1 {
                return state.replies.removeFirst()
            }
            return state.replies[0]
        }
        let url = request.url ?? URL(fileURLWithPath: "/")
        switch reply {
            case .response(let data, let status, let headers):
                guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) else {
                    throw URLError(.badServerResponse)
                }
                return (data, response)
            case .failure(let error):
                throw error
            case .notHTTP:
                return (Data(), URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil))
        }
    }
}
