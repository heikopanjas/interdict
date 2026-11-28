import CoreGraphics
import Foundation
import Testing

@testable import Interdict

struct KeyboardControlTests {
    @Test func liveModifierStateCanBeRead() {
        // Reading the modifier state has no side effects.
        _ = KeyboardControl.live.modifierFlags()
    }

    @Test func liveControlPostsEvents() throws {
        // A null event carries no key, so posting it changes nothing for the user.
        KeyboardControl.live.post(try #require(CGEvent(source: nil)))
    }

    @Test func copyKeystrokeIsCommandC() {
        let events = CopyKeystroke.events()
        #expect(events.map(\.type) == [.keyDown, .keyUp])
        #expect(events.allSatisfy { $0.getIntegerValueField(.keyboardEventKeycode) == Int64(CopyKeystroke.keyCode) })
        #expect(events.allSatisfy { $0.flags == .maskCommand })
        for event in events {
            var length = 0
            var characters = [UniChar](repeating: 0, count: 4)
            event.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &length, unicodeString: &characters)
            #expect(String(utf16CodeUnits: characters, count: length) == "c")
        }
    }
}
