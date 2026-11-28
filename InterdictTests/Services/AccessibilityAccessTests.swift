import Foundation
import Testing

@testable import Interdict

@MainActor
struct AccessibilityAccessTests {
    let fake = AccessibilityFake()
    let opener = URLOpenerSpy()

    @Test func statusCheckNeverPrompts() {
        let access = AccessibilityAccess(api: self.fake.api, urlOpener: self.opener)
        #expect(access.isTrusted == true)
        #expect(self.fake.trustOptions.first == .some(nil))
    }

    @Test func requestingAccessPromptsAndOpensThePane() throws {
        let access = AccessibilityAccess(api: self.fake.api, urlOpener: self.opener)
        access.requestAccess()
        let options = try #require(self.fake.trustOptions.first ?? nil)
        #expect(options[AccessibilityAccess.promptOption] as? Bool == true)
        #expect(self.opener.openedURLs.map(\.absoluteString) == ["x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"])
    }
}
