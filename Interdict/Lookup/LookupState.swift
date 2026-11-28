/// The visible state of a lookup: its request and one section per task or one combined section.
internal struct LookupState: Equatable, Sendable {
    internal let request: LookupRequest
    internal var sections: [LookupSection]
}
