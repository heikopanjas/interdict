import AppKit

/// The Settings window with one toolbar tab per pane. Every pane refreshes when the window opens and when the app becomes active.
@MainActor
internal final class SettingsWindowController: NSObject {
    internal let window: NSWindow
    internal let panes: [NSViewController & SettingsPane]

    private let application: any ActivationPolicyControlling
    private let notifications: any NotificationObserving
    private var activationObserver: (any NSObjectProtocol)?

    internal init(panes: [NSViewController & SettingsPane], application: any ActivationPolicyControlling, notifications: any NotificationObserving)
    {
        self.panes = panes
        self.application = application
        self.notifications = notifications
        let tabs = SettingsTabViewController()
        tabs.tabStyle = .toolbar
        for pane in panes {
            // The pane title becomes the window title while its tab is selected.
            pane.title = pane.paneTitle
            let item = NSTabViewItem(viewController: pane)
            item.label = pane.paneTitle
            item.image = NSImage(systemSymbolName: pane.paneSymbolName, accessibilityDescription: pane.paneTitle)
            tabs.addTabViewItem(item)
        }
        self.window = NSWindow(contentViewController: tabs)
        self.window.styleMask = [.titled, .closable]
        self.window.isReleasedWhenClosed = false
        super.init()
        if let firstPane = panes.first {
            tabs.fitWindow(to: firstPane)
        }
        self.window.center()
        self.activationObserver = notifications.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: nil) {
            [weak self] _ in
            MainActor.assumeIsolated {
                self?.refresh()
            }
        }
    }

    isolated deinit {
        if let activationObserver = self.activationObserver {
            self.notifications.removeObserver(activationObserver)
        }
    }

    /// Opens the window, on the given pane's tab when there is one.
    internal func show(_ pane: (NSViewController & SettingsPane)? = nil) -> Void {
        if let pane = pane, let item = (self.window.contentViewController as? NSTabViewController)?.tabViewItem(for: pane) {
            item.tabView?.selectTabViewItem(item)
        }
        self.refresh()
        self.application.activate()
        self.window.makeKeyAndOrderFront(nil)
    }

    internal func refresh() -> Void {
        for pane in self.panes {
            pane.refresh()
        }
    }
}
