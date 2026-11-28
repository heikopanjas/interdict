import Carbon.HIToolbox
import CoreGraphics

/// The key events of ⌘C.
internal enum CopyKeystroke {
    internal static let keyCode = CGKeyCode(kVK_ANSI_C)

    /// Key down and key up of C with only the Command key held. The events carry the character too, because some apps
    /// match shortcuts by character rather than by key code.
    internal static func events() -> [CGEvent] {
        var events: [CGEvent] = []
        for keyDown in [true, false] {
            if let event = CGEvent(keyboardEventSource: nil, virtualKey: Self.keyCode, keyDown: keyDown) {
                event.flags = .maskCommand
                var character: UniChar = 0x63
                event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &character)
                events.append(event)
            }
        }
        return events
    }
}
