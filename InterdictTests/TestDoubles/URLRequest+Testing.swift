import Foundation

extension URLRequest {
    /// The JSON body as a dictionary.
    var jsonBody: [String: Any] {
        guard let body = self.httpBody, let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            return [:]
        }
        return object
    }

    /// The lookup object that the user message carries.
    var lookupObject: [String: Any] {
        guard let messages = self.jsonBody["messages"] as? [[String: Any]], let content = messages.first?["content"] as? String else {
            return [:]
        }
        guard let object = try? JSONSerialization.jsonObject(with: Data(content.utf8)) as? [String: Any] else {
            return [:]
        }
        return object
    }
}
