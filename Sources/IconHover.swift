import AppKit
import IOKit.ps

/// Use macOS's own overflow layout. No window sits over the menu bar.
@MainActor
final class IconHover {
    // macOS remembers the two invisible boundaries around the battery.
    private let beforeBattery = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let afterBattery = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var powerSource: CFRunLoopSource?
    private let arranging = CommandLine.arguments.contains("--arrange")
    private var low = false

    init() {
        beforeBattery.autosaveName = "BatteryEdge"
        afterBattery.autosaveName = "Hush"
        if arranging {
            beforeBattery.button?.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: "Before battery")
            afterBattery.button?.image = NSImage(systemSymbolName: "chevron.left", accessibilityDescription: "After battery")
            return
        }
        for edge in [beforeBattery, afterBattery] {
            edge.button?.image = NSImage(size: NSSize(width: 1, height: 1), flipped: false) { _ in true }
        }
        refreshBattery()
        let pointer = Unmanaged.passUnretained(self).toOpaque()
        powerSource = IOPSNotificationCreateRunLoopSource({ context in
            let icons = Unmanaged<IconHover>.fromOpaque(context!).takeUnretainedValue()
            MainActor.assumeIsolated { icons.refreshBattery() }
        }, pointer)?.takeRetainedValue()
        if let powerSource { CFRunLoopAddSource(CFRunLoopGetMain(), powerSource, .commonModes) }
    }

    private func refreshBattery() {
        low = Battery.shouldPin()
        positionBoundaries()
    }

    private var monitor: Any?
    private var pending: DispatchWorkItem?
    private var isCollapsed = false
    private var overBar = false
    private var holdUntil = Date.distantPast
    var enabled: Bool { monitor != nil }

    func setEnabled(_ enabled: Bool) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        pending?.cancel()
        setCollapsed(false)
        guard enabled, !arranging else { return }
        overBar = Self.isOverBar()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown, .rightMouseDown, .leftMouseUp]) { [weak self] event in
            self?.pointerChanged(event.type)
        }
        scheduleCollapse()
    }

    private static func isOverBar() -> Bool {
        let p = NSEvent.mouseLocation
        return NSScreen.screens.contains { screen in
            p.x >= screen.frame.minX && p.x < screen.frame.maxX &&
                p.y <= screen.frame.maxY && p.y >= screen.frame.maxY - screen.hushBarHeight
        }
    }

    private func pointerChanged(_ type: NSEvent.EventType) {
        let inside = Self.isOverBar()
        if inside && (type == .leftMouseDown || type == .rightMouseDown) {
            holdUntil = Date().addingTimeInterval(1)
        }
        guard inside != overBar else { return }
        overBar = inside
        if inside { reveal() } else { scheduleCollapse() }
    }

    private func reveal() {
        pending?.cancel()
        setCollapsed(false)
    }

    private func scheduleCollapse() {
        pending?.cancel()
        guard enabled, !overBar, !isCollapsed else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.enabled, !self.overBar else { return }
            if NSEvent.pressedMouseButtons != 0 || Date() < self.holdUntil || self.hasOpenMenu {
                self.scheduleCollapse()
            } else {
                self.setCollapsed(true)
            }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private var hasOpenMenu: Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return false }
        let level = Int(CGWindowLevelForKey(.popUpMenuWindow))
        return windows.contains { ($0[kCGWindowLayer as String] as? Int) == level }
    }

    private func setCollapsed(_ collapse: Bool) {
        guard collapse != isCollapsed else { return }
        isCollapsed = collapse
        positionBoundaries()
    }

    private func positionBoundaries() {
        guard !arranging else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Keep the request below half a display (larger items get ignored).
        // macOS collapses this item and everything to its left into its chevron.
        let width = NSScreen.screens.map { screen in
            let side = screen.auxiliaryTopRightArea?.width ?? screen.frame.width / 2
            return floor(side * 0.90)
        }.min()
        let hidden = (NSScreen.screens.map { $0.frame.width }.max() ?? 0) + 1
        beforeBattery.length = isCollapsed && low ? (width ?? hidden) : hidden
        afterBattery.length = isCollapsed && !low ? (width ?? hidden) : hidden
        CATransaction.commit()
    }
}

extension NSScreen {
    var hushBarHeight: CGFloat {
        let inset = frame.maxY - visibleFrame.maxY
        return inset > 0 && inset < 64 ? inset : max(safeAreaInsets.top, NSStatusBar.system.thickness)
    }
}
