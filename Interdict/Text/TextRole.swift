/// The typographic role of a run of text. Every font, color, and paragraph style follows from the role.
internal enum TextRole: CaseIterable, Sendable {
    /// The term input view.
    case input
    /// A section heading.
    case sectionLabel
    /// The number of a sense, hanging in the margin.
    case senseNumber
    case translation
    case explanation
    /// A macOS Dictionary entry.
    case dictionaryEntry
    /// Loading, no match, hints, and errors.
    case status
    /// Try Again and Open Settings links in status lines.
    case action
    /// The Copy link next to a section label, as small as the label.
    case labelAction
}
