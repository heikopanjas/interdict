/// The models API answer: every model the key may use, chat or not.
internal struct OpenAIModelsResponse: Decodable, Sendable {
    internal struct Model: Decodable, Sendable {
        internal let id: String
        internal let created: Int
    }

    internal let data: [Model]
}
