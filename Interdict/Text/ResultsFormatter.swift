import AppKit

/// Turns a lookup state into the styled results text: labelled blocks, translations and definitions or summaries apart.
@MainActor
internal struct ResultsFormatter {
    /// Separates a block label from its Copy link.
    internal static let labelSeparator = "  •  "

    internal let typography: Typography

    internal func format(_ state: LookupState) -> NSAttributedString {
        let text = NSMutableAttributedString()
        let textKind = TextKind(classifying: state.request.input.text)
        // The input view already shows the looked-up text, so the results start with the first block.
        for (index, section) in state.sections.enumerated() {
            self.appendSection(section, index: index, request: state.request, textKind: textKind, to: text)
        }
        return text
    }

    /// The plain text of one part of a section, as written by the Copy action.
    internal func plainText(of section: LookupSection, part: SectionPart) -> String {
        guard case .loaded(let outcome) = section.state else {
            return ""
        }
        switch outcome {
            case .senses(let senses, _):
                return Self.texts(of: senses, part: part).joined(separator: "\n")
            case .noMatch:
                return ""
        }
    }

    /// The title of one block. The model defines terms and summarizes passages.
    internal static func title(for part: SectionPart, textKind: TextKind) -> String {
        switch part {
            case .all:
                return (textKind == .term) ? String(localized: "Translation and Definition") : String(localized: "Summary and Translation")
            case .translations:
                return String(localized: "Translation")
            case .definitions:
                return (textKind == .term) ? String(localized: "Definition") : String(localized: "Summary")
        }
    }

