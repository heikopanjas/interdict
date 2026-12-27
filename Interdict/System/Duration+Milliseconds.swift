extension Duration {
    /// The duration in whole milliseconds, for diagnostics.
    internal var milliseconds: Int64 {
        return self.components.seconds * 1_000 + self.components.attoseconds / 1_000_000_000_000_000
    }
}
