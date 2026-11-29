import AppKit
import Testing

@testable import Interdict

@MainActor
struct TypographySettingsViewControllerTests {
    let test = TestEnvironment()

    func makeController() -> TypographySettingsViewController {
        let controller = TypographySettingsViewController(preferences: self.test.preferences)
        _ = controller.view
        return controller
    }

    @Test func paneIsNamedAndArchivesAreRefused() {
        #expect(TypographySettingsViewController(coder: NSCoder()) == nil)
        #expect(self.makeController().paneTitle == "Typography")
        #expect(self.makeController().paneSymbolName == "textformat")
    }

    @Test func controlsShowTheStandardSettings() {
        let controller = self.makeController()
        #expect(
            controller.popUps.map(\.titleOfSelectedItem) == [
                "New York", "Medium", "Medium", "Lining", "Normal", "Normal", "Normal", "Left"
            ])
        #expect(controller.readingFontPopUp.itemTitles == ReadingFont.allCases.map(\.displayName))
        #expect(controller.hyphenationCheckbox.state == .on)
        #expect(controller.ligaturesCheckbox.state == .on)
        #expect(controller.restoreDefaultsButton.isEnabled == false)
    }

    @Test func fontMenuShowsEachFontInItself() throws {
        let controller = self.makeController()
        let georgia = try #require(controller.readingFontPopUp.item(withTitle: "Georgia")?.attributedTitle)
        #expect((georgia.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)?.familyName == "Georgia")
    }

    @Test func changesAreSavedShownAndReported() {
        let controller = self.makeController()
        var changes = 0
        controller.onChange = { changes += 1 }
        controller.readingFontPopUp.selectItem(withTitle: "Charter")
        controller.textSizePopUp.selectItem(withTitle: "Large")
        controller.alignmentPopUp.selectItem(withTitle: "Justified")
        controller.characterSpacingPopUp.selectItem(withTitle: "Wide")
        controller.ligaturesCheckbox.state = .off
        controller.settingChanged(controller.textSizePopUp)

        let saved = self.test.preferences.typographySettings
        #expect(saved.readingFont == .charter)
        #expect(saved.textSize == .large)
        #expect(saved.alignment == .justified)
        #expect(saved.characterSpacing == .wide)
        #expect(saved.ligatures == false)
        #expect(saved.hyphenation == true)
        #expect(changes == 1)
        #expect(controller.restoreDefaultsButton.isEnabled == true)
        let input = controller.previewView.attributedString().attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        #expect(input?.familyName == "Charter")
        #expect(input?.pointSize == 20 * 1.15)
    }

    @Test func restoreDefaultsBringsBackTheStandardLook() {
        self.test.preferences.typographySettings = PreferencesTests.changedTypography
        let controller = self.makeController()
        var changes = 0
        controller.onChange = { changes += 1 }
        #expect(controller.readingFontPopUp.titleOfSelectedItem == "Charter")
        controller.restoreDefaults(controller.restoreDefaultsButton)
        #expect(self.test.preferences.typographySettings == .standard)
        #expect(controller.readingFontPopUp.titleOfSelectedItem == "New York")
        #expect(controller.hyphenationCheckbox.state == .on)
        #expect(controller.restoreDefaultsButton.isEnabled == false)
        #expect(changes == 1)
    }

    @Test func menusWithoutSelectionKeepTheSavedChoice() {
        self.test.preferences.typographySettings = PreferencesTests.changedTypography
        let controller = self.makeController()
        for popUp in controller.popUps {
            popUp.removeAllItems()
        }
        controller.hyphenationCheckbox.state = .off
        controller.ligaturesCheckbox.state = .off
        controller.settingChanged(nil)
        #expect(self.test.preferences.typographySettings == PreferencesTests.changedTypography)
    }

    @Test func previewShowsTheSampleLookup() {
        let preview = TypographySettingsViewController.preview(in: Typography()).string
        #expect(preview.hasPrefix("yield\n") == true)
        #expect(preview.contains("Rendite") == true)
        #expect(preview.contains("Ernte") == true)
    }

    @Test func refreshWaitsForTheView() {
        let controller = TypographySettingsViewController(preferences: self.test.preferences)
        controller.refresh()
        #expect(controller.isViewLoaded == false)
    }
}
