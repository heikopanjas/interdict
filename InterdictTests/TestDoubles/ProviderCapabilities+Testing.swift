@testable import Interdict

extension ProviderCapabilities {
    /// Claude's capabilities: everything.
    static let everything = ProviderCapabilities(canTranslate: true, canDefine: true, supportsCombinedLookup: true, supportsContext: true)
    /// Both tasks, but only one at a time and without context.
    static let separateTasks = ProviderCapabilities(canTranslate: true, canDefine: true, supportsCombinedLookup: false, supportsContext: false)
    /// The macOS Dictionary's capabilities: definitions without context.
    static let definitionsOnly = ProviderCapabilities(canTranslate: false, canDefine: true, supportsCombinedLookup: false, supportsContext: false)
}
