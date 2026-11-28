import CoreServices
import Foundation
import Testing

@testable import Interdict

struct DictionaryProviderTests {
    static let query = ProviderQuery(
        tasks: [.define], text: "Bond Yield", context: "The bond yields 4%.", sourceLanguage: .german, translationLanguage: .german,
        explanationLanguage: .english)

    func provider(entry: String?, terms: TermRecorder = TermRecorder()) -> DictionaryProvider {
        return DictionaryProvider(
            dictionary: DictionaryServicesAPI { _, text, _ in
                terms.record(text as String)
                guard let entry = entry else {
                    return nil
                }
                return Unmanaged.passRetained(entry as CFString)
            })
    }

    @Test func dictionaryOnlyDefines() {
        let provider = self.provider(entry: nil)
        #expect(provider.id == .macOSDictionary)
        #expect(
            provider.capabilities
                == ProviderCapabilities(canTranslate: false, canDefine: true, supportsCombinedLookup: false, supportsContext: false))
    }

    @Test func entryOfTheWholeOriginalTermIsReturned() async throws {
        let terms = TermRecorder()
        let outcome = try await self.provider(entry: " bond yield | noun | the return on a bond \n", terms: terms).lookup(Self.query)
        #expect(outcome == .entry("bond yield | noun | the return on a bond"))
        #expect(terms.recorded == ["Bond Yield"])
    }

    @Test(arguments: [nil, "", " \n "] as [String?])
    func missingEntryIsNoMatch(entry: String?) async throws {
        #expect(try await self.provider(entry: entry).lookup(Self.query) == .noMatch)
    }
}
