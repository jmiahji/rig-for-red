// Rig for Red: a menu bar toggle that turns every display red by zeroing the green and blue channels of the
// display gamma table (the desktop version of iOS Accessibility > Color Filters > Color Tint red).
// Left-click the menu bar icon or press ⌃⌥⌘R to toggle. Right-click for the menu.
import AppKit
import Carbon
import ServiceManagement

final class RedFilter {
    private(set) var isOn = false
    private var timer: Timer?

    func set(_ on: Bool) {
        isOn = on
        timer?.invalidate(); timer = nil
        if on {
            apply()
            // macOS (Night Shift, True Tone, ColorSync, display wake) can reset the gamma table; reassert it.
            timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.apply() }
        } else {
            CGDisplayRestoreColorSyncSettings()
        }
    }

    func reapplyIfOn() { if isOn { apply() } }

    private func apply() {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success else { return }
        for id in ids.prefix(Int(count)) {
            // red: 0→1 linear; green and blue: max 0
            CGSetDisplayTransferByFormula(id, 0, 1, 1, 0, 0, 1, 0, 0, 1)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let filter = RedFilter()
    var statusItem: NSStatusItem!
    var hotKeyRef: EventHotKeyRef?
    let menu = NSMenu()
    let toggleItem = NSMenuItem(title: "Turn Red On", action: #selector(toggle), keyEquivalent: "")
    let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.target = self
        statusItem.button?.action = #selector(clicked)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let hint = NSMenuItem(title: "Shortcut: ⌃⌥⌘R", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        let aboutItem = NSMenuItem(title: "About Rig for Red", action: #selector(showAbout), keyEquivalent: "")
        let cisuItem = NSMenuItem(title: "More from CISU…", action: #selector(openCISU), keyEquivalent: "")
        for item in [toggleItem, loginItem, aboutItem, cisuItem] { item.target = self }
        menu.addItem(toggleItem)
        menu.addItem(hint)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(aboutItem)
        menu.addItem(cisuItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Rig for Red", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        registerHotKey()
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(reapply), name: NSWorkspace.didWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(reapply), name: NSWorkspace.screensDidWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reapply),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        refresh()
    }

    func applicationWillTerminate(_ note: Notification) { CGDisplayRestoreColorSyncSettings() }

    @objc func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggle()
        }
    }

    @objc func toggle() { filter.set(!filter.isOn); refresh() }

    @objc func reapply() {
        // Display changes settle over a moment; reassert now and shortly after.
        filter.reapplyIfOn()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.filter.reapplyIfOn() }
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            let alert = NSAlert(); alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = error.localizedDescription; alert.runModal()
        }
    }

    static let cisuURL = URL(string: "https://cisu.co")!

    @objc func showAbout() {
        let credits = NSMutableAttributedString(string: "Made by CISU\n", attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor])
        credits.append(NSAttributedString(string: "cisu.co", attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .link: Self.cisuURL]))
        credits.append(NSAttributedString(string: " · ", attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .foregroundColor: NSColor.secondaryLabelColor]))
        credits.append(NSAttributedString(string: "hello@cisu.co", attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize), .link: URL(string: "mailto:hello@cisu.co")!]))
        let center = NSMutableParagraphStyle(); center.alignment = .center
        credits.addAttribute(.paragraphStyle, value: center, range: NSRange(location: 0, length: credits.length))
        NSApp.activate(ignoringOtherApps: true) // menu bar apps don't come forward on their own
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    @objc func openCISU() { NSWorkspace.shared.open(Self.cisuURL) }

    func refresh() {
        let image = NSImage(systemSymbolName: filter.isOn ? "circle.fill" : "circle.lefthalf.filled",
                            accessibilityDescription: "Rig for Red")
        if filter.isOn {
            let config = NSImage.SymbolConfiguration(paletteColors: [.systemRed])
            statusItem.button?.image = image?.withSymbolConfiguration(config)
            statusItem.button?.image?.isTemplate = false
        } else {
            statusItem.button?.image = image
            statusItem.button?.image?.isTemplate = true
        }
        toggleItem.title = filter.isOn ? "Turn Red Off" : "Turn Red On"
        statusItem.button?.toolTip = "Rig for Red (⌃⌥⌘R) — click to toggle, right-click for menu"
    }

    func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            let me = Unmanaged<AppDelegate>.fromOpaque(userData!).takeUnretainedValue()
            DispatchQueue.main.async { me.toggle() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        let id = EventHotKeyID(signature: OSType(0x52454453), id: 1) // 'REDS'
        RegisterEventHotKey(UInt32(kVK_ANSI_R), UInt32(controlKey | optionKey | cmdKey), id,
                            GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
