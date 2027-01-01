# Hush

- Keep the Apple menu, app name, and all window UI untouched. Use the global macOS 27 preference `MenuBarShowMenuItemsOnHover` for app menus and preserve it on quit.
- Keep standard icon spacing. Allow native overflow for the extra icons left of Hush. Keep Control Center, the clock, and active system items visible. Leave Sound in Control Center. Reveal the native battery on hover or below 50% while charging and at 30% or less otherwise. Do not show a Hush icon, even on hover. Preserve the invisible battery boundaries and their autosave names. Never add covers, screen capture, app injection, or whole-bar auto-hide.
- Use the native Wi-Fi item only while macOS reports active metered Wi-Fi or cellular. Keep it right of the left-pointing battery marker so it never hides with the hover group, and restore the prior visibility preference on pause or quit. Don’t inspect network names or add a second status item.
- Only redirect an unmodified left click on the system clock to the default calendar. Leave the adjacent Control Center button and all other clicks alone. Do not prompt on launch.
- Build outside Documents with `./hush run` to avoid signing problems.
- Test hover, pointer exit, normal and low battery, the clock, and Control Center separately. Quit must restore normal right-side behavior without changing whole-bar visibility.
- Opening Hush should show one compact settings window. Login launches silently by default and respects opt-out. Closing the window keeps Hush running.
- Keep Settings, Pause, Resume, and Quit searchable under both Hush and Menu Bar in Spotlight and Raycast. Pause must preserve the user’s configured switches. Test the launchers from a running and stopped app.

- Verify Launch at login through the Hush switch or `SMAppService.mainApp.status`. Never run `sfltool` for this check. It prompts for administrator access on each invocation on this Mac.

## Linear

Team Off-brand (`OFF`), project Hush. Search before creating issues, move issues to In Progress when work starts and Done with evidence when it ships.
- The settings window uses the shared kit, menubar-app-settings. Change shared styling there, never per app.
