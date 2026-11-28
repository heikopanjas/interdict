import AppKit
import Testing

@testable import Interdict

struct WindowPlacementTests {
    @Test func windowIsAThirdOfTheScreenAndCentered() {
        let visible = NSRect(x: 0, y: 25, width: 1800, height: 1050)
        let frame = WindowPlacement.frame(in: visible)
        #expect(frame.size == NSSize(width: 600, height: 350))
        #expect(frame.midX == visible.midX)
        #expect(frame.midY == visible.midY)
    }

    @Test func smallScreensKeepTheMinimumSize() {
        let frame = WindowPlacement.frame(in: NSRect(x: 0, y: 0, width: 900, height: 600))
        #expect(frame.size == WindowPlacement.minimumSize)
    }
}
