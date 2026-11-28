import Foundation

/// Defines terms with the active macOS dictionaries. It looks up the whole original term and ignores context and languages.
internal struct DictionaryProvider: LookupProvider {
    internal let dictionary: DictionaryServicesAPI

    internal var id: ProviderID {
        return .macOSDictionary
    }

    internal var capabilities: ProviderCapabilities {
        return ProviderCapabilities(canTranslate: false, canDefine: true, supportsCombinedLookup: false, supportsContext: false)
    }

    internal func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        guard let entry = self.dictionary.definition(of: query.text) else {
            return .noMatch
        }
        let trimmedEntry = entry.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedEntry.isEmpty == true {
            return .noMatch
        }
        return .entry(trimmedEntry)
    }
}
