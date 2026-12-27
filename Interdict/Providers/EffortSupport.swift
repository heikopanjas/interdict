/// The reasoning efforts a model accepts, and the one Interdict recommends for it.
internal struct EffortSupport: Equatable, Sendable {
    /// A model that does not reason or is not known. It gets no effort setting and answers at its own default.
    internal static let unknown = EffortSupport(levels: [], recommended: nil)

    internal let levels: [ReasoningEffort]
    internal let recommended: ReasoningEffort?
}