    /// Splits a text into its paragraphs. Indented paragraphs start at the sense indent, like the first one after its number.
    /// Blank lines collapse, because paragraph spacing already separates the paragraphs.
    internal static func paragraphs(of text: String, indented: Bool) -> String {
        let paragraphs = text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.isEmpty == false }
        return paragraphs.joined(separator: (indented == true) ? "\n\t" : "\n")
    }

    private static func texts(of senses: [Sense], part: SectionPart) -> [String] {
        switch part {
            case .all:
                return senses.map { [$0.translation, $0.explanation].compactMap { $0 }.joined(separator: ": ") }
            case .translations:
                return senses.compactMap(\.translation)
            case .definitions:
                return senses.compactMap(\.explanation)
        }
    }

    private func appendSection(
        _ section: LookupSection, index: Int, request: LookupRequest, textKind: TextKind, to text: NSMutableAttributedString
    ) -> Void {
        switch section.state {
            case .streaming(let senses):
                self.appendSenses(senses, reliability: nil, section: section, index: index, request: request, textKind: textKind, to: text)
            case .loaded(.senses(let senses, let reliability)) where senses.isEmpty == false:
                self.appendSenses(
                    senses, reliability: reliability, section: section, index: index, request: request, textKind: textKind, to: text)
            case .loading:
                self.appendMessage(String(localized: "Looking up…"), action: nil, textKind: textKind, to: text)
            case .failed(let error):
                self.appendMessage(
                    LookupErrorPresentation.message(for: error, provider: section.provider), action: LookupErrorPresentation.action(for: error),
                    textKind: textKind, to: text)
            case .loaded:
                self.appendMessage(String(localized: "No match."), action: nil, textKind: textKind, to: text)
        }
    }

    /// The label of a section without results, and a message instead of them.
    private func appendMessage(_ message: String, action: ResultsAction?, textKind: TextKind, to text: NSMutableAttributedString) -> Void {
        self.appendLabel(Self.title(for: .all, textKind: textKind), copy: nil, to: text)
        self.appendStatus(message, action: action, to: text)
    }

    /// Terms group each translation with its definition under one label. Passages show labelled blocks. The reliability is `nil` while the
    /// answer is still arriving. Until then there are no Copy links either, because they would copy an incomplete text.
    private func appendSenses(
        _ senses: [Sense], reliability: Int?, section: LookupSection, index: Int, request: LookupRequest, textKind: TextKind,
        to text: NSMutableAttributedString
    ) -> Void {
        switch textKind {
            case .term:
                let copy: ResultsAction? = (reliability == nil) ? nil : .copy(section: index, part: .all)
                self.appendLabel(Self.title(for: .all, textKind: textKind), copy: copy, to: text)
                for (position, sense) in senses.enumerated() {
                    self.appendGroupedSense(sense, number: position + 1, showsLabel: senses.count > 1, request: request, to: text)
                }
                self.appendReliability(reliability, provider: section.provider, to: text)
            case .passage:
                self.appendBlocks(
                    of: senses, reliability: reliability, provider: section.provider, index: index, request: request, textKind: textKind, to: text)
        }
    }

    /// A numbered sense: the translation with its sense label, and its definition right below. Senses after the first keep wide space
    /// above them, so each translation reads with its own definition.
    private func appendGroupedSense(
        _ sense: Sense, number: Int, showsLabel: Bool, request: LookupRequest, to text: NSMutableAttributedString
    ) -> Void {
        let hasDefinitionBelow = sense.translation != nil && sense.explanation != nil
        let spacing = ParagraphSpacing(
            before: (number > 1) ? Typography.senseSpacing : 0,
            after: (hasDefinitionBelow == true) ? Typography.withinSenseSpacing : Typography.paragraphSpacing)
        var firstLine = [TextRun(text: "\(number)\t", attributes: self.typography.attributes(for: .senseNumber, indented: true, spacing: spacing))]
        if let translation = sense.translation {
            firstLine.append(
                TextRun(
                    text: Self.paragraphs(of: translation, indented: true),
                    attributes: self.typography.attributes(
                        for: .translation, language: request.translationLanguage, indented: true, spacing: spacing)))
        }
        else if let definition = sense.explanation {
            firstLine.append(self.definitionRun(definition, request: request, spacing: spacing))
        }
        if showsLabel == true {
            firstLine.append(
                TextRun(text: "  \(sense.label)", attributes: self.typography.attributes(for: .status, indented: true, spacing: spacing)))
        }
        text.appendParagraph(firstLine)

        if sense.translation != nil {
            if let definition = sense.explanation {
                text.appendParagraph([
                    TextRun(text: "\t", attributes: self.typography.attributes(for: .explanation, indented: true)),
                    self.definitionRun(definition, request: request, spacing: .regular)
                ])
            }
        }
    }

    private func definitionRun(_ definition: String, request: LookupRequest, spacing: ParagraphSpacing) -> TextRun {
        return TextRun(
            text: Self.paragraphs(of: definition, indented: true),
            attributes: self.typography.attributes(for: .explanation, language: request.explanationLanguage, indented: true, spacing: spacing))
    }

    /// The model's own estimate of how reliable the answer is, below the answer and named as an estimate. It is set like the block
    /// labels and their Copy links: small tracked capitals.
    private func appendReliability(_ reliability: Int?, provider: ProviderID, to text: NSMutableAttributedString) -> Void {
        guard let reliability = reliability else {
            return
        }
        let spacing = ParagraphSpacing(before: Typography.senseSpacing, after: Typography.paragraphSpacing)
        let title = Self.reliabilityText(reliability, provider: provider).uppercased(with: .current)
        text.appendParagraph([TextRun(text: title, attributes: self.typography.attributes(for: .sectionLabel, spacing: spacing))])
    }

    internal static func reliabilityText(_ reliability: Int, provider: ProviderID) -> String {
        let percent = (Double(reliability) / 100).formatted(.percent)
        return String(localized: "Reliability \(percent), as estimated by \(provider.displayName)")
    }

    /// One labelled block per part: SUMMARY, then TRANSLATION.
    private func appendBlocks(
        of senses: [Sense], reliability: Int?, provider: ProviderID, index: Int, request: LookupRequest, textKind: TextKind,
        to text: NSMutableAttributedString
    ) -> Void {
        let parts: [SectionPart] = [.definitions, .translations]
        // A passage translation is running text, so it reads in the lighter style of the summary.
        let translationRole = TextRole.explanation
        let numbered = senses.count > 1
        for part in parts {
            var items: [(number: Int, label: String, text: String)] = []
            for (position, sense) in senses.enumerated() {
                if let itemText = (part == .translations) ? sense.translation : sense.explanation {
                    items.append((number: position + 1, label: sense.label, text: itemText))
                }
            }
            if items.isEmpty == true {
                continue
            }
            let copy: ResultsAction? = (reliability == nil) ? nil : .copy(section: index, part: part)
            self.appendLabel(Self.title(for: part, textKind: textKind), copy: copy, to: text)
            for (position, item) in items.enumerated() {
                let spacing = ParagraphSpacing(before: (position == 0) ? 0 : Typography.withinSenseSpacing, after: Typography.paragraphSpacing)
                self.appendItem(
                    item.text, number: (numbered == true) ? item.number : nil, senseLabel: (part == .translations) ? item.label : nil,
                    part: part, role: (part == .translations) ? translationRole : .explanation, request: request, spacing: spacing, to: text)
            }
        }
        self.appendReliability(reliability, provider: provider, to: text)
    }

    private func appendItem(
        _ itemText: String, number: Int?, senseLabel: String?, part: SectionPart, role: TextRole, request: LookupRequest,
        spacing: ParagraphSpacing, to text: NSMutableAttributedString
    ) -> Void {
        let language = (part == .translations) ? request.translationLanguage : request.explanationLanguage
        let indented = number != nil
        var runs: [TextRun] = []
        if let number = number {
            runs.append(TextRun(text: "\(number)\t", attributes: self.typography.attributes(for: .senseNumber, indented: true, spacing: spacing)))
        }
        runs.append(
            TextRun(
                text: Self.paragraphs(of: itemText, indented: indented),
                attributes: self.typography.attributes(for: role, language: language, indented: indented, spacing: spacing)))
        if number != nil {
            if let senseLabel = senseLabel {
                runs.append(
                    TextRun(text: "  \(senseLabel)", attributes: self.typography.attributes(for: .status, indented: true, spacing: spacing)))
            }
        }
        text.appendParagraph(runs)
    }

    /// A block label with its Copy link. Every label after the first keeps space above it.
    private func appendLabel(_ title: String, copy: ResultsAction?, to text: NSMutableAttributedString) -> Void {
        let spacing: ParagraphSpacing = (text.length == 0) ? .regular : .section
        var runs = [TextRun(text: title.uppercased(with: .current), attributes: self.typography.attributes(for: .sectionLabel, spacing: spacing))]
        if let copy = copy {
            // A small bullet in the label's color joins the label and its Copy link, which shares the label's capitals and tracking.
            runs.append(TextRun(text: Self.labelSeparator, attributes: self.typography.attributes(for: .sectionLabel, spacing: spacing)))
            runs.append(self.actionRun(copy, role: .labelAction, spacing: spacing))
        }
        text.appendParagraph(runs)
    }

    private func appendStatus(
        _ message: String, action: ResultsAction?, spacing: ParagraphSpacing = .regular, to text: NSMutableAttributedString
    ) -> Void {
        var runs = [TextRun(text: message, attributes: self.typography.attributes(for: .status, spacing: spacing))]
        if let action = action {
            runs.append(TextRun(text: " ", attributes: self.typography.attributes(for: .status, spacing: spacing)))
            runs.append(self.actionRun(action, role: .action, spacing: spacing))
        }
        text.appendParagraph(runs)
    }

    private func actionRun(_ action: ResultsAction, role: TextRole, spacing: ParagraphSpacing) -> TextRun {
        var attributes = self.typography.attributes(for: role, spacing: spacing)
        attributes[.link] = action.link
        // Links next to a block label take the label's capitals.
        let title = (role == .labelAction) ? action.title.uppercased(with: .current) : action.title
        return TextRun(text: title, attributes: attributes)
    }
}
