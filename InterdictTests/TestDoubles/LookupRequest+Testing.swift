@testable import Interdict

extension LookupRequest {
    /// A request for the given text, context, and model, with German translations and explanations.
    static func testing(text: String = "yield", context: String? = nil, model: ModelChoice = .standard) -> LookupRequest {
        guard let input = LookupInput(text: text, context: context) else {
            preconditionFailure("Test requests need non-empty text")
        }
        return LookupRequest(
            input: input, sourceLanguage: .automatic, translationLanguage: .german, explanationLanguage: .german, model: model)
    }
}
