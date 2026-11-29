/// The parts of a chat completions answer that Interdict reads.
internal struct MistralResponse: Decodable, Sendable {
    internal struct Choice: Decodable, Sendable {
        internal struct Message: Decodable, Sendable {
            private enum CodingKeys: String, CodingKey {
                case content
            }

            /// One part of chunked content. Only text chunks carry the answer; thinking and other chunks are skipped.
            private struct Chunk: Decodable {
                let type: String
                let text: String?
            }

            /// The answer text. Mistral sends a plain string, or a list of chunks in which reasoning models put their thinking
            /// before the text.
            internal let content: String?

            internal init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                if let chunks = try? container.decodeIfPresent([Chunk].self, forKey: .content) {
                    let texts = chunks.filter { $0.type == "text" }.compactMap(\.text)
                    self.content = texts.isEmpty ? nil : texts.joined()
                    return
                }
                self.content = try container.decodeIfPresent(String.self, forKey: .content)
            }
        }

        internal let message: Message
        internal let finishReason: String?
    }

    internal let choices: [Choice]
}
