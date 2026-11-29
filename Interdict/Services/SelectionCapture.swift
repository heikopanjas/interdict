import Foundation

/// Determines the text to look up: when the user allows it, the selection through Accessibility and a ⌘C copy, then, when the
/// user allows it, the text already on the clipboard.
@MainActor
internal struct SelectionCapture {
    internal let source: any SelectionSource
    internal let copier: any SelectionCopying
    internal let clipboard: any PasteboardAccessing
    internal let preferences: Preferences

    internal func capture() async -> SelectionResult {
        // Without permission to read selections, Interdict touches neither Accessibility nor the keyboard. The clipboard, which the
        // user filled on purpose, may still stand in.
        guard self.preferences.readsSelectedText == true else {
            DiagnosticLog.selection.notice(
                "Reading selections is off, clipboard fallback \(self.preferences.usesClipboardAsFallback, privacy: .public)")
            return self.clipboardText(instead: .noSelection)
        }
        let accessibilityResult = await self.source.captureSelection()
        DiagnosticLog.selection.notice(
            "Accessibility result: \(accessibilityResult.diagnosticName, privacy: .public), copy fallback \(self.preferences.copiesSelectionAsFallback, privacy: .public), clipboard fallback \(self.preferences.usesClipboardAsFallback, privacy: .public)"
        )
        let result = await self.copyIfHidden(accessibilityResult)
        if case .text = result {
            return result
        }
        return self.clipboardText(instead: result)
    }

    /// Apps that hide their selection report it as missing or unreadable, so only those results try the copy.
    internal static func mayHideSelection(_ result: SelectionResult) -> Bool {
        switch result {
            case .text:
                return false
            case .permissionDenied:
                return false
            case .noSelection:
                return true
            case .unreadable:
                return true
            case .copyFailed:
                return false
        }
    }

    /// The clipboard stands in whenever no selection could be determined, except without Accessibility access, where
    /// the hint asking for that access matters more.
    internal static func mayUseClipboard(_ result: SelectionResult) -> Bool {
        switch result {
            case .text:
                return false
            case .permissionDenied:
                return false
            case .noSelection:
                return true
            case .unreadable:
                return true
            case .copyFailed:
                return true
        }
    }

    private func copyIfHidden(_ result: SelectionResult) async -> SelectionResult {
        guard self.preferences.copiesSelectionAsFallback == true else {
            return result
        }
        guard Self.mayHideSelection(result) == true else {
            return result
        }
        guard let copied = await self.copier.copySelection() else {
            return Self.failure(after: result)
        }
        if copied.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            return Self.failure(after: result)
        }
        return .text(copied)
    }

    private func clipboardText(instead result: SelectionResult) -> SelectionResult {
        guard self.preferences.usesClipboardAsFallback == true else {
            return result
        }
        guard Self.mayUseClipboard(result) == true else {
            return result
        }
        guard let text = self.clipboard.string(forType: .string) else {
            return result
        }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            return result
        }
        DiagnosticLog.selection.notice("Clipboard fallback: used the clipboard text")
        return .text(text)
    }

    private static func failure(after result: SelectionResult) -> SelectionResult {
        return (result == .unreadable) ? .copyFailed : result
    }
}
