import Testing

@testable import Interdict

@MainActor
struct ModelCatalogTests {
    static let haiku = ModelInfo(id: "claude-haiku-5-5", name: "Claude Haiku 5.5")
    static let opus = ModelInfo(id: "claude-opus-5-5", name: "Claude Opus 5.5")

    static func catalog(_ listings: [any ModelListing]) async -> ModelCatalog {
        let catalog = ModelCatalog(listings: listings)
        await catalog.load()
        return catalog
    }

    static func claude(_ models: [ModelInfo]) -> ModelListingStub {
        return ModelListingStub(id: .claude, result: .success(models), defaultModel: "claude-haiku-5-5")
    }

    @Test func loadKeepsModelsAndTellsWhichProvidersHaveKeys() async {
        let catalog = ModelCatalog(listings: [
            Self.claude([Self.haiku]),
            ModelListingStub(id: .openAI, result: .failure(.missingAPIKey))
        ])
        #expect(catalog.isLoaded == false)
        #expect(catalog.hasKey(.openAI) == true)
        await catalog.load()
        #expect(catalog.isLoaded == true)
        #expect(catalog.models(of: .claude) == [Self.haiku])
        #expect(catalog.models[.openAI] == [])
        #expect(catalog.providersWithKeys == [.claude])
        #expect(catalog.hasKey(.openAI) == false)
    }

    @Test func unreachableProvidersStillCountAsHavingAKey() async {
        let catalog = await Self.catalog([
            Self.claude([Self.haiku]), ModelListingStub(id: .openAI, result: .failure(.networkUnavailable))
        ])
        #expect(catalog.models(of: .openAI).isEmpty == true)
        #expect(catalog.providersWithKeys == [.claude, .openAI])
        #expect(catalog.hasKey(.openAI) == true)
    }

    @Test func unlistedProvidersHaveNoModels() {
        #expect(ModelCatalog(listings: []).models(of: .openAI).isEmpty == true)
    }

    @Test func preferredModelIsTheListedDefaultOrTheFirstModel() async {
        #expect(await Self.catalog([Self.claude([Self.opus, Self.haiku])]).preferredModel(of: .claude) == "claude-haiku-5-5")
        #expect(await Self.catalog([Self.claude([Self.opus])]).preferredModel(of: .claude) == "claude-opus-5-5")
        #expect(await Self.catalog([Self.claude([])]).preferredModel(of: .claude) == "claude-haiku-5-5")
        #expect(await Self.catalog([Self.claude([])]).preferredModel(of: .openAI) == "")
    }

    @Test func choicesStayUntilTheListsLoad() {
        let choice = ModelChoice(provider: .openAI, model: "")
        #expect(ModelCatalog(listings: [Self.claude([Self.haiku])]).adjusted(choice) == choice)
    }

    @Test func onlyStoredKeyChoosesItsProvider() async {
        let catalog = await Self.catalog([
            Self.claude([]), ModelListingStub(id: .openAI, result: .success([ModelInfo(id: "gpt-5", name: "gpt-5")]))
        ])
        #expect(catalog.adjusted(.standard) == .standard)
        let openAIOnly = await Self.catalog([
            ModelListingStub(id: .claude, result: .failure(.missingAPIKey)),
            ModelListingStub(id: .openAI, result: .success([ModelInfo(id: "gpt-5", name: "gpt-5")]))
        ])
        #expect(openAIOnly.adjusted(.standard) == ModelChoice(provider: .openAI, model: "gpt-5"))
        #expect(openAIOnly.adjusted(ModelChoice(provider: .openAI, model: "gpt-5")) == ModelChoice(provider: .openAI, model: "gpt-5"))
    }

    @Test func effortsTheModelRejectsGiveWayToTheRecommendedOne() async {
        let haiku = ModelInfo(
            id: "claude-haiku-5-5", name: "Claude Haiku 5.5", effort: EffortSupport(levels: [.low, .medium], recommended: .low))
        let catalog = await Self.catalog([Self.claude([haiku])])
        let accepted = ModelChoice(provider: .claude, model: "claude-haiku-5-5", effort: .medium)
        #expect(catalog.adjusted(accepted) == accepted)
        #expect(catalog.adjusted(ModelChoice(provider: .claude, model: "claude-haiku-5-5", effort: .off)) == .standard)
    }

    @Test func unlistedModelGivesWayToThePreferredModel() async {
        let catalog = await Self.catalog([Self.claude([Self.opus, Self.haiku])])
        #expect(catalog.adjusted(ModelChoice(provider: .claude, model: "claude-2")) == .standard)
        #expect(
            catalog.adjusted(ModelChoice(provider: .claude, model: "claude-opus-5-5")) == ModelChoice(provider: .claude, model: "claude-opus-5-5"))
        let unreachable = await Self.catalog([ModelListingStub(id: .claude, result: .failure(.networkUnavailable))])
        #expect(unreachable.adjusted(ModelChoice(provider: .claude, model: "claude-2")) == ModelChoice(provider: .claude, model: "claude-2"))
    }
}
