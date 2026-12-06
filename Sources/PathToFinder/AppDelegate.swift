import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let input = PathWindowController()
    private let shortcut = GlobalShortcut()
    private var statusItem: NSStatusItem?
    private var hasShownInput = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMainMenu()
        let enabled = shortcut.register { [weak self] in self?.showInput() }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "folder", accessibilityDescription: "Path to Finder")
        item.button?.toolTip = "Path to Finder"
        let menu = NSMenu()
        menu.addItem(showItem())
        let shortcutTitle = enabled ? "Global shortcut   ⌃⌥⌘P" : "Global shortcut unavailable"
        let hint = menu.addItem(withTitle: shortcutTitle, action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Path to Finder", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if !hasShownInput { showInput() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showInput()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        shortcut.unregister()
    }

    @objc private func showInput() {
        hasShownInput = true
        NSApp.activate()
        input.showInput()
    }

    private func showItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Show Path Window", action: #selector(showInput), keyEquivalent: "l")
        item.target = self
        return item
    }

    private func installMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "Path to Finder")
        appMenu.addItem(withTitle: "Quit Path to Finder", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)

        let windowItem = NSMenuItem(title: "Window", action: nil, keyEquivalent: "")
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(showItem())
        windowMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)
        NSApp.mainMenu = main
    }
}
