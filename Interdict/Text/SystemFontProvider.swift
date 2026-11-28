import AppKit

/// Uses the system fonts: New York for reading text and SF Pro for interface text.
@MainActor
internal struct SystemFontProvider: FontProviding {
    /// Turns a font descriptor into its serif variant. The system serif design is New York.
    private let serifDescriptor: (NSFontDescriptor) -> NSFontDescriptor?

    internal init(serifDescriptor: @escaping (NSFontDescriptor) -> NSFontDescriptor? = { $0.withDesign(.serif) }) {
        self.serifDescriptor = serifDescriptor
    }

    internal func font(for role: TextRole) -> NSFont {
        switch role {
            case .term:
                return self.serifFont(size: 22, weight: .semibold)
            case .input:
                return self.serifFont(size: 20, weight: .regular)
            case .context:
                return NSFont.systemFont(ofSize: 13, weight: .regular)
            case .sectionLabel:
                return NSFont.systemFont(ofSize: 11, weight: .semibold)
            case .senseNumber:
                return NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular)
            case .translation:
                return self.serifFont(size: 17, weight: .medium)
            case .explanation:
                return self.serifFont(size: 15, weight: .regular)
            case .dictionaryEntry:
                return self.serifFont(size: 15, weight: .regular)
            case .status:
                return NSFont.systemFont(ofSize: 13, weight: .regular)
            case .action:
                return NSFont.systemFont(ofSize: 13, weight: .medium)
        }
    }

    private func serifFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let systemFont = NSFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = self.serifDescriptor(systemFont.fontDescriptor) else {
            return systemFont
        }
        return NSFont(descriptor: descriptor, size: size) ?? systemFont
    }
}
