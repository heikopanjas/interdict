import CoreGraphics

/// Reads the pressed modifier keys and posts keyboard events, replaceable in tests.
internal struct KeyboardControl: Sendable {
    internal static let live = KeyboardControl(
        modifierFlags: {
            return CGEventSource.flagsState(.combinedSessionState)
        },
        post: { event in
            event.post(tap: .cghidEventTap)
        })

    internal let modifierFlags: @Sendable () -> CGEventFlags
    internal let post: @Sendable (CGEvent) -> Void
}
