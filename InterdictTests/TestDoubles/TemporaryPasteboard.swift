import AppKit

/// A uniquely named pasteboard that is released again when the value is released, so tests never touch the general pasteboard.
@MainActor
final class TemporaryPasteboard {
    let pasteboard = NSPasteboard(name: NSPasteboard.Name("com.panjas.interdict.tests.\(UUID().uuidString)"))

    isolated deinit {
        self.pasteboard.releaseGlobally()
    }
}
