import AppKit

/// Writes plain text to a pasteboard. `NSPasteboard` is the live pasteboard.
@MainActor
internal protocol PasteboardWriting: AnyObject {
    @discardableResult func clearContents() -> Int
    @discardableResult func setString(_ string: String, forType dataType: NSPasteboard.PasteboardType) -> Bool
}
