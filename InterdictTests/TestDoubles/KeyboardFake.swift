import AppKit
import CoreGraphics

@testable import Interdict

/// A fake keyboard that holds modifiers for a while and acts like an app that copies its selection on ⌘C.
final class KeyboardFake: @unchecked Sendable {
    var heldModifierPolls = 0
    var copiedText: String?
    let pasteboardName: String
    private(set) var modifierPolls = 0
    private(set) var postedEvents: [(keyCode: Int64, keyDown: Bool, flags: CGEventFlags)] = []

    init(pasteboardName: String) {
        self.pasteboardName = pasteboardName
    }

    var control: KeyboardControl {
        return KeyboardControl(
            modifierFlags: {
                self.modifierPolls += 1
                return (self.modifierPolls <= self.heldModifierPolls) ? [.maskControl, .maskAlternate, .maskCommand] : []
            },
            post: { event in
                let keyDown = event.type == .keyDown
                self.postedEvents.append((keyCode: event.getIntegerValueField(.keyboardEventKeycode), keyDown: keyDown, flags: event.flags))
                if keyDown == false {
                    self.copy()
                }
            })
    }

    private func copy() {
        guard let text = self.copiedText else {
            return
        }
        let name = self.pasteboardName
        MainActor.assumeIsolated {
            let pasteboard = NSPasteboard(name: NSPasteboard.Name(name))
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
        }
    }
}
