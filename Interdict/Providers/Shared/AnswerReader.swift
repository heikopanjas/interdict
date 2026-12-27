import Foundation

/// Sends one lookup request and collects the answer while it streams in.
internal struct AnswerReader: Sendable {
    internal let api: any ModelAPI
    internal let http: any HTTPClient

    /// Returns the complete answer. Each time more of it arrives, `onText` gets everything received so far.
    internal func answer(to request: URLRequest, onText: (String) -> Void) async throws(LookupError) -> ModelAnswer {
        do {
            let (lines, response) = try await self.http.lines(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw LookupError.unusableResponse
            }
            guard httpResponse.statusCode == 200 else {
                var body = Data()
                for try await line in lines {
                    body.append(line)
                }
                throw self.api.error(
                    status: httpResponse.statusCode, body: body, retryAfter: httpResponse.value(forHTTPHeaderField: "retry-after"))
            }
            var text = ""
            for try await line in lines {
                guard let json = ServerSentEvent.json(in: line) else {
                    continue
                }
                switch try self.api.event(from: json) {
                    case .text(let piece):
                        text += piece
                        onText(text)
                    case .completed(let usage):
                        return ModelAnswer(text: text, usage: usage)
                    case .ignored:
                        continue
                }
            }
        }
        catch let error as LookupError {
            throw error
        }
        catch {
            // Cancellation also lands here. The coordinator drops results of cancelled lookups, so it is never shown.
            throw LookupError.networkUnavailable
        }
        // A stream that ends without saying so was cut off, even if its text happens to be valid.
        throw LookupError.unusableResponse
    }
}
