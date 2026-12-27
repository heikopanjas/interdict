import Foundation

/// Builds answer streams in the documented shape. None is captured from a real response.
enum StreamFixtures {
    /// Server-sent events with the given JSON objects, each named by its type.
    static func events(_ objects: [[String: Any]]) -> Data {
        var text = ""
        for object in objects {
            text += "event: \(object["type"] ?? "")\ndata: \(String(decoding: APIFixtures.json(object), as: UTF8.self))\n\n"
        }
        return Data(text.utf8)
    }

    /// The text in pieces of a few characters, as a model sends it.
    static func pieces(of text: String, length: Int = 7) -> [String] {
        var pieces: [String] = []
        var rest = Substring(text)
        while rest.isEmpty == false {
            pieces.append(String(rest.prefix(length)))
            rest = rest.dropFirst(length)
        }
        return pieces
    }
}
