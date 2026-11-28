import AppKit

/// Styles the hint shown while the lookup window waits for manual input.
@MainActor
internal struct HintFormatter {
    internal let typography: Typography

    internal func format(_ hint: LookupHint) -> NSAttributedString {
        let text = NSMutableAttributedString()
        var runs = [TextRun(text: Self.message(for: hint), attributes: self.typography.attributes(for: .status))]
        if let action = Self.action(for: hint) {
            runs.append(TextRun(text: " ", attributes: self.typography.attributes(for: .status)))
            runs.append(self.actionRun(action))
        }
        text.appendParagraph(runs)
        return text
    }

    private func actionRun(_ action: ResultsAction) -> TextRun {
        var attributes = self.typography.attributes(for: .action)
        attributes[.link] = action.link
        return TextRun(text: action.title, attributes: attributes)
    }

    private static func action(for hint: LookupHint) -> ResultsAction? {
        switch hint {
            case .manualEntry:
                return nil
            case .noSelection:
                return nil
            case .permissionDenied:
                return .openAccessibilitySettings
            case .unreadableSelection:
                return .openSettings
            case .copyFailed:
                return nil
            case .emptyInput:
                return nil
        }
    }

    private static func message(for hint: LookupHint) -> String {
        switch hint {
            case .manualEntry:
                return String(localized: "Type or paste a word or phrase and press Return.")
            case .noSelection:
                return String(localized: "No text was selected. Type or paste a word or phrase and press Return.")
            case .permissionDenied:
                return String(
                    localized: "Interdict needs Accessibility access to read selected text. Until then, type or paste it and press Return.")
            case .unreadableSelection:
                return String(
                    localized:
                        "This app does not share its selection with Interdict. Type or paste it and press Return, or let Interdict copy selections."
                )
            case .copyFailed:
                return String(localized: "Interdict could neither read nor copy the selection in this app. Type or paste it and press Return.")
            case .emptyInput:
                return String(localized: "Type a word or phrase first.")
        }
    }
}
