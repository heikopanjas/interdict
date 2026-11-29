import AppKit
import CoreText

/// Uses the fonts that ship with macOS: the chosen reading font (New York unless the user picks another) for reading text, and
/// SF Pro for interface text. Every size follows the chosen text size.
@MainActor
internal struct SystemFontProvider: FontProviding {
    internal let settings: TypographySettings
    /// Turns a font descriptor into a system design, such as New York for the serif design. Replaceable in tests.
    private let designDescriptor: (NSFontDescriptor, NSFontDescriptor.SystemDesign) -> NSFontDescriptor?

    internal init(
        settings: TypographySettings = .standard,
        designDescriptor: @escaping (NSFontDescriptor, NSFontDescriptor.SystemDesign) -> NSFontDescriptor? = { $0.withDesign($1) }
    ) {
        self.settings = settings
        self.designDescriptor = designDescriptor
    }

    internal func font(for role: TextRole) -> NSFont {
        let scale = self.settings.textSize.scale
        switch role {
            case .input:
                return self.readingFont(size: 20 * scale, weight: .regular)
            case .sectionLabel:
                return NSFont.systemFont(ofSize: 10 * scale, weight: .semibold)
            case .senseNumber:
                return NSFont.monospacedDigitSystemFont(ofSize: 13 * scale, weight: .regular)
            case .translation:
                return self.readingFont(size: 17 * scale, weight: self.settings.translationWeight.weight)
            case .explanation:
                return self.readingFont(size: 15 * scale, weight: .regular)
            case .status:
                return NSFont.systemFont(ofSize: 13 * scale, weight: .regular)
            case .action:
                return NSFont.systemFont(ofSize: 13 * scale, weight: .medium)
            case .labelAction:
                return NSFont.systemFont(ofSize: 10 * scale, weight: .semibold)
        }
    }

    /// The reading font at a size and weight, with the chosen figures. A font that cannot be found falls back to the system font.
    private func readingFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let systemFont = NSFont.systemFont(ofSize: size, weight: weight)
        let descriptor: NSFontDescriptor
        if let family = self.settings.readingFont.familyName {
            descriptor = NSFontDescriptor(fontAttributes: [.family: family, .traits: [NSFontDescriptor.TraitKey.weight: weight]])
        }
        else {
            guard let designed = self.designDescriptor(systemFont.fontDescriptor, self.settings.readingFont.systemDesign) else {
                return systemFont
            }
            descriptor = designed
        }
        let figures: [NSFontDescriptor.FeatureKey: Int] = [
            .typeIdentifier: kNumberCaseType, .selectorIdentifier: self.settings.numberStyle.selector
        ]
        return NSFont(descriptor: descriptor.addingAttributes([.featureSettings: [figures]]), size: size) ?? systemFont
    }
}
