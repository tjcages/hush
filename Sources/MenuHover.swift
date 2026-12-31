import Foundation

/// macOS 27's MenuBarAgent observes this undocumented per-user preference.
enum MenuHover {
    private static let key = "MenuBarShowMenuItemsOnHover" as CFString
    private static let domain = kCFPreferencesAnyApplication
    private static let user = kCFPreferencesCurrentUser
    private static let host = kCFPreferencesAnyHost

    static var enabled: Bool {
        CFPreferencesCopyValue(key, domain, user, host) as? Bool ?? false
    }

    static func setEnabled(_ value: Bool) -> Bool {
        // Remove the override to return to macOS's default of always showing menus.
        CFPreferencesSetValue(key, value ? kCFBooleanTrue : nil, domain, user, host)
        return CFPreferencesSynchronize(domain, user, host) && enabled == value
    }
}
