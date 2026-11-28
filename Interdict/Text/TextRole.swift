/// The typographic role of a run of text. Every font, color, and paragraph style follows from the role.
internal enum TextRole: CaseIterable, Sendable {
    /// The looked-up text at the top of the results.
    case term
    /// The term input view.
    case input
    /// The context sentence input view.
    case context
    /// A section heading with its source.
    case sectionLabel
    /// The number of a sense, hanging in the margin.
    case senseNumber
    case translation
    case explanation
    /// A macOS Dictionary entry.
    case dictionaryEntry
    /// Loading, no match, hints, and errors.
    case status
    /// Copy, Try Again, and Open Settings links.
    case action
}
