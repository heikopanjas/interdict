import AppKit

/// A copy of everything on a pasteboard, so the copy fallback can put the user's clipboard back.
@MainActor
internal struct PasteboardSnapshot {
    internal let items: [[NSPasteboard.PasteboardType: Data]]

    internal static func capture(from pasteboard: any PasteboardAccessing) -> PasteboardSnapshot {
        var items: [[NSPasteboard.PasteboardType: Data]] = []
        if let pasteboardItems = pasteboard.pasteboardItems {
            for pasteboardItem in pasteboardItems {
                var representations: [NSPasteboard.PasteboardType: Data] = [:]
                for type in pasteboardItem.types {
                    if let data = pasteboardItem.data(forType: type) {
                        representations[type] = data
                    }
                }
                items.append(representations)
            }
        }
        return PasteboardSnapshot(items: items)
    }

    /// Replaces the pasteboard contents with the snapshot. An empty snapshot leaves the pasteboard empty.
    internal func restore(to pasteboard: any PasteboardAccessing) -> Void {
        pasteboard.clearContents()
        var pasteboardItems: [NSPasteboardItem] = []
        for item in self.items {
            let pasteboardItem = NSPasteboardItem()
            for (type, data) in item {
                pasteboardItem.setData(data, forType: type)
            }
            pasteboardItems.append(pasteboardItem)
        }
        if pasteboardItems.isEmpty == false {
            pasteboard.writeObjects(pasteboardItems)
        }
    }
}
