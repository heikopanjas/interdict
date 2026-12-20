import AppKit
import Testing

@testable import Interdict

/// The language selector in the lookup window's title bar.
@MainActor
struct LanguageSelectorTests {
    let test = TestEnvironment()

    func makeSelector() -> LanguageSelector {
        return LanguageSelector(preferences: self.test.preferences, typography: Typography())
    }

    @Test func titlesShowTheStoredLanguagesInLabelCapitals() throws {
        self.test.preferences.sourceLanguage = .german
        self.test.preferences.translationLanguage = .english
        let selector = self.makeSelector()
        #expect(selector.sourcePopUp.itemArray.first?.attributedTitle?.string == "GERMAN")
        #expect(selector.translationPopUp.itemArray.first?.attributedTitle?.string == "ENGLISH")
        let title = try #require(selector.sourcePopUp.itemArray.first?.attributedTitle)
        let attributes = title.attributes(at: 0, effectiveRange: nil)
        #expect((attributes[.font] as? NSFont)?.pointSize == 10)
        #expect(attributes[.foregroundColor] as? NSColor == .controlAccentColor)
        #expect(attributes[.kern] as? CGFloat == Typography.labelTracking)
        #expect(selector.arrowButton.attributedTitle.string == LanguageSelector.arrow)
        #expect(selector.arrowButton.accessibilityLabel() == "Swap Languages")
        #expect(selector.views == [selector.sourcePopUp, selector.arrowButton, selector.translationPopUp])
    }

    @Test func menusListTheLanguagesWithTheCurrentOneChecked() {
        let selector = self.makeSelector()
        for popUp in [selector.sourcePopUp, selector.translationPopUp] {
            #expect(popUp.pullsDown == true)
            #expect(popUp.isBordered == false)
            #expect((popUp.cell as? NSPopUpButtonCell)?.arrowPosition == NSPopUpButton.ArrowPosition.noArrow)
        }
        #expect(selector.sourcePopUp.itemArray.dropFirst().map(\.title) == SourceLanguage.allCases.map(\.displayName))
        #expect(selector.sourcePopUp.itemArray.dropFirst().filter { $0.state == .on }.map(\.title) == ["Any Language"])
        #expect(selector.translationPopUp.itemArray.dropFirst().map(\.title) == Language.allCases.map(\.displayName))
        #expect(selector.translationPopUp.itemArray.dropFirst().filter { $0.state == .on }.map(\.title) == ["German"])
        #expect(selector.sourcePopUp.accessibilityLabel() == "Source Language")
        #expect(selector.translationPopUp.accessibilityLabel() == "Translate Into")
    }

    @Test func choicesAreSavedAndShown() {
        let selector = self.makeSelector()
        var changes = 0
        selector.onChange = { changes += 1 }
        selector.sourcePopUp.selectItem(withTitle: "English")
        selector.sourceLanguageChosen(selector.sourcePopUp)
        selector.translationPopUp.selectItem(withTitle: "Japanese")
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(self.test.preferences.sourceLanguage == .english)
        #expect(self.test.preferences.translationLanguage == .japanese)
        #expect(selector.sourcePopUp.itemArray.first?.attributedTitle?.string == "ENGLISH")
        #expect(selector.translationPopUp.itemArray.dropFirst().filter { $0.state == .on }.map(\.title) == ["Japanese"])
        #expect(changes == 2)
    }

    @Test func arrowSwapsSpecificLanguages() {
        self.test.preferences.sourceLanguage = .german
        self.test.preferences.translationLanguage = .english
        self.test.preferences.explanationLanguage = .english
        let selector = self.makeSelector()
        var changes = 0
        selector.onChange = { changes += 1 }
        #expect(selector.arrowButton.isEnabled == true)
        #expect(selector.arrowButton.attributedTitle.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == .controlAccentColor)
        selector.swapLanguages(selector.arrowButton)
        #expect(self.test.preferences.sourceLanguage == .english)
        #expect(self.test.preferences.translationLanguage == .german)
        // Explanations keep the language set in Settings.
        #expect(self.test.preferences.explanationLanguage == .english)
        #expect(selector.sourcePopUp.itemArray.first?.attributedTitle?.string == "ENGLISH")
        #expect(selector.translationPopUp.itemArray.first?.attributedTitle?.string == "GERMAN")
        #expect(changes == 1)
    }

