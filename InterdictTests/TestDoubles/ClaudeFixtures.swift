import Foundation

/// Hand-written Messages API responses in the documented shape. None is captured from a real response.
enum ClaudeFixtures {
    static func message(answer: String, stopReason: String = "end_turn", thinkingFirst: Bool = true) -> Data {
        var content: [[String: Any]] = []
        if thinkingFirst == true {
            content.append(["type": "thinking", "thinking": "", "signature": "signature"])
        }
        content.append(["type": "text", "text": answer])
        return Self.json([
            "id": "msg_test", "type": "message", "role": "assistant", "model": "claude-haiku-5-5", "content": content, "stop_reason": stopReason
        ])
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
