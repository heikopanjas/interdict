import AppKit
import Testing

@testable import Interdict

/// The lookup window taking the Typography settings.
@MainActor
struct TypographyApplicationTests {
    let test = TestEnvironment()

    func large() -> TypographySettings {
        var settings = TypographySettings()
        settings.textSize = .extraLarge
        settings.readingFont = .georgia
        return settings
    }

    @Test func windowStartsWithTheSavedTypography() {
        self.test.preferences.typographySettings = self.large()
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        #expect(controller.typography.settings == self.large())
        #expect(controller.termView.font?.familyName == "Georgia")
    }

    @Test func newTypographyRestylesTheInputAndItsHeight() throws {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.termView.setText("yield")
        let before = controller.termView.heightForVisibleLines
        self.test.preferences.typographySettings = self.large()
        controller.applyTypography()
        #expect(controller.termView.heightForVisibleLines > before)
        let storedFont = try #require(controller.termView.textStorage?.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        #expect(storedFont.pointSize == 26)
        #expect(controller.termView.placeholderLabel.font?.pointSize == 26)
    }

    @Test func newTypographyRedrawsTheHint() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.showManualEntry(.manualEntry)
        self.test.preferences.typographySettings = self.large()
        controller.applyTypography()
        let font = controller.resultsView.textStorage?.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        #expect(font?.pointSize == 13 * 1.3)
    }

    @Test func newTypographyRedrawsTheResults() async {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        self.test.preferences.typographySettings = self.large()
        controller.applyTypography()
        let font = controller.resultsView.attributedString().attributes(of: "Rendite")?[.font] as? NSFont
        #expect(font?.familyName == "Georgia")
        #expect(
            controller.languageSelector.sourcePopUp.itemArray.first?.attributedTitle?.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
                == NSFont.systemFont(ofSize: 13, weight: .semibold))
    }

    @Test func newTypographyBeforeAnythingShowsDrawsNothing() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.applyTypography()
        #expect(controller.resultsView.string.isEmpty == true)
    }

    @Test func typographyTabRestylesTheOpenWindow() throws {
        let delegate = AppDelegate(environment: self.test.environment)
        defer { delegate.lookupWindow.window.close() }
        let pane = try #require(delegate.settingsWindow.panes[2] as? TypographySettingsViewController)
        _ = pane.view
        pane.textSizePopUp.selectItem(withTitle: "Extra Large")
        pane.settingChanged(pane.textSizePopUp)
        #expect(delegate.lookupWindow.typography.settings.textSize == .extraLarge)
    }
}
