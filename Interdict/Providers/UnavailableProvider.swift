/// Stands in for a provider that is not built yet. Every lookup fails, so no request leaves the app.
internal struct UnavailableProvider: LookupProvider {
    internal let id: ProviderID
    internal let capabilities: ProviderCapabilities

    internal func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        throw LookupError.requestFailed
    }
}
