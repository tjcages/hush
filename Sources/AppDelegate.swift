import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    private let clock = ClockClick()
    private let icons = IconHover()
    private let hotspot = HotspotIndicator()
    private let defaults = UserDefaults.standard
    private let login = SMAppService.mainApp
    private var window: PanelWindow?
    private var pending: Action?
    private var ready = false

    @Published private(set) var paused = false
    @Published private(set) var menusEnabled = false
    @Published private(set) var iconsEnabled = false
    @Published private(set) var clockEnabled = false
    @Published private(set) var loginStatus = SMAppService.mainApp.status
    @Published var problem: String?

    enum Action: String { case settings, pause, resume, quit }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first, url.scheme == "hush-menubar", let name = url.host,
              let action = Action(rawValue: name) else { return }
        if ready { perform(action) } else { pending = action }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        let quiet = atLogin || CommandLine.arguments.contains("--background") ||
            CommandLine.arguments.contains("--arrange") || CommandLine.arguments.contains("--low")

        defaults.register(defaults: ["clock": true, "icons": true])
        iconsEnabled = defaults.bool(forKey: "icons")
        clockEnabled = defaults.bool(forKey: "clock")
        menusEnabled = defaults.object(forKey: "menusBeforePause") as? Bool ?? MenuHover.enabled
        configureLoginIfNeeded()
        ready = true
        if pending == .quit { perform(.quit); return }
        apply(pausing: pending == .pause)
        if pending == .settings || (pending == nil && !quiet) { showSettings() }
        pending = nil
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        loginStatus = login.status
        if ready && !paused { menusEnabled = MenuHover.enabled }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if icons.enabled { icons.setEnabled(true) }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotspot.setEnabled(false)
    }

    func perform(_ action: Action) {
        switch action {
        case .settings: showSettings()
        case .pause: if !paused { apply(pausing: true) }
        case .resume: if paused { apply(pausing: false) }
        case .quit: NSApp.terminate(nil)
        }
    }

    private func showSettings() {
        if window == nil { window = makeSettingsWindow(model: self) }
        window?.present()
    }

    func closeSettings() { window?.close() }

    private func apply(pausing: Bool) {
        let target = menusEnabled && !pausing
        guard target == MenuHover.enabled || MenuHover.setEnabled(target) else {
            problem = "Couldn’t change app menus. Try again."
            return
        }
        if pausing { defaults.set(menusEnabled, forKey: "menusBeforePause") }
        else { defaults.removeObject(forKey: "menusBeforePause") }
        paused = pausing
        icons.setEnabled(iconsEnabled && !paused)
        hotspot.setEnabled(!paused)
        clock.setEnabled(clockEnabled && !paused)
    }

    func setMenus(_ enabled: Bool) {
        if MenuHover.setEnabled(enabled) { menusEnabled = enabled }
        else { problem = "Couldn’t change app menus. Try again." }
    }

    func setIcons(_ enabled: Bool) {
        icons.setEnabled(enabled)
        iconsEnabled = enabled
        defaults.set(enabled, forKey: "icons")
    }

    var needsAccessibility: Bool { clockEnabled && !paused && !clock.running }

    func setClock(_ enabled: Bool) {
        clock.setEnabled(enabled)
        clockEnabled = enabled
        defaults.set(enabled, forKey: "clock")
    }

    private func configureLoginIfNeeded() {
        loginStatus = login.status
        guard !defaults.bool(forKey: "loginConfigured") else { return }
        if loginStatus == .enabled || loginStatus == .requiresApproval {
            defaults.set(true, forKey: "loginConfigured")
        } else {
            // A newly installed bundle may report .notFound before registration.
            setLogin(true)
        }
    }

    func setLogin(_ enabled: Bool) {
        do {
            if enabled { try login.register() }
            else { try login.unregister() }
            defaults.set(true, forKey: "loginConfigured")
        } catch {
            if login.status != .requiresApproval && (login.status == .enabled) != enabled {
                problem = "Couldn’t change launch at login. Check Login Items."
            }
        }
        loginStatus = login.status
    }
}
