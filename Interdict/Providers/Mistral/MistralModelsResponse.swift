/// The models API answer, with each model's capabilities. Every alias of a model is listed as its own entry.
internal struct MistralModelsResponse: Decodable, Sendable {
    internal struct Model: Decodable, Sendable {
        internal struct Capabilities: Decodable, Sendable {
            internal let completionChat: Bool
            internal let ocr: Bool?
            internal let moderation: Bool?
            internal let classification: Bool?
        }

        internal let id: String
        internal let aliases: [String]?
        internal let capabilities: Capabilities
        internal let deprecation: String?

        /// A current chat model. OCR, moderation, and classification models also chat, but only for their own purpose.
        internal var isSuitable: Bool {
            if self.capabilities.completionChat == false || self.deprecation != nil {
                return false
            }
            return self.capabilities.ocr != true && self.capabilities.moderation != true && self.capabilities.classification != true
        }
    }

    internal let data: [Model]
}
