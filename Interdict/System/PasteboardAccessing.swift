import AppKit

/// Reads, writes, and restores a pasteboard for the copy fallback. `NSPasteboard` is the live pasteboard.
@MainActor
internal protocol PasteboardAccessing: PasteboardWriting {
    var changeCount: Int { get }
    var pasteboardItems: [NSPasteboardItem]? { get }
    func string(forType dataType: NSPasteboard.PasteboardType) -> String?
    @discardableResult func writeObjects(_ objects: [any NSPasteboardWriting]) -> Bool
}
