import AppKit

/// The lookup window. Escape closes it wherever the focus is.
@MainActor
internal final class LookupWindow: NSWindow {
    override internal func cancelOperation(_ sender: Any?) {
        self.close()
    }
}
