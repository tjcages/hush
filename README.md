# Hush

Hush keeps app menus and extra icons out of the way on macOS 27. Click the date or time to open your default calendar. The Control Center switches still open Control Center.

## Use

Open Hush for settings. Close the window to keep Hush running without a menu bar or Dock icon. **Launch at login** starts it quietly by default.

Search for **Hush** or **Menu Bar** in Spotlight or Raycast. The four launchers open settings, pause, resume, or quit. Pause temporarily shows the menus and icons and restores Notification Center. Resume reapplies your choices. A fresh launch also ends a pause.

- **Show App Menus on Hover** reveals File, Edit, and the other menus after the app name. This preference stays set when you quit.
- **Show Extra Icons on Hover** tucks away the icons left of the battery markers. The native battery appears on hover or whenever charge is below 50% while charging or at most 30% otherwise. macOS may show a double chevron depending on display layout. A new badge on a tucked icon won’t automatically reveal it.
- **Open Calendar from Clock** sends a plain left click to the Mac’s default webcal handler. Modified clicks keep their normal behavior. Turn the switch off to restore Notification Center.

Quit Hush to restore the normal clock and status icons. The clock shortcut uses Accessibility. Hush never requests Screen Recording or reads calendar data.

Hush shows the native Wi-Fi item when macOS reports an active metered Wi-Fi or cellular connection. It stays visible without hovering. Click it to open the usual Wi-Fi menu. Pause or quit Hush to restore your prior Wi-Fi item preference. Spotlight stays a separate setting in System Settings > Menu Bar. Focus, Screen Mirroring, and Display use Show When Active. Sound stays in Control Center, which keeps the headphones off the bar.

## Commands

Build with the macOS 27 SDK on Apple silicon. The first build also fetches [menubar-app-settings](https://github.com/tjcages/menubar-app-settings), the settings window.

| Command | Action |
| --- | --- |
| `./hush build` | Install Hush and the four search actions |
| `./hush test` | Check both battery thresholds |
| `./hush run` | Build and start in the background |
| `./hush settings` | Open the settings window |
| `./hush pause` | Temporarily disable Hush |
| `./hush resume` | Restore the saved switches |
| `./hush arrange` | Show the two battery position markers and the Wi-Fi item |
| `./hush on` | Show app menus on hover |
| `./hush off` | Always show app menus |
| `./hush status` | Read the app menu preference |
| `./hush quit` | Quit Hush and keep the app menu preference |

## Icon order

macOS remembers the order of menu bar icons. To set it up on another Mac, use `./hush arrange`, then Command-drag the items into this order from left to right.

1. Extra apps
2. Right-pointing chevron, system battery, left-pointing chevron
3. Wi-Fi, active controls, Control Center, and the clock

Run `./hush run` to return to automatic mode. For a 30% unplugged simulation, quit Hush and run `open ~/Applications/Hush.app --args --low`. Quit and open normally to resume live readings.

## How it works

[MenuHover.swift](Sources/MenuHover.swift) sets the undocumented global preference `MenuBarShowMenuItemsOnHover`. Remove it with `defaults delete -g MenuBarShowMenuItemsOnHover` if Hush is unavailable.

[Battery.swift](Sources/Battery.swift) reads the internal battery through IOKit. [IconHover.swift](Sources/IconHover.swift) switches the overflow boundary on power changes. [ClockClick.swift](Sources/ClockClick.swift) checks the system clock’s Accessibility identifier before handling a click. Both behaviors depend on macOS details that can change in future updates.

[Settings.swift](Sources/Settings.swift) is the settings window. [AppDelegate.swift](Sources/AppDelegate.swift) manages login, pause, and preferences. [Launcher.swift](Sources/Launcher.swift) routes the small apps in `~/Applications/Hush Actions` to the adjacent `Hush.app` through Launch Services. Keep the app and its actions together.
