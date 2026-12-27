/// What one provider is asked to do in a lookup. The context is present only for providers that support it.
internal struct ProviderQuery: Equatable, Sendable {
    internal let tasks: Set<LookupTask>
    internal let text: String
    internal let context: String?
    internal let sourceLanguage: SourceLanguage
    internal let translationLanguage: Language
    internal let explanationLanguage: Language
    /// The model to ask. Empty means the provider's default.
    internal var model = ""
    /// The reasoning effort to ask for, or `nil` for the one recommended for the model.
    internal var effort: ReasoningEffort?

    internal var textKind: TextKind {
        return TextKind(classifying: self.text)
    }
}
