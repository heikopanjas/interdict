/// What a result section shows.
internal enum SectionKind: Equatable, Sendable {
    /// Translations and explanations from one combined request.
    case combined
    case translation
    case definition
}
