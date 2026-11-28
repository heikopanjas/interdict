/// A task that a lookup asks a provider to do.
internal enum LookupTask: Hashable, Sendable {
    case translate
    case define
}
