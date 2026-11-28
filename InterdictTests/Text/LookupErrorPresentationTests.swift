import Testing

@testable import Interdict

struct LookupErrorPresentationTests {
    @Test(arguments: [
        (LookupError.missingAPIKey, ResultsAction.openSettings as ResultsAction?), (.subscriptionTokenNotSupported, .openSettings),
        (.rejectedAPIKey, .openSettings), (.keychainUnavailable, .openSettings), (.usageLimitReached, nil),
        (.rateLimited(retryAfter: nil), .retry),
        (.temporarilyUnavailable, .retry), (.networkUnavailable, .retry), (.requestFailed, .retry), (.refused, nil), (.unusableResponse, .retry),
        (.textTooLong(limit: 12_000), nil), (.answerTooLong, nil)
    ])
    func errorHasAMessageAndItsAction(error: LookupError, action: ResultsAction?) {
        #expect(LookupErrorPresentation.message(for: error).isEmpty == false)
        #expect(LookupErrorPresentation.action(for: error) == action)
    }

    @Test func rateLimitMessageNamesTheWaitInWholeSeconds() {
        #expect(LookupErrorPresentation.message(for: .rateLimited(retryAfter: 1.2)).contains("2 seconds") == true)
        #expect(LookupErrorPresentation.message(for: .rateLimited(retryAfter: nil)).contains("a moment") == true)
    }

    @Test func tooLongTextNamesTheLimit() {
        #expect(LookupErrorPresentation.message(for: .textTooLong(limit: 12_000)).contains(12_000.formatted()) == true)
    }

    @Test func messagesAreDistinct() {
        let errors: [LookupError] = [
            .missingAPIKey, .subscriptionTokenNotSupported, .rejectedAPIKey, .keychainUnavailable, .usageLimitReached,
            .rateLimited(retryAfter: nil),
            .temporarilyUnavailable, .networkUnavailable, .requestFailed, .refused, .unusableResponse,
            .textTooLong(limit: 12_000), .answerTooLong
        ]
        #expect(Set(errors.map(LookupErrorPresentation.message(for:))).count == errors.count)
    }
}
