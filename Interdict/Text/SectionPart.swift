/// Which part of a result section the Copy action writes.
internal enum SectionPart: String, Sendable {
    /// Everything in the section.
    case all
    case translations
    /// Definitions of a term or the summary of a passage.
    case definitions
}
