/// The parts of a Responses API stream event that Interdict reads. Which of them are present depends on the type.
internal struct OpenAIStreamEvent: Decodable, Sendable {
    internal struct Failure: Decodable, Sendable {
        internal let code: String?
    }

    internal struct IncompleteDetails: Decodable, Sendable {
        internal let reason: String?
    }

    /// The whole response, which the events that end a stream carry. Its output repeats the text already received.
    internal struct Response: Decodable, Sendable {
        internal let error: Failure?
        internal let incompleteDetails: IncompleteDetails?
        internal let usage: TokenUsage?
    }

    internal let type: String
    internal let delta: String?
    internal let response: Response?
    /// The code of an `error` event.
    internal let code: String?
}
