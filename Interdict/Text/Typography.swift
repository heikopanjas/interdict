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
    nonisolated internal static let withinSenseSpacing: CGFloat = 4
    /// Space above each sense after the first, four times the space inside a sense, so the groups stay distinct.
    nonisolated internal static let senseSpacing: CGFloat = 16
    nonisolated internal static let labelTracking: CGFloat = 0.6
    internal static let languageAttribute = NSAttributedString.Key(kCTLanguageAttributeName as String)

    internal let fonts: any FontProviding
    internal let settings: TypographySettings

    /// Styling for the chosen typography settings, with the system fonts unless a test provides others.
    internal init(settings: TypographySettings = .standard, fonts: (any FontProviding)? = nil) {
        self.settings = settings
        self.fonts = fonts ?? SystemFontProvider(settings: settings)
    }

    /// Attributes for a run of text. A language tag makes hyphenation and line breaking follow that language.
    internal func attributes(
        for role: TextRole, language: Language? = nil, indented: Bool = false, spacing: ParagraphSpacing = .regular
    ) -> [NSAttributedString.Key: Any] {
        let font = self.fonts.font(for: role)
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: Self.color(for: role),
            .paragraphStyle: self.paragraphStyle(for: role, indented: indented, spacing: spacing)
        ]
        if Self.isReading(role) == true {
            attributes[.ligature] = (self.settings.ligatures == true) ? 1 : 0
            let tracking = self.settings.characterSpacing.em * font.pointSize
            if tracking != 0 {
                attributes[.kern] = tracking
            }
        }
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
            case .status:
                return .secondaryLabelColor
            case .action:
                return .controlAccentColor
            case .labelAction:
                return .controlAccentColor
        }
    }

    /// Whether a role is reading text, set in the reading font, rather than interface text.
    internal static func isReading(_ role: TextRole) -> Bool {
        return role == .input || role == .translation || role == .explanation
    }

    /// Paragraph style for a role. Indented paragraphs belong to a numbered sense and wrap at the sense indent. Spacing follows the
    /// chosen paragraph spacing; definitions and summaries take the chosen line spacing and hyphenation; reading text in the results
    /// takes the chosen alignment.
    internal func paragraphStyle(for role: TextRole, indented: Bool, spacing: ParagraphSpacing) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        let factor = self.settings.paragraphSpacing.factor
        style.paragraphSpacing = spacing.after * factor
        style.paragraphSpacingBefore = spacing.before * factor
        if role == .explanation {
            style.lineHeightMultiple = self.settings.lineSpacing.lineHeightMultiple
            // The system default hyphenates rarely in wide, ragged lines. A factor of 1 tries to hyphenate wherever a word part fits.
            style.hyphenationFactor = (self.settings.hyphenation == true) ? 1 : 0
        }
        if role == .translation || role == .explanation {
            style.alignment = self.settings.alignment.textAlignment
        }
        if indented == true {
            style.headIndent = Self.senseIndent
            style.tabStops = [NSTextTab(textAlignment: .left, location: Self.senseIndent)]
            style.defaultTabInterval = Self.senseIndent
        }
        return style
    }
}
