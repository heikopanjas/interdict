/// A coding key for arbitrary JSON object member names.
internal struct JSONKey: CodingKey {
    internal let stringValue: String

    internal init(stringValue: String) {
        self.stringValue = stringValue
    }

    internal var intValue: Int? {
        return nil
    }

    internal init?(intValue: Int) {
        return nil
    }
}
