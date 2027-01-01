import Foundation
import Network

/// Uses the system Wi-Fi item so the hotspot keeps its own menu and glyph.
@MainActor
final class HotspotIndicator {
    private var monitor: NWPathMonitor?
    // The item has to be on the bar to be dragged into place.
    private let arranging = CommandLine.arguments.contains("--arrange")

    func setEnabled(_ enabled: Bool) {
        guard enabled else {
            monitor?.cancel()
            monitor = nil
            WiFiMenuBar.restore()
            return
        }
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        self.monitor = monitor
        monitor.pathUpdateHandler = { [weak self, weak monitor] path in
            let connected = path.status == .satisfied && path.isExpensive &&
                (path.usesInterfaceType(.wifi) || path.usesInterfaceType(.cellular))
            MainActor.assumeIsolated {
                guard let self, let monitor, self.monitor === monitor else { return }
                WiFiMenuBar.setVisible(connected || self.arranging)
            }
        }
        monitor.start(queue: .main)
    }
}

/// The macOS 27 System Settings switch uses a per-host preference and a Darwin notification.
@MainActor
private enum WiFiMenuBar {
    private static let domain = "com.apple.controlcenter" as CFString
    private static let key = "WiFi" as CFString
    private static let notification = CFNotificationName("com.apple.ec.ControlCenter.preferences.WiFi" as CFString)
    private static let backupKey = "wifiMenuBarOverride"
    private static let shown = 2
    private static let hidden = 8

    static func setVisible(_ visible: Bool) {
        let desired = visible ? shown : hidden
        let current = read()
        guard current != desired else { return }
        let defaults = UserDefaults.standard
        let previous = defaults.dictionary(forKey: backupKey)
        let original = (previous?["applied"] as? Int) == current
            ? previous?["original"] as? Int : current
        // Keep the original across network changes and relaunches. A missing preference is distinct from Off.
        var backup = ["applied": desired]
        backup["original"] = original
        defaults.set(backup, forKey: backupKey)
        if !write(desired) {
            _ = write(current)
            defaults.set(previous, forKey: backupKey)
        }
    }

    static func restore() {
        let defaults = UserDefaults.standard
        guard let backup = defaults.dictionary(forKey: backupKey),
              let applied = backup["applied"] as? Int else { return }
        // If the user changed the setting in System Settings, their new choice wins.
        if read() == applied, !write(backup["original"] as? Int) { return }
        defaults.removeObject(forKey: backupKey)
    }

    private static func read() -> Int? {
        CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        return (CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) as? NSNumber)?.intValue
    }

    @discardableResult private static func write(_ value: Int?) -> Bool {
        CFPreferencesSetValue(key, value.map { NSNumber(value: $0) }, domain,
                              kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) else { return false }
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), notification, nil, nil, true)
        return true
    }
}
