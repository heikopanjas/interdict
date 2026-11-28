/// One meaning of the looked-up text. A combined lookup fills both the translation and the explanation.
internal struct Sense: Equatable, Sendable {
    internal let label: String
    internal let translation: String?
    internal let explanation: String?
}
