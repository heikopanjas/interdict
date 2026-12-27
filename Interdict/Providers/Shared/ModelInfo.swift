/// A model a provider offers, as listed by its models API.
internal struct ModelInfo: Equatable, Sendable {
    internal let id: String
    /// The name shown in Settings.
    internal let name: String
    internal var effort = EffortSupport.unknown
}
