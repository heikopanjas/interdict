import AppKit
import Foundation
import Testing

@testable import Interdict

@MainActor
struct LookupSettingsViewControllerTests {
    let test = TestEnvironment()

    nonisolated static let claude = ModelListingStub(
        id: .claude,
        result: .success([ModelInfo(id: "claude-haiku-5-5", name: "Claude Haiku 5.5"), ModelInfo(id: "claude-opus-5-5", name: "Claude Opus 5.5")]),
        defaultModel: "claude-haiku-5-5")
    nonisolated static let openAI = ModelListingStub(
        id: .openAI, result: .success([ModelInfo(id: "gpt-a", name: "gpt-a"), ModelInfo(id: "gpt-b", name: "gpt-b")]))
    nonisolated static let openAIWithoutKey = ModelListingStub(id: .openAI, result: .failure(.missingAPIKey))
    nonisolated static let listings: [any ModelListing] = [Self.claude, Self.openAI]

    func makeController(listings: [any ModelListing] = []) -> LookupSettingsViewController {
        let controller = LookupSettingsViewController(preferences: self.test.preferences, catalog: ModelCatalog(listings: listings))
        _ = controller.view
        return controller
    }

    func loadedController(listings: [any ModelListing] = Self.listings) async -> LookupSettingsViewController {
        let controller = self.makeController(listings: listings)
        await controller.reloadModels().value
        return controller
    }

    static func titles(of popUp: NSPopUpButton) -> [String] {
        return popUp.itemArray.map(\.title)
    }

    static func enabledTitles(of popUp: NSPopUpButton) -> [String] {
        return popUp.itemArray.filter(\.isEnabled).map(\.title)
    }

    @Test func archivedControllersAreNotSupported() {
        #expect(LookupSettingsViewController(coder: NSCoder()) == nil)
        #expect(self.makeController().paneTitle == "Lookup")
        #expect(self.makeController().paneSymbolName == "text.magnifyingglass")
    }

    @Test func defaultsAreSelectedBeforeTheModelsLoad() {
        let controller = self.makeController()
        for picker in [controller.termPicker, controller.passagePicker] {
            #expect(Self.titles(of: picker.providerPopUp) == ["Claude", "OpenAI"])
            #expect(Self.enabledTitles(of: picker.providerPopUp) == ["Claude", "OpenAI"])
            #expect(picker.providerPopUp.titleOfSelectedItem == "Claude")
            #expect(picker.modelPopUp.titleOfSelectedItem == "claude-haiku-5-5")
        }
        #expect(controller.sourceLanguagePopUp.titleOfSelectedItem == "Any Language")
        #expect(controller.translationLanguagePopUp.titleOfSelectedItem == "German")
        #expect(Self.titles(of: controller.explanationLanguagePopUp) == ExplanationLanguage.allCases.map(\.displayName))
        #expect(controller.explanationLanguagePopUp.titleOfSelectedItem == "Same as Translation")
    }

    @Test func modelMenuListsOnlyTheChosenProvidersModels() async {
        let controller = await self.loadedController()
        let picker = controller.termPicker
        #expect(Self.titles(of: picker.modelPopUp) == ["Claude Haiku 5.5", "Claude Opus 5.5"])
        #expect(picker.modelPopUp.titleOfSelectedItem == "Claude Haiku 5.5")
        #expect(Self.enabledTitles(of: picker.providerPopUp) == ["Claude", "OpenAI"])
    }

