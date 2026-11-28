import AppKit

/// Builds the standard AppKit menus: Interdict, File, Edit, and Window.
@MainActor
internal enum MainMenu {
    internal static func install(in host: any MainMenuHosting, actions: any AppMenuActions) -> Void {
        let windowMenu = Self.windowMenu()
        let mainMenu = NSMenu()
        for menu in [Self.appMenu(actions: actions), Self.fileMenu(actions: actions), Self.editMenu(), windowMenu] {
            let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
            item.submenu = menu
            mainMenu.addItem(item)
        }
        host.mainMenu = mainMenu
        host.windowsMenu = windowMenu
    }

    private static func appMenu(actions: any AppMenuActions) -> NSMenu {
        let menu = NSMenu(title: String(localized: "Interdict"))
        menu.addItem(Self.item(String(localized: "About Interdict"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), key: ""))
        menu.addItem(.separator())
        menu.addItem(Self.item(String(localized: "Settings…"), action: #selector(AppMenuActions.showSettings(_:)), key: ",", target: actions))
        menu.addItem(.separator())
        menu.addItem(Self.item(String(localized: "Hide Interdict"), action: #selector(NSApplication.hide(_:)), key: "h"))
        menu.addItem(
            Self.item(
                String(localized: "Hide Others"), action: #selector(NSApplication.hideOtherApplications(_:)), key: "h",
                modifiers: [.command, .option]))
        menu.addItem(Self.item(String(localized: "Show All"), action: #selector(NSApplication.unhideAllApplications(_:)), key: ""))
        menu.addItem(.separator())
        menu.addItem(Self.item(String(localized: "Quit Interdict"), action: #selector(NSApplication.terminate(_:)), key: "q"))
        return menu
    }

    private static func fileMenu(actions: any AppMenuActions) -> NSMenu {
        let menu = NSMenu(title: String(localized: "File"))
        menu.addItem(Self.item(String(localized: "New Lookup"), action: #selector(AppMenuActions.newLookup(_:)), key: "n", target: actions))
        menu.addItem(Self.item(String(localized: "Close"), action: #selector(NSWindow.performClose(_:)), key: "w"))
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: String(localized: "Edit"))
        menu.addItem(Self.item(String(localized: "Undo"), action: Selector(("undo:")), key: "z"))
        menu.addItem(Self.item(String(localized: "Redo"), action: Selector(("redo:")), key: "z", modifiers: [.command, .shift]))
        menu.addItem(.separator())
        menu.addItem(Self.item(String(localized: "Cut"), action: #selector(NSText.cut(_:)), key: "x"))
        menu.addItem(Self.item(String(localized: "Copy"), action: #selector(NSText.copy(_:)), key: "c"))
        menu.addItem(Self.item(String(localized: "Paste"), action: #selector(NSText.paste(_:)), key: "v"))
        menu.addItem(
            Self.item(
                String(localized: "Paste and Match Style"), action: #selector(NSTextView.pasteAsPlainText(_:)), key: "v",
                modifiers: [.command, .option, .shift]))
        menu.addItem(Self.item(String(localized: "Delete"), action: #selector(NSText.delete(_:)), key: ""))
        menu.addItem(Self.item(String(localized: "Select All"), action: #selector(NSText.selectAll(_:)), key: "a"))
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: String(localized: "Window"))
        menu.addItem(Self.item(String(localized: "Minimize"), action: #selector(NSWindow.performMiniaturize(_:)), key: "m"))
        menu.addItem(Self.item(String(localized: "Zoom"), action: #selector(NSWindow.performZoom(_:)), key: ""))
        menu.addItem(.separator())
        menu.addItem(Self.item(String(localized: "Bring All to Front"), action: #selector(NSApplication.arrangeInFront(_:)), key: ""))
        return menu
    }

    private static func item(
        _ title: String, action: Selector, key: String, modifiers: NSEvent.ModifierFlags = [.command], target: AnyObject? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = target
        return item
    }
}
