/// A provider, the model to ask, and its reasoning effort, as chosen for terms or for passages.
internal struct ModelChoice: Equatable, Hashable, Sendable {
    /// Claude Haiku 5.5, the choice until the user picks another model.
    internal static let standard = ModelChoice(provider: .claude, model: ClaudeConfiguration.standard.model)

    internal let provider: ProviderID
    internal let model: String
    /// The chosen effort, or `nil` for the one recommended for the model.
    internal let effort: ReasoningEffort?

    internal init(provider: ProviderID, model: String, effort: ReasoningEffort? = nil) {
        self.provider = provider
        self.model = model
        self.effort = effort
    }

    /// Reads a stored choice such as "openai:gpt-model". The model ID may contain colons itself. The effort is stored separately.
    internal init?(storageValue: String, effort: ReasoningEffort? = nil) {
        guard let separator = storageValue.firstIndex(of: ":") else {
            return nil
        }
        guard let provider = ProviderID(rawValue: String(storageValue[..<separator])) else {
            return nil
        }
        self.init(provider: provider, model: String(storageValue[storageValue.index(after: separator)...]), effort: effort)
    }

    internal var storageValue: String {
        return "\(self.provider.rawValue):\(self.model)"
    }
}
