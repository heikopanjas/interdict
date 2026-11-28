import AppKit
import Foundation
import Testing

@testable import Interdict

/// Claude for translations and the macOS Dictionary for definitions, through the whole lookup window.
@MainActor
struct MixedProviderLookupTests {
    let test = TestEnvironment()
    let dictionaryTerms = TermRecorder()

    func useProviders(claudeReplies: [HTTPClientStub.Reply], dictionaryEntry: String?) -> HTTPClientStub {
        let http = HTTPClientStub(replies: claudeReplies)
        let terms = self.dictionaryTerms
        let dictionary = DictionaryServicesAPI { _, text, _ in
            terms.record(text as String)
            guard let entry = dictionaryEntry else {
                return nil
            }
            return Unmanaged.passRetained(entry as CFString)
        }
        self.test.providers = [
            ClaudeProvider(keychain: self.test.keychain, http: http, configuration: .standard), DictionaryProvider(dictionary: dictionary)
        ]
        self.test.preferences.definitionProvider = .macOSDictionary
        return http
    }

    static func translationOnly() -> Data {
        return ClaudeFixtures.message(answer: ClaudeFixtures.answer(senses: [["sense": "finance", "translation": "Rendite"]]))
    }

    @Test func claudeTranslatesAndTheDictionaryDefinesTheOriginalTerm() async {
        self.test.storeKey("sk-ant-api03-test")
        let http = self.useProviders(
            claudeReplies: [.response(Self.translationOnly(), status: 200, headers: [:])], dictionaryEntry: "yield | verb | produce")
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.termView.setText("yield")
        controller.contextView.setText("The bond yields 4%.")
        await controller.submit()?.value

        #expect(http.requests.count == 1)
        #expect(http.requests.first?.lookupObject["tasks"] as? [String] == ["translate"])
        #expect(self.dictionaryTerms.recorded == ["yield"])
        let results = controller.resultsView.string
        #expect(results.contains("TRANSLATION · CLAUDE") == true)
        #expect(results.contains("DEFINITION · MACOS DICTIONARY") == true)
        #expect(results.contains("1\tRendite") == true)
        #expect(results.contains("yield | verb | produce") == true)
    }

    @Test func failingClaudeLeavesTheDictionaryResult() async {
        let http = self.useProviders(claudeReplies: [.notHTTP], dictionaryEntry: "yield | verb | produce")
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value

        #expect(http.requests.isEmpty == true)
        #expect(controller.resultsView.string.contains(LookupErrorPresentation.message(for: .missingAPIKey)) == true)
        #expect(controller.resultsView.string.contains("yield | verb | produce") == true)
        #expect(self.test.preferences.definitionProvider == .macOSDictionary)
    }

    @Test func dictionaryWithoutEntryLeavesTheTranslation() async {
        self.test.storeKey("sk-ant-api03-test")
        _ = self.useProviders(claudeReplies: [.response(Self.translationOnly(), status: 200, headers: [:])], dictionaryEntry: nil)
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value

        #expect(controller.resultsView.string.contains("Rendite") == true)
        #expect(controller.resultsView.string.contains("No match.") == true)
        #expect(self.test.preferences.translationProvider == .claude)
    }
}
