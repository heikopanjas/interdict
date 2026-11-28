import AppKit
import CoreText

/// The single source of all text styling: fonts, colors, spacing, and paragraph styles.
@MainActor
internal struct Typography {
    /// Space around the text inside the results and input views.
    internal static let contentInsets = NSSize(width: 24, height: 20)
    /// Where sense text starts, so the sense number hangs in the margin.
    nonisolated internal static let senseIndent: CGFloat = 24
    nonisolated internal static let paragraphSpacing: CGFloat = 6
    nonisolated internal static let sectionSpacing: CGFloat = 20
    /// Space between a translation and its definition or summary.
    nonisolated internal static let withinSenseSpacing: CGFloat = 10
    /// Space above each sense after the first. It is much wider than the space inside a sense, so each translation reads with its definition.
    nonisolated internal static let senseSpacing: CGFloat = 24
    nonisolated internal static let readingLineHeightMultiple: CGFloat = 1.3
    nonisolated internal static let labelTracking: CGFloat = 0.6
    internal static let languageAttribute = NSAttributedString.Key(kCTLanguageAttributeName as String)

    internal let fonts: any FontProviding

    internal init(fonts: any FontProviding = SystemFontProvider()) {
        self.fonts = fonts
    }

    /// Attributes for a run of text. A language tag makes hyphenation and line breaking follow that language.
    internal func attributes(
        for role: TextRole, language: Language? = nil, indented: Bool = false, spacing: ParagraphSpacing = .regular
    ) -> [NSAttributedString.Key: Any] {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: self.fonts.font(for: role),
            .foregroundColor: Self.color(for: role),
            .paragraphStyle: Self.paragraphStyle(for: role, indented: indented, spacing: spacing)
        ]
        if role == .sectionLabel {
            attributes[.kern] = Self.labelTracking
        }
        if role == .labelAction {
            attributes[.kern] = Self.labelTracking
        }
        if let language = language {
            attributes[Self.languageAttribute] = language.rawValue
        }
        return attributes
    }

    internal static func color(for role: TextRole) -> NSColor {
        switch role {
            case .input:
                return .labelColor
            case .sectionLabel:
                return .secondaryLabelColor
            case .senseNumber:
                return .secondaryLabelColor
            case .translation:
                return .labelColor
            case .explanation:
                return .labelColor
            case .dictionaryEntry:
                return .labelColor
            case .status:
                return .secondaryLabelColor
            case .action:
                return .controlAccentColor
            case .labelAction:
                return .controlAccentColor
        }
    }

    /// Paragraph style for a role. Indented paragraphs belong to a numbered sense and wrap at the sense indent.
    internal static func paragraphStyle(for role: TextRole, indented: Bool, spacing: ParagraphSpacing) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacing = spacing.after
        style.paragraphSpacingBefore = spacing.before
        if role == .explanation || role == .dictionaryEntry {
            style.lineHeightMultiple = Self.readingLineHeightMultiple
            style.usesDefaultHyphenation = true
        }
        if indented == true {
            style.headIndent = Self.senseIndent
            style.tabStops = [NSTextTab(textAlignment: .left, location: Self.senseIndent)]
            style.defaultTabInterval = Self.senseIndent
        }
        return style
    }
}
