/// The providers available to lookups, by ID.
internal struct ProviderRegistry: Sendable {
    private let providers: [ProviderID: any LookupProvider]

    internal init(providers: [any LookupProvider]) {
        var providersByID: [ProviderID: any LookupProvider] = [:]
        for provider in providers {
            providersByID[provider.id] = provider
        }
        self.providers = providersByID
    }

    internal func provider(for id: ProviderID) -> (any LookupProvider)? {
        return self.providers[id]
    }
}
