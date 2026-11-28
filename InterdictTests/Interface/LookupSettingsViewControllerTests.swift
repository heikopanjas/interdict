import AppKit
import Foundation
import Testing

@testable import Interdict

@MainActor
struct LookupSettingsViewControllerTests {
    let test = TestEnvironment()

    func makeController() -> LookupSettingsViewController {
        let controller = LookupSettingsViewController(preferences: self.test.preferences)
        _ = controller.view
        return controller
    }

    @Test func archivedControllersAreNotSupported() {
        #expect(LookupSettingsViewController(coder: NSCoder()) == nil)
        #expect(self.makeController().paneTitle == "Lookup")
        #expect(self.makeController().paneSymbolName == "text.magnifyingglass")
    }

    @Test func defaultsAreSelected() {
        let controller = self.makeController()
        #expect(controller.translationProviderPopUp.titleOfSelectedItem == "Claude")
        #expect(controller.definitionProviderPopUp.titleOfSelectedItem == "Claude")
        #expect(controller.sourceLanguagePopUp.titleOfSelectedItem == "Automatic")
        #expect(controller.translationLanguagePopUp.titleOfSelectedItem == "German")
        #expect(controller.explanationLanguagePopUp.titleOfSelectedItem == "German")
        #expect(controller.dictionaryNote.isHidden == true)
    }

    @Test func changesAreSavedRightAway() {
        let controller = self.makeController()
        controller.definitionProviderPopUp.selectItem(withTitle: "macOS Dictionary (Local)")
        controller.definitionProviderChanged(controller.definitionProviderPopUp)
        controller.sourceLanguagePopUp.selectItem(withTitle: "English")
        controller.sourceLanguageChanged(controller.sourceLanguagePopUp)
        controller.translationLanguagePopUp.selectItem(withTitle: "English")
        controller.translationLanguageChanged(controller.translationLanguagePopUp)
        controller.explanationLanguagePopUp.selectItem(withTitle: "English")
        controller.explanationLanguageChanged(controller.explanationLanguagePopUp)
        controller.translationProviderPopUp.selectItem(withTitle: "Claude")
        controller.translationProviderChanged(controller.translationProviderPopUp)

        #expect(self.test.preferences.definitionProvider == .macOSDictionary)
        #expect(self.test.preferences.sourceLanguage == .english)
        #expect(self.test.preferences.translationLanguage == .english)
        #expect(self.test.preferences.explanationLanguage == .english)
        #expect(self.test.preferences.translationProvider == .claude)
        #expect(controller.dictionaryNote.isHidden == false)
    }

    @Test func emptySelectionChangesNothing() {
        let controller = self.makeController()
        for popUp in [
            controller.translationProviderPopUp, controller.definitionProviderPopUp, controller.sourceLanguagePopUp,
            controller.translationLanguagePopUp,
            controller.explanationLanguagePopUp
        ] {
            popUp.removeAllItems()
        }
        controller.translationProviderChanged(controller.translationProviderPopUp)
        controller.definitionProviderChanged(controller.definitionProviderPopUp)
        controller.sourceLanguageChanged(controller.sourceLanguagePopUp)
        controller.translationLanguageChanged(controller.translationLanguagePopUp)
        controller.explanationLanguageChanged(controller.explanationLanguagePopUp)
        #expect(self.test.store.writtenKeys.isEmpty == true)
    }

    @Test func unknownStoredProviderSelectsTheDefault() {
        self.test.store.set("deepl", forKey: Preferences.Key.translationProvider.rawValue)
        #expect(self.makeController().translationProviderPopUp.titleOfSelectedItem == "Claude")
    }
}
