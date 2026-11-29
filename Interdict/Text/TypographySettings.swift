import AppKit
import CoreText

/// The typeface for reading text: the input, translations, and explanations. Interface text keeps the system font.
internal enum ReadingFont: String, CaseIterable, Sendable {
    case newYork = "new-york"
    case georgia
    case iowanOldStyle = "iowan-old-style"
    case charter
    case palatino
    case baskerville
    case hoeflerText = "hoefler-text"
    case sanFrancisco = "sf-pro"

    internal var displayName: String {
        switch self {
            case .newYork:
                return String(localized: "New York")
            case .georgia:
                return String(localized: "Georgia")
            case .iowanOldStyle:
                return String(localized: "Iowan Old Style")
            case .charter:
                return String(localized: "Charter")
            case .palatino:
                return String(localized: "Palatino")
            case .baskerville:
                return String(localized: "Baskerville")
            case .hoeflerText:
                return String(localized: "Hoefler Text")
            case .sanFrancisco:
                return String(localized: "SF Pro")
        }
    }

    /// The family name of a font that ships with macOS, or `nil` for a system design.
    internal var familyName: String? {
        switch self {
            case .newYork:
                return nil
            case .georgia:
                return "Georgia"
            case .iowanOldStyle:
                return "Iowan Old Style"
            case .charter:
                return "Charter"
            case .palatino:
                return "Palatino"
            case .baskerville:
                return "Baskerville"
            case .hoeflerText:
                return "Hoefler Text"
            case .sanFrancisco:
                return nil
        }
    }

    /// The system design for New York and SF Pro.
    internal var systemDesign: NSFontDescriptor.SystemDesign {
        return (self == .sanFrancisco) ? .default : .serif
    }
}

/// How heavy translations are set. Fonts without the weight use their nearest one.
internal enum TranslationWeight: String, CaseIterable, Sendable {
    case regular
    case medium
    case semibold
    case bold

    internal var displayName: String {
        switch self {
            case .regular:
                return String(localized: "Regular")
            case .medium:
                return String(localized: "Medium")
            case .semibold:
                return String(localized: "Semibold")
            case .bold:
                return String(localized: "Bold")
        }
    }

    internal var weight: NSFont.Weight {
        switch self {
            case .regular:
                return .regular
            case .medium:
                return .medium
            case .semibold:
                return .semibold
            case .bold:
                return .bold
        }
    }
}

/// One size for all text in the lookup window, as a factor of the standard sizes.
internal enum TextSize: String, CaseIterable, Sendable {
    case small
    case medium
    case large
    case extraLarge = "extra-large"

    internal var displayName: String {
        switch self {
            case .small:
                return String(localized: "Small")
            case .medium:
                return String(localized: "Medium")
            case .large:
                return String(localized: "Large")
            case .extraLarge:
                return String(localized: "Extra Large")
        }
    }

    internal var scale: CGFloat {
        switch self {
            case .small:
                return 0.85
            case .medium:
                return 1
            case .large:
                return 1.15
            case .extraLarge:
                return 1.3
        }
    }
}

/// Figures in reading text: lining figures sit on the baseline like capitals, old-style figures rise and fall like lowercase letters.
internal enum NumberStyle: String, CaseIterable, Sendable {
    case lining
    case oldStyle = "old-style"

    internal var displayName: String {
        switch self {
            case .lining:
                return String(localized: "Lining")
            case .oldStyle:
                return String(localized: "Old-Style")
        }
    }

    /// The OpenType feature selector for the number case.
    internal var selector: Int {
        switch self {
            case .lining:
                return kUpperCaseNumbersSelector
            case .oldStyle:
                return kLowerCaseNumbersSelector
        }
    }
}

/// The line height of definitions and summaries, as a multiple of the font's line height.
internal enum LineSpacing: String, CaseIterable, Sendable {
    case compact
    case normal
    case relaxed
    case loose

    internal var displayName: String {
        switch self {
            case .compact:
                return String(localized: "Compact")
            case .normal:
                return String(localized: "Normal")
            case .relaxed:
                return String(localized: "Relaxed")
            case .loose:
                return String(localized: "Loose")
        }
    }

    internal var lineHeightMultiple: CGFloat {
        switch self {
            case .compact:
                return 1.1
            case .normal:
                return 1.3
            case .relaxed:
                return 1.45
            case .loose:
                return 1.6
        }
    }
}

/// The space between paragraphs, senses, and sections, as a factor of the standard spacing.
internal enum ParagraphSpacingLevel: String, CaseIterable, Sendable {
    case compact
    case normal
    case relaxed

    internal var displayName: String {
        switch self {
            case .compact:
                return String(localized: "Compact")
            case .normal:
                return String(localized: "Normal")
            case .relaxed:
                return String(localized: "Relaxed")
        }
    }

    internal var factor: CGFloat {
        switch self {
            case .compact:
                return 0.6
            case .normal:
                return 1
            case .relaxed:
                return 1.5
        }
    }
}

/// The space between the letters of reading text, as a fraction of the font size.
internal enum CharacterSpacing: String, CaseIterable, Sendable {
    case tight
    case normal
    case loose
    case wide

    internal var displayName: String {
        switch self {
            case .tight:
                return String(localized: "Tight")
            case .normal:
                return String(localized: "Normal")
            case .loose:
                return String(localized: "Loose")
            case .wide:
                return String(localized: "Wide")
        }
    }

    internal var em: CGFloat {
        switch self {
            case .tight:
                return -0.01
            case .normal:
                return 0
            case .loose:
                return 0.02
            case .wide:
                return 0.05
        }
    }
}

/// How translations and explanations line up.
internal enum ReadingAlignment: String, CaseIterable, Sendable {
    case left
    case justified

    internal var displayName: String {
        switch self {
            case .left:
                return String(localized: "Left")
            case .justified:
                return String(localized: "Justified")
        }
    }

    internal var textAlignment: NSTextAlignment {
        switch self {
            case .left:
                return .natural
            case .justified:
                return .justified
        }
    }
}

/// Every choice of the Typography settings. The standard settings give the look Interdict was designed with.
internal struct TypographySettings: Equatable, Sendable {
    internal static let standard = TypographySettings()

    internal var readingFont = ReadingFont.newYork
    internal var translationWeight = TranslationWeight.medium
    internal var textSize = TextSize.medium
    internal var numberStyle = NumberStyle.lining
    internal var lineSpacing = LineSpacing.normal
    internal var paragraphSpacing = ParagraphSpacingLevel.normal
    internal var characterSpacing = CharacterSpacing.normal
    internal var alignment = ReadingAlignment.left
    /// Hyphenation of definitions and summaries.
    internal var hyphenation = true
    /// Standard ligatures, such as fi and fl, in reading text.
    internal var ligatures = true
}
