import AppKit

/// The space a paragraph keeps above and below it. Tight spacing groups paragraphs, wide spacing separates them.
internal struct ParagraphSpacing: Equatable, Sendable {
    /// A paragraph in running text.
    internal static let regular = ParagraphSpacing(before: 0, after: Typography.paragraphSpacing)
    /// The first paragraph of a result section.
    internal static let section = ParagraphSpacing(before: Typography.sectionSpacing, after: Typography.paragraphSpacing)

    internal let before: CGFloat
    internal let after: CGFloat
}
