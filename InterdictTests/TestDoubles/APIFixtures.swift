import Foundation

/// Hand-written OpenAI responses in the documented shape. None is captured from a real response.
enum APIFixtures {
    static let answer = ClaudeFixtures.answer(senses: [ClaudeFixtures.finance])

    static func openAI(status: String?, output: [[String: Any]], incompleteReason: String? = nil) -> Data {
        var object: [String: Any] = ["id": "resp_test", "object": "response", "output": output]
        if let status = status {
            object["status"] = status
        }
        if let incompleteReason = incompleteReason {
            object["incomplete_details"] = ["reason": incompleteReason]
        }
        return Self.json(object)
    }

    static func openAIMessage(_ content: [[String: Any]]) -> [String: Any] {
        return ["type": "message", "role": "assistant", "content": content]
    }

    static var openAIReasoning: [String: Any] { return ["type": "reasoning", "summary": []] }
    static var openAIText: [String: Any] { return ["type": "output_text", "text": Self.answer] }

    static func json(_ object: Any) -> Data {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
            preconditionFailure("Fixtures must be valid JSON objects")
        }
        return data
    }
}
