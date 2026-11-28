/// What a provider can do.
internal struct ProviderCapabilities: Equatable, Sendable {
    internal let canTranslate: Bool
    internal let canDefine: Bool
    internal let supportsCombinedLookup: Bool
    internal let supportsContext: Bool
}
