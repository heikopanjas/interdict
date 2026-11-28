import KeyboardShortcuts

/// Registers the global lookup shortcut. KeyboardShortcuts stores the user's choice and applies changes right away.
@MainActor
internal struct LookupShortcut {
    internal let registry: ShortcutRegistry

    internal func register(handler: @escaping () -> Void) -> Void {
        self.registry.onKeyDown(.lookup, handler)
    }
}