    @Test func choosingAProviderStartsWithItsPreferredModel() async {
        let controller = await self.loadedController()
        let picker = controller.termPicker
        picker.providerPopUp.selectItem(withTitle: "OpenAI")
        picker.providerChanged(picker.providerPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-a"))
        #expect(Self.titles(of: picker.modelPopUp) == ["gpt-a", "gpt-b"])
        picker.modelPopUp.selectItem(withTitle: "gpt-b")
        picker.modelChanged(picker.modelPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-b"))
        picker.providerChanged(picker.providerPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-b"))
        #expect(self.test.preferences.passageModel == .standard)
    }

    nonisolated static let reasoning = ModelListingStub(
        id: .openAI,
        result: .success([
            ModelInfo(id: "gpt-a", name: "gpt-a", effort: EffortSupport(levels: [.off, .low, .medium], recommended: .low)),
            ModelInfo(id: "gpt-b", name: "gpt-b", effort: EffortSupport(levels: [.low, .medium], recommended: .medium)),
            ModelInfo(id: "gpt-c", name: "gpt-c")
        ]))

    @Test func effortMenuFollowsTheModelAndSavesTheChoice() async {
        self.test.preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-a")
        let controller = await self.loadedController(listings: [Self.claude, Self.reasoning])
        let picker = controller.termPicker
        #expect(Self.titles(of: picker.effortPopUp) == ["Recommended (Low)", "None", "Low", "Medium"])
        #expect(picker.effortPopUp.titleOfSelectedItem == "Recommended (Low)")
        #expect(picker.effortPopUp.isEnabled == true)

        picker.effortPopUp.selectItem(withTitle: "None")
        picker.effortChanged(picker.effortPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-a", effort: .off))
        #expect(picker.effortPopUp.titleOfSelectedItem == "None")
        #expect(self.test.preferences.passageModel == .standard)

        // Choosing the same model again keeps the effort, another model starts with its recommended one.
        picker.modelChanged(picker.modelPopUp)
        #expect(self.test.preferences.termModel.effort == .off)
        picker.modelPopUp.selectItem(withTitle: "gpt-b")
        picker.modelChanged(picker.modelPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-b"))
        #expect(Self.titles(of: picker.effortPopUp) == ["Recommended (Medium)", "Low", "Medium"])

        picker.effortPopUp.selectItem(withTitle: "Low")
        picker.effortChanged(picker.effortPopUp)
        picker.effortPopUp.selectItem(withTitle: "Recommended (Medium)")
        picker.effortChanged(picker.effortPopUp)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-b"))
    }

    @Test func modelsWithoutEffortsDisableTheEffortMenu() async {
        self.test.preferences.passageModel = ModelChoice(provider: .openAI, model: "gpt-c")
        let controller = await self.loadedController(listings: [Self.claude, Self.reasoning])
        #expect(Self.titles(of: controller.passagePicker.effortPopUp) == ["Model Default"])
        #expect(controller.passagePicker.effortPopUp.isEnabled == false)
    }

    @Test func chosenEffortShowsBeforeTheModelsLoad() {
        self.test.preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-a", effort: .medium)
        let controller = self.makeController()
        #expect(Self.titles(of: controller.termPicker.effortPopUp) == ["Recommended", "Medium"])
        #expect(controller.termPicker.effortPopUp.titleOfSelectedItem == "Medium")
        #expect(Self.titles(of: controller.passagePicker.effortPopUp) == ["Recommended"])
        #expect(controller.passagePicker.effortPopUp.isEnabled == false)
    }

    @Test func passagePickerSavesThePassageModel() async {
        let controller = await self.loadedController()
        let picker = controller.passagePicker
        picker.modelPopUp.selectItem(withTitle: "Claude Opus 5.5")
        picker.modelChanged(picker.modelPopUp)
        #expect(self.test.preferences.passageModel == ModelChoice(provider: .claude, model: "claude-opus-5-5"))
        #expect(self.test.preferences.termModel == .standard)
    }

    @Test func onlyStoredKeyChoosesItsProvider() async {
        let controller = await self.loadedController(listings: [
            ModelListingStub(id: .claude, result: .failure(.missingAPIKey), defaultModel: "claude-haiku-5-5"), Self.openAI
        ])
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-a"))
        #expect(self.test.preferences.passageModel == ModelChoice(provider: .openAI, model: "gpt-a"))
        #expect(controller.termPicker.providerPopUp.titleOfSelectedItem == "OpenAI")
        #expect(Self.enabledTitles(of: controller.termPicker.providerPopUp) == ["OpenAI"])
    }

    @Test func unsuitableStoredModelIsReplaced() async {
        self.test.preferences.passageModel = ModelChoice(provider: .claude, model: "claude-2")
        let controller = await self.loadedController()
        #expect(self.test.preferences.passageModel == .standard)
        #expect(controller.passagePicker.modelPopUp.titleOfSelectedItem == "Claude Haiku 5.5")
    }

    @Test func listsLoadWhileTheTabIsHidden() async {
        let controller = LookupSettingsViewController(
            preferences: self.test.preferences,
            catalog: ModelCatalog(listings: [ModelListingStub(id: .claude, result: .failure(.missingAPIKey)), Self.openAI]))
        await controller.reloadModels().value
        #expect(controller.isViewLoaded == false)
        #expect(self.test.preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-a"))
        #expect(controller.termPicker.modelPopUp.numberOfItems == 0)
    }

    @Test(arguments: [
        ([any ModelListing](), "Loading models…"),
        ([Self.claude, Self.openAIWithoutKey], "Save an API key first"),
        ([Self.claude, ModelListingStub(id: .openAI, result: .success([]))], "No suitable models")
    ])
    func emptyModelMenuSaysWhy(listings: [any ModelListing], placeholder: String) async {
        self.test.preferences.termModel = ModelChoice(provider: .openAI, model: "")
        let controller = self.makeController(listings: listings)
        if listings.isEmpty == false {
            await controller.reloadModels().value
            self.test.preferences.termModel = ModelChoice(provider: .openAI, model: "")
            controller.refresh()
        }
        #expect(Self.titles(of: controller.termPicker.modelPopUp) == [placeholder])
        #expect(controller.termPicker.modelPopUp.itemArray.first?.isEnabled == false)
    }

    @Test func languageChangesAreSavedRightAway() {
        let controller = self.makeController()
        controller.sourceLanguagePopUp.selectItem(withTitle: "English")
        controller.sourceLanguageChanged(controller.sourceLanguagePopUp)
        controller.translationLanguagePopUp.selectItem(withTitle: "English")
        controller.translationLanguageChanged(controller.translationLanguagePopUp)
        controller.explanationLanguagePopUp.selectItem(withTitle: "English")
        controller.explanationLanguageChanged(controller.explanationLanguagePopUp)
        #expect(self.test.preferences.sourceLanguage == .english)
        #expect(self.test.preferences.translationLanguage == .english)
        #expect(self.test.preferences.explanationLanguage == .english)
        controller.explanationLanguagePopUp.selectItem(withTitle: "Same as Translation")
        controller.explanationLanguageChanged(controller.explanationLanguagePopUp)
        #expect(self.test.preferences.explanationLanguage == .sameAsTranslation)
        #expect(controller.explanationLanguagePopUp.titleOfSelectedItem == "Same as Translation")
    }

    @Test func emptySelectionChangesNothing() {
        let controller = self.makeController()
        let handlers: [(NSPopUpButton, (NSPopUpButton) -> Void)] = [
            (controller.termPicker.providerPopUp, controller.termPicker.providerChanged),
            (controller.termPicker.modelPopUp, controller.termPicker.modelChanged),
            (controller.termPicker.effortPopUp, controller.termPicker.effortChanged),
            (controller.sourceLanguagePopUp, controller.sourceLanguageChanged),
            (controller.translationLanguagePopUp, controller.translationLanguageChanged),
            (controller.explanationLanguagePopUp, controller.explanationLanguageChanged)
        ]
        for (popUp, handler) in handlers {
            popUp.removeAllItems()
            handler(popUp)
        }
        #expect(self.test.store.writtenKeys.isEmpty == true)
    }

    @Test func refreshWaitsForTheView() {
        let controller = LookupSettingsViewController(preferences: self.test.preferences, catalog: ModelCatalog(listings: []))
        controller.refresh()
        #expect(controller.isViewLoaded == false)
        #expect(controller.termPicker.modelPopUp.numberOfItems == 0)
    }

    @Test func unknownStoredModelSelectsTheDefault() {
        self.test.store.set("deepl:model", forKey: Preferences.Key.termModel.rawValue)
        #expect(self.makeController().termPicker.modelPopUp.titleOfSelectedItem == "claude-haiku-5-5")
    }
}
