/// A provider and the model to ask, as chosen for terms or for passages.
internal struct ModelChoice: Equatable, Hashable, Sendable {
    /// Claude Haiku 5.5, the choice until the user picks another model.
    internal static let standard = ModelChoice(provider: .claude, model: ClaudeConfiguration.standard.model)

    internal let provider: ProviderID
    internal let model: String

    internal init(provider: ProviderID, model: String) {
        self.provider = provider
        self.model = model
    }

    /// Reads a stored choice such as "openai:gpt-model". The model ID may contain colons itself.
    internal init?(storageValue: String) {
        guard let separator = storageValue.firstIndex(of: ":") else {
            return nil
        }
        guard let provider = ProviderID(rawValue: String(storageValue[..<separator])) else {
            return nil
        }
        self.init(provider: provider, model: String(storageValue[storageValue.index(after: separator)...]))
    }

    internal var storageValue: String {
        return "\(self.provider.rawValue):\(self.model)"
    }
}
