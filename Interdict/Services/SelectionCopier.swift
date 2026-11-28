import AppKit
import CoreGraphics

/// Copies the active app's selection by pressing ⌘C, then puts the previous clipboard contents back.
@MainActor
internal struct SelectionCopier: SelectionCopying {
    /// Modifiers still held from the lookup shortcut would turn ⌘C into another shortcut.
    internal static let modifierKeys: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate, .maskShift]

    internal let pasteboard: any PasteboardAccessing
    internal let keyboard: KeyboardControl
    internal var pollInterval: Duration = .milliseconds(20)
    internal var modifierTimeout: Duration = .milliseconds(600)
    /// Safari copies web content through a separate process, which can take a moment.
    internal var copyTimeout: Duration = .milliseconds(1000)

    internal func copySelection() async -> String? {
        let released = await self.waitForModifierRelease()
        let snapshot = PasteboardSnapshot.capture(from: self.pasteboard)
        let changeCount = self.pasteboard.changeCount
        var target = "none"
        if let bundleIdentifier = NSWorkspace.shared.frontmostApplication?.bundleIdentifier {
            target = bundleIdentifier
        }
        let events = CopyKeystroke.events()
        for event in events {
            self.keyboard.post(event)
        }
        let start = ContinuousClock.now
        let copied = await self.waitForCopy(after: changeCount)
        let elapsed = String(describing: start.duration(to: ContinuousClock.now))
        DiagnosticLog.selection.notice(
            "Copy fallback: modifiers released \(released, privacy: .public), posted \(events.count, privacy: .public) events to \(target, privacy: .public), clipboard changed \(self.pasteboard.changeCount != changeCount, privacy: .public) after \(elapsed, privacy: .public), text copied \(copied != nil, privacy: .public)"
        )
        // Only a copy that happened needs undoing. Otherwise the clipboard was never touched.
        if self.pasteboard.changeCount != changeCount {
            snapshot.restore(to: self.pasteboard)
        }
        return copied
    }

    /// Waits until the modifiers are up, and tells whether they were released before the timeout.
    private func waitForModifierRelease() async -> Bool {
        let deadline = ContinuousClock.now + self.modifierTimeout
        while ContinuousClock.now < deadline {
            if self.keyboard.modifierFlags().isDisjoint(with: Self.modifierKeys) == true {
                return true
            }
            try? await Task.sleep(for: self.pollInterval)
        }
        return false
    }

    private func waitForCopy(after changeCount: Int) async -> String? {
        let deadline = ContinuousClock.now + self.copyTimeout
        while ContinuousClock.now < deadline {
            if self.pasteboard.changeCount != changeCount {
                return self.pasteboard.string(forType: .string)
            }
            try? await Task.sleep(for: self.pollInterval)
        }
        return nil
    }
}
