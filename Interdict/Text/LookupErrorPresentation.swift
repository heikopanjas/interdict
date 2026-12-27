import Foundation

/// The message and action shown for a failed lookup task. Messages never contain the key, the user's text, or a response body.
internal enum LookupErrorPresentation {
    /// The message for a failed task, naming the provider that failed.
    internal static func message(for error: LookupError, provider: ProviderID) -> String {
        let name = provider.displayName
        switch error {
            case .missingAPIKey:
                return String(localized: "Add your \(name) API key in Settings.")
            case .subscriptionTokenNotSupported:
                return String(localized: "Claude subscription tokens do not work here. Enter an API key from the Claude Console in Settings.")
            case .rejectedAPIKey:
                return String(localized: "\(name) rejected the API key. Check it in Settings.")
            case .keychainUnavailable:
                return String(localized: "Interdict could not read the \(name) API key from the keychain.")
            case .usageLimitReached:
                return String(localized: "Your \(name) usage limit is reached.")
            case .rateLimited(let retryAfter):
                return Self.rateLimitMessage(name: name, retryAfter: retryAfter)
            case .temporarilyUnavailable:
                return String(localized: "\(name) is temporarily unavailable.")
            case .networkUnavailable:
                return String(localized: "Interdict could not reach \(name). Check your internet connection.")
            case .requestFailed:
                return String(localized: "The lookup failed.")
            case .refused:
                return String(localized: "\(name) declined this lookup.")
            case .unusableResponse:
                return String(localized: "\(name) sent an answer that Interdict could not use.")
            case .textTooLong(let limit):
                return String(
                    localized:
                        "This text is too long for one lookup. Interdict translates up to \(limit.formatted()) characters at a time. Select a shorter part."
                )
            case .answerTooLong:
                return String(localized: "The answer from \(name) was too long for one lookup. Try a shorter part of the text.")
            case .modelNotSelected:
                return String(localized: "Choose a model for \(name) in Settings.")
        }
    }

    internal static func action(for error: LookupError) -> ResultsAction? {
        switch error {
            case .missingAPIKey:
                return .openSettings
            case .subscriptionTokenNotSupported:
                return .openSettings
            case .rejectedAPIKey:
                return .openSettings
            case .keychainUnavailable:
                return .openSettings
            case .usageLimitReached:
                return nil
            case .rateLimited:
                return .retry
            case .temporarilyUnavailable:
                return .retry
            case .networkUnavailable:
                return .retry
            case .requestFailed:
                return .retry
            case .refused:
                return nil
            case .unusableResponse:
                return .retry
            case .textTooLong:
                return nil
            case .answerTooLong:
                return nil
            case .modelNotSelected:
                return .openSettings
        }
    }

    private static func rateLimitMessage(name: String, retryAfter: TimeInterval?) -> String {
        guard let retryAfter = retryAfter else {
            return String(localized: "\(name) is receiving too many requests. Try again in a moment.")
        }
        let seconds = Int(retryAfter.rounded(.up))
        return String(localized: "\(name) is receiving too many requests. Try again in \(seconds) seconds.")
    }
}
