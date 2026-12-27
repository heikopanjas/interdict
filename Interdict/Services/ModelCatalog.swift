/// The models each provider offers for its stored API key, loaded from the providers' model lists, and which providers have a key.
@MainActor
internal final class ModelCatalog {
    internal private(set) var models: [ProviderID: [ModelInfo]] = [:]
    /// Providers with a stored key. A provider whose list could not be loaded for another reason still counts.
    internal private(set) var providersWithKeys: Set<ProviderID> = []
    /// Whether the lists have loaded once. Before that, every provider counts as available.
    internal private(set) var isLoaded = false

    private let listings: [any ModelListing]

    internal init(listings: [any ModelListing]) {
        self.listings = listings
    }

    /// Loads every provider's list. A provider without a key, or one that cannot be reached, lists no models.
    internal func load() async -> Void {
        var models: [ProviderID: [ModelInfo]] = [:]
        var providersWithKeys: Set<ProviderID> = []
        for listing in self.listings {
            do {
                models[listing.id] = try await listing.models()
                providersWithKeys.insert(listing.id)
            }
            catch {
                models[listing.id] = []
                if error != .missingAPIKey {
                    providersWithKeys.insert(listing.id)
                }
            }
        }
        self.models = models
        self.providersWithKeys = providersWithKeys
        self.isLoaded = true
    }

    internal func models(of provider: ProviderID) -> [ModelInfo] {
        if let models = self.models[provider] {
            return models
        }
        return []
    }

    /// The listed model of a choice, or `nil` while its provider's list is missing or does not offer it.
    internal func model(of choice: ModelChoice) -> ModelInfo? {
        return self.models(of: choice.provider).first { $0.id == choice.model }
    }

    internal func hasKey(_ provider: ProviderID) -> Bool {
        return self.isLoaded == false || self.providersWithKeys.contains(provider)
    }

    /// The model a provider starts with: its default when listed, otherwise the first listed model. Without a list, the default.
    internal func preferredModel(of provider: ProviderID) -> String {
        let defaultModel = self.listings.first { $0.id == provider }.map(\.defaultModel) ?? ""
        let models = self.models(of: provider)
        if models.isEmpty == true || models.contains(where: { $0.id == defaultModel }) == true {
            return defaultModel
        }
        return models[0].id
    }

    /// The choice to use once the lists are known. With a single stored key, its provider is chosen. A model the list does not
    /// offer, because it is unsuitable or gone, gives way to the provider's preferred model, and an effort the model does not accept
    /// to the recommended one.
    internal func adjusted(_ choice: ModelChoice) -> ModelChoice {
        if self.isLoaded == false {
            return choice
        }
        if self.providersWithKeys.count == 1 {
            if let only = self.providersWithKeys.first {
                if only != choice.provider {
                    return ModelChoice(provider: only, model: self.preferredModel(of: only))
                }
            }
        }
        if self.models(of: choice.provider).isEmpty == true {
            return choice
        }
        guard let model = self.model(of: choice) else {
            return ModelChoice(provider: choice.provider, model: self.preferredModel(of: choice.provider))
        }
        if let effort = choice.effort, model.effort.levels.contains(effort) == false {
            return ModelChoice(provider: choice.provider, model: choice.model)
        }
        return choice
    }
}
