import Foundation
import Synchronization

@testable import Interdict

/// Answers HTTP requests with scripted replies and records every request. It never touches the network.
final class HTTPClientStub: HTTPClient {
    enum Reply: Sendable {
        case response(Data, status: Int, headers: [String: String])
        /// A successful response whose connection breaks after these bytes.
        case interrupted(Data)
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
        let (bytes, response) = try self.reply(to: request)
        if let error = bytes.error {
            throw error
        }
        return (bytes.data, response)
    }

    func lines(for request: URLRequest) async throws -> (any AsyncSequence<Data, any Error> & Sendable, URLResponse) {
        let (bytes, response) = try self.reply(to: request)
        return (LineSequence(bytes: bytes), response)
    }

    private func reply(to request: URLRequest) throws -> (ByteSequence, URLResponse) {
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
                return (ByteSequence(data: data), response)
            case .interrupted(let data):
                guard let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil) else {
                    throw URLError(.badServerResponse)
                }
                return (ByteSequence(data: data, error: URLError(.networkConnectionLost)), response)
            case .failure(let error):
                throw error
            case .notHTTP:
                return (ByteSequence(data: Data()), URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil))
        }
    }
}
