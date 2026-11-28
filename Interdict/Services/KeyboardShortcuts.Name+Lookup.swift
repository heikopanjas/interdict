import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// The global lookup shortcut. ⌃⌥⌘D until the user records another one.
    internal static let lookup = Self("lookup", initial: .init(.d, modifiers: [.control, .option, .command]))
}
