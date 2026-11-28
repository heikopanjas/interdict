/// Everything a lookup needs, captured when it starts so that later settings changes cannot affect it.
internal struct LookupRequest: Equatable, Sendable {
    internal let input: LookupInput
    internal let sourceLanguage: SourceLanguage
    internal let translationLanguage: Language
    internal let explanationLanguage: Language
    internal let translationProvider: ProviderID
    internal let definitionProvider: ProviderID

    /// Captures the current settings for a lookup of the given input.
    @MainActor
    internal static func snapshot(of input: LookupInput, preferences: Preferences) -> LookupRequest {
        return LookupRequest(
            input: input, sourceLanguage: preferences.sourceLanguage, translationLanguage: preferences.translationLanguage,
            explanationLanguage: preferences.explanationLanguage, translationProvider: preferences.translationProvider,
            definitionProvider: preferences.definitionProvider)
    }
}
