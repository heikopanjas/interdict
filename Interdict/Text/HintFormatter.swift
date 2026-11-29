import AppKit

/// Styles the hint shown while the lookup window waits for manual input.
@MainActor
internal struct HintFormatter {
    internal let typography: Typography

    /// The hint for a situation. A missing selection needs none, because the empty window already asks for input.
    internal func format(_ hint: LookupHint) -> NSAttributedString {
        let text = NSMutableAttributedString()
        let action = Self.action(for: hint)
        guard let message = Self.message(for: hint) else {
            return text
        }
        var runs = [TextRun(text: message, attributes: self.typography.attributes(for: .status))]
        if let action = action {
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

    /// The hint text. Nothing selected is a normal situation, whether Interdict found no selection or could not copy one, so it
    /// gets no text: the empty window already asks for input.
    private static func message(for hint: LookupHint) -> String? {
        switch hint {
            case .manualEntry:
                return String(localized: "Type or paste a word or phrase and press Return.")
            case .noSelection:
                return nil
            case .permissionDenied:
                return String(
                    localized: "Interdict needs Accessibility access to read selected text. Until then, type or paste it and press Return.")
            case .unreadableSelection:
                return String(
                    localized:
                        "This app does not share its selection with Interdict. Type or paste it and press Return, or let Interdict copy selections."
                )
            case .copyFailed:
                return nil
            case .emptyInput:
                return String(localized: "Type a word or phrase first.")
        }
    }
}
