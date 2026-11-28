import Foundation

/// Requests to APIs that take the key as a bearer token, as OpenAI and Mistral do.
internal enum BearerRequest {
    internal static func request(to endpoint: String, apiKey: String, timeout: TimeInterval) throws(LookupError) -> URLRequest {
        guard let url = URL(string: endpoint) else {
            throw LookupError.requestFailed
        }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "authorization")
        return request
    }

    internal static func post(to endpoint: String, apiKey: String, timeout: TimeInterval, body: JSONValue) throws(LookupError) -> URLRequest {
        var request = try Self.request(to: endpoint, apiKey: apiKey, timeout: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try body.data()
        return request
    }
}
