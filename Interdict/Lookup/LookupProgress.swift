/// A step of a running lookup job.
internal enum LookupProgress: Sendable {
    case partial(PartialAnswer)
    /// The section's final state, always the last step.
    case finished(SectionState)
}
