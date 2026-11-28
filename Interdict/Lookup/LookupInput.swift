import Foundation

/// The text to look up and an optional context sentence, trimmed of surrounding whitespace.
internal struct LookupInput: Equatable, Sendable {
    internal let text: String
    internal let context: String?

    /// Creates an input, or returns `nil` when the text is empty after trimming. An empty context counts as no context.
    internal init?(text: String, context: String? = nil) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedText.isEmpty == true {
            return nil
        }
        self.text = trimmedText
        let trimmedContext = context?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.context = (trimmedContext.isEmpty == true) ? nil : trimmedContext
    }
}
