import AppKit

@testable import Interdict

/// Records what would have been written to the pasteboard.
@MainActor
final class PasteboardSpy: PasteboardWriting {
    private(set) var clearCount = 0
    private(set) var writtenStrings: [String] = []

    func clearContents() -> Int {
        self.clearCount += 1
        return self.clearCount
    }

    func setString(_ string: String, forType dataType: NSPasteboard.PasteboardType) -> Bool {
        self.writtenStrings.append(string)
        return true
    }
}
