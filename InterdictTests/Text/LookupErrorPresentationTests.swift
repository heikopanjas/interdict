import Testing

@testable import Interdict

struct LookupErrorPresentationTests {
    @Test(arguments: [
        (LookupError.missingAPIKey, ResultsAction.openSettings as ResultsAction?), (.subscriptionTokenNotSupported, .openSettings),
        (.rejectedAPIKey, .openSettings), (.keychainUnavailable, .openSettings), (.usageLimitReached, nil),
        (.rateLimited(retryAfter: nil), .retry),
        (.temporarilyUnavailable, .retry), (.networkUnavailable, .retry), (.requestFailed, .retry), (.refused, nil), (.unusableResponse, .retry),
        (.textTooLong(limit: 12_000), nil), (.answerTooLong, nil), (.modelNotSelected, .openSettings)
    ])
    func errorHasAMessageAndItsAction(error: LookupError, action: ResultsAction?) {
        #expect(LookupErrorPresentation.message(for: error, provider: .claude).isEmpty == false)
        #expect(LookupErrorPresentation.action(for: error) == action)
    }

    @Test func rateLimitMessageNamesTheWaitInWholeSeconds() {
        #expect(LookupErrorPresentation.message(for: .rateLimited(retryAfter: 1.2), provider: .claude).contains("2 seconds") == true)
        #expect(LookupErrorPresentation.message(for: .rateLimited(retryAfter: nil), provider: .claude).contains("a moment") == true)
    }

    @Test func tooLongTextNamesTheLimit() {
        #expect(LookupErrorPresentation.message(for: .textTooLong(limit: 12_000), provider: .claude).contains(12_000.formatted()) == true)
    }

    @Test func messagesAreDistinct() {
        let errors: [LookupError] = [
            .missingAPIKey, .subscriptionTokenNotSupported, .rejectedAPIKey, .keychainUnavailable, .usageLimitReached,
            .rateLimited(retryAfter: nil),
            .temporarilyUnavailable, .networkUnavailable, .requestFailed, .refused, .unusableResponse,
            .textTooLong(limit: 12_000), .answerTooLong, .modelNotSelected
        ]
        #expect(Set(errors.map { LookupErrorPresentation.message(for: $0, provider: .claude) }).count == errors.count)
    }

    @Test func messagesNameTheFailedProvider() {
        #expect(LookupErrorPresentation.message(for: .missingAPIKey, provider: .openAI) == "Add your OpenAI API key in Settings.")
        #expect(LookupErrorPresentation.message(for: .modelNotSelected, provider: .openAI) == "Choose a model for OpenAI in Settings.")
    }
}
