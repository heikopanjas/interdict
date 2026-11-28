import AppKit

/// Where the lookup window opens: centered, half as wide and half as tall as the visible screen.
internal enum WindowPlacement {
    /// Below this size the window would be too small to use, even on a small screen.
    internal static let minimumSize = NSSize(width: 360, height: 240)

    internal static func frame(in visibleFrame: NSRect) -> NSRect {
        let width = max(visibleFrame.width / 2, Self.minimumSize.width)
        let height = max(visibleFrame.height / 2, Self.minimumSize.height)
        return NSRect(x: visibleFrame.midX - width / 2, y: visibleFrame.midY - height / 2, width: width, height: height).integral
    }
}
