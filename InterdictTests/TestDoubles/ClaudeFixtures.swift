import Foundation

/// Hand-written Messages API streams in the documented shape. None is captured from a real response.
enum ClaudeFixtures {
    /// A complete answer stream, with thinking before the text unless told otherwise.
    static func message(answer: String, stopReason: String = "end_turn", thinkingFirst: Bool = true) -> Data {
        return StreamFixtures.events(Self.events(answer: answer, thinkingFirst: thinkingFirst) + [Self.end(stopReason), ["type": "message_stop"]])
    }

    /// The events up to the end of the text.
    static func events(answer: String, thinkingFirst: Bool = true) -> [[String: Any]] {
        var events: [[String: Any]] = [["type": "message_start", "message": ["id": "msg_test", "content": []]], ["type": "ping"]]
        if thinkingFirst == true {
            events.append(["type": "content_block_delta", "index": 0, "delta": ["type": "thinking_delta", "thinking": "Hm."]])
            events.append(["type": "content_block_delta", "index": 0, "delta": ["type": "signature_delta", "signature": "signature"]])
        }
        for piece in StreamFixtures.pieces(of: answer) {
            events.append(["type": "content_block_delta", "index": 1, "delta": ["type": "text_delta", "text": piece]])
        }
        return events
    }

    static func end(_ stopReason: String) -> [String: Any] {
        return [
            "type": "message_delta", "delta": ["stop_reason": stopReason],
            "usage": ["output_tokens": 321, "output_tokens_details": ["thinking_tokens": 200]]
        ]
    }

    static func answer(result: String = "found", reliability: Int = 90, senses: [[String: String]]) -> String {
        let data = Self.json(["result": result, "reliability": reliability, "senses": senses])
        return String(decoding: data, as: UTF8.self)
    }

    static let finance = ["sense": "finance", "translation": "Rendite", "definition": "Der Ertrag einer Geldanlage."]
    static let agriculture = ["sense": "agriculture", "translation": "Ernte", "definition": "Die Menge, die ein Feld hervorbringt."]
    static let yielding = ["sense": "giving way", "translation": "nachgeben", "definition": "Einem Druck nachgeben."]
    static let traffic = ["sense": "traffic", "translation": "Vorfahrt gewähren", "definition": "Anderen den Vortritt lassen."]

    static let paired = Self.message(answer: Self.answer(senses: [Self.finance, Self.agriculture]))

    static func error(type: String) -> Data {
        return Self.json(["type": "error", "error": ["type": type, "message": "Synthetic error message"]])
    }

    private static func json(_ object: Any) -> Data {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
            preconditionFailure("Fixtures must be valid JSON objects")
        }
        return data
    }
}
