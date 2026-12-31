import AppKit

/// Listen only to left clicks. Modified clicks and unknown targets pass through.
@MainActor
final class ClockClick {
    private var tap: CFMachPort?
    private var tookDown = false
    private(set) var enabled = false

    static var calendar: URL? {
        NSWorkspace.shared.urlForApplication(toOpen: URL(string: "webcal://")!)
    }

    func setEnabled(_ value: Bool) {
        enabled = value
        if !value, let tap {
            CFMachPortInvalidate(tap)
            self.tap = nil
            tookDown = false
        }
        guard value, tap == nil, AXIsProcessTrusted() else { return }
        let mask: CGEventMask = (1 << CGEventType.leftMouseDown.rawValue) | (1 << CGEventType.leftMouseUp.rawValue)
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, info in
                let handler = Unmanaged<ClockClick>.fromOpaque(info!).takeUnretainedValue()
                let consumed = MainActor.assumeIsolated { handler.handle(type, event) }
                return consumed ? nil : Unmanaged.passUnretained(event)
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        tap = port
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
    }

    var running: Bool { enabled && tap.map { CGEvent.tapIsEnabled(tap: $0) } == true }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            tookDown = false
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        if type == .leftMouseUp {
            defer { tookDown = false }
            return tookDown
        }
        tookDown = false
        guard enabled, type == .leftMouseDown,
              event.flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift]).isEmpty,
              Self.isClock(at: event.location), let app = Self.calendar else { return false }
        tookDown = true
        DispatchQueue.main.async {
            NSWorkspace.shared.openApplication(at: app, configuration: .init())
        }
        return true
    }

    static func isClock(at point: CGPoint) -> Bool {
        let screens = NSScreen.screens
        guard let height = screens.first?.frame.maxY else { return false }
        // The edges of the clock are a hosting view. Hit-test its centerline.
        guard let screen = screens.first(where: {
            point.x >= $0.frame.minX && point.x < $0.frame.maxX &&
                point.y >= height - $0.frame.maxY && point.y < height - $0.frame.maxY + $0.hushBarHeight
        }) else { return false }
        let y = height - screen.frame.maxY + screen.hushBarHeight / 2
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.04)
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(y), &hit) == .success,
              let hit else { return false }
        AXUIElementSetMessagingTimeout(hit, 0.04)
        var id: CFTypeRef?
        var pid: pid_t = 0
        return AXUIElementGetPid(hit, &pid) == .success
            && NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "com.apple.MenuBarAgent"
            && AXUIElementCopyAttributeValue(hit, kAXIdentifierAttribute as CFString, &id) == .success
            && id as? String == "com.apple.menuextra.clock"
    }
}
