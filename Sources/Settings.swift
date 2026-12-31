import AppKit
import ServiceManagement
import SwiftUI

@MainActor
func makeSettingsWindow(model: AppDelegate) -> PanelWindow {
    PanelWindow(title: "Hush Settings") { Settings(model: model) }
}

private struct Settings: View {
    @ObservedObject var model: AppDelegate

    var body: some View {
        VStack(spacing: 0) {
            PanelHeader(title: "Hush", doodle: .wave) {
                Button(model.paused ? "Resume" : "Pause") {
                    model.perform(model.paused ? .resume : .pause)
                }
                Button("Quit") { model.perform(.quit) }
            }
            PanelGroup {
                PanelToggle("Show app menus on hover", model.menusEnabled, model.setMenus)
                PanelToggle("Show extra icons on hover", model.iconsEnabled, model.setIcons)
                PanelToggle("Open calendar from clock", model.clockEnabled, model.setClock)
                if model.needsAccessibility {
                    PanelLink("Allow Hush in Accessibility...") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                    }
                }
            }
            .disabled(model.paused)
            .animation(.easeOut(duration: 0.2), value: model.paused)
            PanelDivider()
            PanelGroup {
                if model.loginStatus == .requiresApproval {
                    PanelLink("Allow Hush in Login Items...") { SMAppService.openSystemSettingsLoginItems() }
                } else {
                    PanelToggle("Launch at login", model.loginStatus == .enabled, model.setLogin)
                }
            }
            PanelClose { model.closeSettings() }
        }
        .frame(width: 332)
        .alert("Hush", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button("OK") { model.problem = nil }
        } message: { Text(model.problem ?? "") }
    }
}
