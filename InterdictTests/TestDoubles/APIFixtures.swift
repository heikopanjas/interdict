import Foundation

/// Hand-written OpenAI streams in the documented shape. None is captured from a real response.
enum APIFixtures {
    static let answer = ClaudeFixtures.answer(senses: [ClaudeFixtures.finance])

    /// An answer stream that ends with the given event.
    static func openAI(answer: String = Self.answer, end: [String: Any]) -> Data {
        var events: [[String: Any]] = [
            ["type": "response.created", "response": ["id": "resp_test", "error": NSNull(), "incomplete_details": NSNull(), "usage": NSNull()]],
            ["type": "response.output_item.added", "item": ["type": "reasoning", "summary": []]]
        ]
        for piece in StreamFixtures.pieces(of: answer) {
            events.append(["type": "response.output_text.delta", "delta": piece])
        }
        return StreamFixtures.events(events + [end])
    }

    static var openAICompleted: [String: Any] {
        return [
            "type": "response.completed",
            "response": ["status": "completed", "usage": ["output_tokens": 90, "output_tokens_details": ["reasoning_tokens": 64]]]
        ]
    }

    static func json(_ object: Any) -> Data {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
            preconditionFailure("Fixtures must be valid JSON objects")
        }
        return data
    }
}