    @Test func anyLanguageCannotBeSwapped() {
        let selector = self.makeSelector()
        #expect(selector.sourcePopUp.itemArray.first?.attributedTitle?.string == "ANY LANGUAGE")
        #expect(selector.arrowButton.isEnabled == false)
        #expect(
            selector.arrowButton.attributedTitle.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == .secondaryLabelColor)
        selector.swapLanguages(nil)
        #expect(self.test.store.writtenKeys.isEmpty == true)
    }

    @Test func titleItemChangesNothing() {
        let selector = self.makeSelector()
        selector.sourcePopUp.selectItem(at: 0)
        selector.sourceLanguageChosen(selector.sourcePopUp)
        selector.translationPopUp.selectItem(at: 0)
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(self.test.store.writtenKeys.isEmpty == true)
    }

    @Test func windowShowsTheSelectorLeftOfTheGear() throws {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        let stack = try #require(controller.titlebarAccessory.view.subviews.first as? NSStackView)
        #expect(stack.arrangedSubviews == controller.languageSelector.views + [controller.settingsButton])
        #expect(controller.window.titlebarAccessoryViewControllers.contains(controller.titlebarAccessory) == true)
        // "ANY LANGUAGE" is wider than "GERMAN", so the accessory shrinks with the choice.
        let wide = controller.titlebarAccessory.view.frame.width
        controller.languageSelector.sourcePopUp.selectItem(withTitle: "German")
        controller.languageSelector.sourceLanguageChosen(controller.languageSelector.sourcePopUp)
        #expect(controller.titlebarAccessory.view.frame.width < wide)
    }

    @Test func changingALanguageLooksShownResultsUpAgain() async {
        self.test.preferences.explanationLanguage = .german
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        #expect(controller.showsResults == true)
        #expect(controller.coordinator.state?.request.translationLanguage == .german)
        let selector = controller.languageSelector
        selector.translationPopUp.selectItem(withTitle: "English")
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(controller.coordinator.state?.request.translationLanguage == .english)
        #expect(controller.coordinator.state?.request.explanationLanguage == .german)
        #expect(controller.coordinator.state?.request.input.text == "yield")
    }

    @Test func explanationsFollowTheChosenTranslationLanguage() async {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        #expect(controller.coordinator.state?.request.explanationLanguage == .german)
        let selector = controller.languageSelector
        selector.translationPopUp.selectItem(withTitle: "English")
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(controller.coordinator.state?.request.explanationLanguage == .english)
        #expect(self.test.preferences.explanationLanguage == .sameAsTranslation)
    }

    @Test func placeholderFollowsTheSourceLanguage() {
        self.test.preferences.translationLanguage = .english
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        // Any Language shows English.
        #expect(controller.termView.placeholderLabel.stringValue == "Word or phrase")
        let selector = controller.languageSelector
        selector.sourcePopUp.selectItem(withTitle: "German")
        selector.sourceLanguageChosen(selector.sourcePopUp)
        #expect(controller.termView.placeholderLabel.stringValue == "Wort oder Wendung")
        // The translation language plays no part.
        selector.translationPopUp.selectItem(withTitle: "Japanese")
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(controller.termView.placeholderLabel.stringValue == "Wort oder Wendung")
        // Swapping makes Japanese the source language.
        selector.swapLanguages(selector.arrowButton)
        #expect(controller.termView.placeholderLabel.stringValue == "単語またはフレーズ")
        // A change in Settings shows when the window opens.
        self.test.preferences.sourceLanguage = .specific(.dutch)
        controller.showManualEntry(.manualEntry)
        #expect(controller.termView.placeholderLabel.stringValue == "Woord of zinsdeel")
        #expect(controller.termView.accessibilityLabel() == "Word or phrase")
    }

    @Test func changingALanguageDuringManualEntryLooksNothingUp() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.showManualEntry(.manualEntry)
        controller.termView.setText("yield")
        let selector = controller.languageSelector
        selector.translationPopUp.selectItem(withTitle: "English")
        selector.translationLanguageChosen(selector.translationPopUp)
        #expect(controller.showsResults == false)
        #expect(controller.coordinator.state == nil)
    }

    @Test func openingTheWindowShowsLanguagesChangedInSettings() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        self.test.preferences.translationLanguage = .english
        controller.showManualEntry(.manualEntry)
        #expect(controller.languageSelector.translationPopUp.itemArray.first?.attributedTitle?.string == "ENGLISH")
    }
}
