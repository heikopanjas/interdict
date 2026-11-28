import AppKit

/// Turns a lookup state into the styled results text.
@MainActor
internal struct ResultsFormatter {
    internal let typography: Typography

    internal func format(_ state: LookupState) -> NSAttributedString {
        let text = NSMutableAttributedString()
        let request = state.request
        text.appendParagraph([
            TextRun(text: request.input.text, attributes: self.typography.attributes(for: .term, language: request.sourceLanguage.language))
        ])
        for (index, section) in state.sections.enumerated() {
            self.appendSection(section, index: index, request: request, to: text)
        }
        return text
    }

    /// The plain text of one section, as written by the Copy action.
    internal func plainText(of section: LookupSection) -> String {
        guard case .loaded(let outcome) = section.state else {
            return ""
        }
        switch outcome {
            case .senses(let senses, _):
                return senses.map(Self.plainText(of:)).joined(separator: "\n")
            case .entry(let entry):
                return entry
            case .noMatch:
                return ""
        }
    }

    internal static func title(for section: LookupSection) -> String {
        switch section.kind {
            case .combined:
                return String(localized: "Translation and Explanation")
            case .translation:
                return String(localized: "Translation")
            case .definition:
                return Self.definitionTitle(for: section.provider)
        }
    }

    private static func definitionTitle(for provider: ProviderID) -> String {
        switch provider {
            case .claude:
                return String(localized: "Explanation")
            case .macOSDictionary:
                return String(localized: "Definition")
        }
    }

    private static func plainText(of sense: Sense) -> String {
        return [sense.translation, sense.explanation].compactMap { $0 }.joined(separator: ": ")
    }

    private func appendSection(_ section: LookupSection, index: Int, request: LookupRequest, to text: NSMutableAttributedString) -> Void {
        let label = "\(Self.title(for: section)) · \(section.provider.displayName)".uppercased(with: .current)
        var labelRuns = [TextRun(text: label, attributes: self.typography.attributes(for: .sectionLabel, startsSection: true))]
        if self.plainText(of: section).isEmpty == false {
            labelRuns.append(TextRun(text: "   ", attributes: self.typography.attributes(for: .sectionLabel, startsSection: true)))
            labelRuns.append(self.actionRun(.copy(section: index), startsSection: true))
        }
        text.appendParagraph(labelRuns)

        switch section.state {
            case .loading:
                self.appendStatus(String(localized: "Looking up…"), action: nil, to: text)
            case .failed(let error):
                self.appendStatus(LookupErrorPresentation.message(for: error), action: LookupErrorPresentation.action(for: error), to: text)
            case .loaded(let outcome):
                self.appendOutcome(outcome, request: request, to: text)
        }
    }

    private func appendOutcome(_ outcome: ProviderOutcome, request: LookupRequest, to text: NSMutableAttributedString) -> Void {
        switch outcome {
            case .noMatch:
                self.appendStatus(String(localized: "No match."), action: nil, to: text)
            case .entry(let entry):
                text.appendParagraph([TextRun(text: entry, attributes: self.typography.attributes(for: .dictionaryEntry))])
            case .senses(let senses, let uncertain):
                self.appendSenses(senses, uncertain: uncertain, request: request, to: text)
        }
    }

    private func appendSenses(_ senses: [Sense], uncertain: Bool, request: LookupRequest, to text: NSMutableAttributedString) -> Void {
        if senses.isEmpty == true {
            self.appendStatus(String(localized: "No match."), action: nil, to: text)
            return
        }
        for (index, sense) in senses.enumerated() {
            self.appendSense(sense, number: index + 1, showsLabel: senses.count > 1, request: request, to: text)
        }
        if uncertain == true {
            self.appendStatus(String(localized: "Claude is not sure about this answer."), action: nil, to: text)
        }
    }

    private func appendSense(_ sense: Sense, number: Int, showsLabel: Bool, request: LookupRequest, to text: NSMutableAttributedString) -> Void {
        var firstLine = [TextRun(text: "\(number)\t", attributes: self.typography.attributes(for: .senseNumber, indented: true))]
        if let translation = sense.translation {
            firstLine.append(
                TextRun(
                    text: translation,
                    attributes: self.typography.attributes(for: .translation, language: request.translationLanguage, indented: true)))
        }
        else if let explanation = sense.explanation {
            firstLine.append(self.explanationRun(explanation, request: request))
        }
        if showsLabel == true {
            firstLine.append(TextRun(text: "  \(sense.label)", attributes: self.typography.attributes(for: .status, indented: true)))
        }
        text.appendParagraph(firstLine)

        if sense.translation != nil {
            if let explanation = sense.explanation {
                text.appendParagraph([
                    TextRun(text: "\t", attributes: self.typography.attributes(for: .explanation, indented: true)),
                    self.explanationRun(explanation, request: request)
                ])
            }
        }
    }

    private func explanationRun(_ explanation: String, request: LookupRequest) -> TextRun {
        return TextRun(
            text: explanation, attributes: self.typography.attributes(for: .explanation, language: request.explanationLanguage, indented: true))
    }

    private func appendStatus(_ message: String, action: ResultsAction?, to text: NSMutableAttributedString) -> Void {
        var runs = [TextRun(text: message, attributes: self.typography.attributes(for: .status))]
        if let action = action {
            runs.append(TextRun(text: " ", attributes: self.typography.attributes(for: .status)))
            runs.append(self.actionRun(action, startsSection: false))
        }
        text.appendParagraph(runs)
    }

    private func actionRun(_ action: ResultsAction, startsSection: Bool) -> TextRun {
        var attributes = self.typography.attributes(for: .action, startsSection: startsSection)
        attributes[.link] = action.link
        return TextRun(text: action.title, attributes: attributes)
    }
}
