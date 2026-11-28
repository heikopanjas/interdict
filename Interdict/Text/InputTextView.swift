import AppKit

/// A TextKit 2 input view for plain text that submits on Return, moves focus on Tab, and shows a placeholder while empty.
@MainActor
internal final class InputTextView: NSTextView {
    internal weak var inputDelegate: (any InputTextViewDelegate)?
    internal let placeholderLabel = NSTextField(labelWithString: "")

    /// Creates an input view for a text role that uses TextKit 2.
    internal static func make(role: TextRole, placeholder: String, typography: Typography) -> InputTextView {
        let view = InputTextView(usingTextLayoutManager: true)
        view.isRichText = false
        view.importsGraphics = false
        view.allowsUndo = true
        view.drawsBackground = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.font = typography.fonts.font(for: role)
        view.typingAttributes = typography.attributes(for: role)
        view.textContainerInset = NSSize(width: Typography.contentInsets.width, height: Typography.paragraphSpacing)
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.textContainer?.widthTracksTextView = true
        view.setAccessibilityPlaceholderValue(placeholder)
        view.installPlaceholder(placeholder, font: typography.fonts.font(for: role))
        return view
    }

    /// Only plain text can be pasted or dropped in, whatever the pasteboard also offers.
    override internal var readablePasteboardTypes: [NSPasteboard.PasteboardType] {
        return [.string]
    }

    /// Replaces the text, for example with a captured selection.
    internal func setText(_ text: String) -> Void {
        self.string = text
        self.updatePlaceholder()
    }

    override internal func didChangeText() {
        super.didChangeText()
        self.updatePlaceholder()
    }

    override internal func insertNewline(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertLineBreak(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertNewlineIgnoringFieldEditor(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertTab(_ sender: Any?) {
        self.window?.selectNextKeyView(self)
    }

    override internal func insertBacktab(_ sender: Any?) {
        self.window?.selectPreviousKeyView(self)
    }

    override internal func cancelOperation(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidCancel(self)
    }

    private func installPlaceholder(_ placeholder: String, font: NSFont) -> Void {
        self.placeholderLabel.stringValue = placeholder
        self.placeholderLabel.font = font
        self.placeholderLabel.textColor = .placeholderTextColor
        self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        self.placeholderLabel.setAccessibilityElement(false)
        self.addSubview(self.placeholderLabel)
        var padding: CGFloat = 0
        if let textContainer = self.textContainer {
            padding = textContainer.lineFragmentPadding
        }
        NSLayoutConstraint.activate([
            self.placeholderLabel.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: self.textContainerInset.width + padding),
            self.placeholderLabel.topAnchor.constraint(equalTo: self.topAnchor, constant: self.textContainerInset.height)
        ])
        self.updatePlaceholder()
    }

    private func updatePlaceholder() -> Void {
        self.placeholderLabel.isHidden = self.string.isEmpty == false
    }
}
