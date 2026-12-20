/// Everything a lookup needs, captured when it starts so that later settings changes cannot affect it.
internal struct LookupRequest: Equatable, Sendable {
    internal let input: LookupInput
    internal let sourceLanguage: SourceLanguage
    internal let translationLanguage: Language
    internal let explanationLanguage: Language
    /// The term model for a term, or the passage model for a passage. One model answers both tasks, so its senses stay grouped.
    internal let model: ModelChoice

    /// Captures the current settings for a lookup of the given input.
    @MainActor
    internal static func snapshot(of input: LookupInput, preferences: Preferences) -> LookupRequest {
        let model = (TextKind(classifying: input.text) == .passage) ? preferences.passageModel : preferences.termModel
        let translationLanguage = preferences.translationLanguage
        return LookupRequest(
            input: input, sourceLanguage: preferences.sourceLanguage, translationLanguage: translationLanguage,
            explanationLanguage: preferences.explanationLanguage.resolved(translationLanguage: translationLanguage), model: model)
    }
}
