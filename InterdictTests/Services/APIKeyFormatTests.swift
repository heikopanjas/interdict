import Testing

@testable import Interdict

struct APIKeyFormatTests {
    @Test func normalizedRemovesSurroundingWhitespace() {
        #expect(APIKeyFormat.normalized("  sk-ant-api03-abc\n") == "sk-ant-api03-abc")
    }

    @Test(arguments: [("sk-ant-oat01-abcdef", true), ("sk-ant-api03-abcdef", false), ("", false)])
    func subscriptionTokensAreRecognized(key: String, isToken: Bool) {
        #expect(APIKeyFormat.isSubscriptionToken(key) == isToken)
    }

    @Test(arguments: [("sk-ant-api03-wxyz1234", "•••• 1234"), ("abcd", "••••"), ("", "••••")])
    func maskShowsAtMostTheLastFourCharacters(key: String, masked: String) {
        #expect(APIKeyFormat.masked(key) == masked)
    }
}
