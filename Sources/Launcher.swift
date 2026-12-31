import AppKit

/// Spotlight and Raycast index these small application bundles by name.
/// Launch Services sends the command to the same Hush instance on every open.
enum Launcher {
    static func send(_ action: String) -> Never {
        let bundle = Bundle.main.bundleURL
        let main = bundle.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Hush.app")
        if action == "quit", NSRunningApplication.runningApplications(withBundleIdentifier: "af.tr.hush").isEmpty {
            exit(0)
        }
        guard let url = URL(string: "hush-menubar://" + action),
              Bundle(url: main)?.bundleIdentifier == "af.tr.hush" else { exit(1) }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = action == "settings"
        configuration.addsToRecentItems = false
        NSWorkspace.shared.open([url], withApplicationAt: main, configuration: configuration) { _, error in
            exit(error == nil ? 0 : 1)
        }
        dispatchMain()
    }
}
