import AppKit

if let command = Bundle.main.object(forInfoDictionaryKey: "HushAction") as? String {
    Launcher.send(command)
}
switch CommandLine.arguments.dropFirst().first {
case "on", "off":
    guard MenuHover.setEnabled(CommandLine.arguments[1] == "on") else {
        FileHandle.standardError.write(Data("Couldn’t change app menus.\n".utf8))
        exit(1)
    }
case "status":
    print(MenuHover.enabled ? "App menus show on hover" : "App menus always show")
default:
    MainActor.assumeIsolated {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
