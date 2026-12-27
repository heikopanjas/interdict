/// One member of a JSON object whose members keep their order.
internal struct JSONMember: Equatable, Sendable {
    internal let key: String
    internal let value: JSONValue
}
