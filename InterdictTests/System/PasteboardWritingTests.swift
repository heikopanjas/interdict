import AppKit
import Testing

@testable import Interdict

@MainActor
struct PasteboardWritingTests {
    let temporary = TemporaryPasteboard()

    @Test func pasteboardWritesPlainText() {
        let writer: any PasteboardWriting = self.temporary.pasteboard
        writer.clearContents()
        #expect(writer.setString("Rendite", forType: .string) == true)
        #expect(self.temporary.pasteboard.string(forType: .string) == "Rendite")
    }
}
