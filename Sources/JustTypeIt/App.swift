// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import SwiftUI

@main
struct JustTypeItApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = Store.shared
    @StateObject private var model = EditorModel()

    var body: some Scene {
        Window("Just Type It", id: "main") {
            MainView(model: model, store: store)
                .frame(minWidth: 1000, minHeight: 640)
        }
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Just Type It") { AppDelegate.showAbout() }
            }
            CommandGroup(after: .newItem) {
                Button("New Document") { NotificationCenter.default.post(name: .newDocument, object: nil) }
                    .keyboardShortcut("n")
                Button("Open…") { NotificationCenter.default.post(name: .openDocument, object: nil) }
                    .keyboardShortcut("o")
                Button("Export…") { NotificationCenter.default.post(name: .exportDocument, object: nil) }
                    .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandMenu("Check") {
                Button("Toggle Focus Writing") { NotificationCenter.default.post(name: .toggleFocusWriting, object: nil) }
                    .keyboardShortcut("f", modifiers: [.command, .option])
                Button("Run AI Check Now") { Task { await model.runAI() } }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                Button("Accept All Suggestions") { model.acceptAll() }
                    .keyboardShortcut("a", modifiers: [.command, .option])
                Button("Next Suggestion") { model.navigateSuggestion() }.keyboardShortcut("]", modifiers: [.command, .option])
                Button("Previous Suggestion") { model.navigateSuggestion(backwards: true) }.keyboardShortcut("[", modifiers: [.command, .option])
            }
        }

        MenuBarExtra("Just Type It", systemImage: "character.cursor.ibeam") {
            MenuBarContent(store: store)
        }

        Settings {
            SettingsView(store: store)
        }
    }
}

extension Notification.Name {
    static let newDocument = Notification.Name("jti.newDocument")
    static let openDocument = Notification.Name("jti.openDocument")
    static let exportDocument = Notification.Name("jti.exportDocument")
    static let toggleFocusWriting = Notification.Name("jti.toggleFocusWriting")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ n: Notification) {
        if CommandLine.arguments.contains("--self-test") {
            exit(MainActor.assumeIsolated { SelfTest.run() })
        }
        WritingTheme.shared.mode.apply()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.servicesProvider = ServiceProvider()
        NSUpdateDynamicServices()
        MainActor.assumeIsolated {
            RewriteAnywhere.shared.install()
            QuickCheck.shared.installHotkey()
            let p = Store.shared.prefs
            if p.checkEverywhere { Everywhere.shared.start() }
            if !p.onboarded { Onboarding.show() }
            LoginItem.set(p.launchAtLogin)
            if Bundle.main.bundleIdentifier == "com.stefano.justtypeit" { MacUpdates.shared.start() }
            // Started at login: stay in the menu bar, don't open the window.
            if CommandLine.arguments.contains("--background") || NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword: keyAELaunchedAsLogInItem) != nil {
                DispatchQueue.main.async { NSApp.windows.filter { $0.title == "Just Type It" }.forEach { $0.close() } }
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { AppDelegate.openMain() }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard Store.shared.saveNow() else {
            let alert = NSAlert()
            let spanish = Store.shared.prefs.interfaceLanguage == .spanish
            alert.messageText = spanish ? "No se pudieron guardar los documentos" : "Could not save your documents"
            alert.informativeText = spanish ? "El editor seguirá abierto. Libera espacio o exporta el texto." : "The editor will stay open. Free disk space or export your text."
            alert.runModal()
            return .terminateCancel
        }
        return .terminateNow
    }

    /// Set by the menu bar view; SwiftUI's way to (re)create the editor window after it was closed.
    @MainActor static var openWindowAction: OpenWindowAction?

    static func openMain() {
        NSApp.activate(ignoringOtherApps: true)
        if let w = NSApp.windows.first(where: { ($0.title == "Just Type It" || $0.identifier?.rawValue == "main") && $0.canBecomeMain }) {
            w.makeKeyAndOrderFront(nil)
        } else {
            MainActor.assumeIsolated { openWindowAction?(id: "main") }
        }
    }

    static func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Just Type It",
            .credits: NSAttributedString(string: "Created by Stefano Roman Gunness\nA free, private AI writing assistant for Mac.\nMIT License"),
        ])
    }
}

/// "Check with Just Type It" in every app's Services menu (right-click selected text).
final class ServiceProvider: NSObject {
    @objc func checkText(_ pboard: NSPasteboard, userData: String, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let s = pboard.string(forType: .string), !s.isEmpty else { return }
        MainActor.assumeIsolated { QuickCheck.shared.show(text: s, canReplace: false) }
    }
}

struct MenuBarContent: View {
    @ObservedObject var store: Store
    @ObservedObject var everywhere = Everywhere.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let _ = { AppDelegate.openWindowAction = openWindow }()
        if everywhere.running {
            if !everywhere.isTrusted {
                Text("⚠️ Allow Accessibility to check other apps")
                Button("Open Accessibility Settings…") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }
            } else {
                if let until = everywhere.pausedUntil { Text("⏸ Paused until \(until.formatted(date: .omitted, time: .shortened))") }
                else { Text("✓ Checking as you type in every app") }
                if !everywhere.currentApp.isEmpty { Text("\(everywhere.currentApp): \(everywhere.issueCount) suggestion\(everywhere.issueCount == 1 ? "" : "s")") }
                Text(everywhere.fieldStatus)
                if store.prefs.aiEverywhere {
                    Text(everywhere.aiWorking ? "AI is reviewing your writing…" : AIEngine.available ? "On-device AI suggestions are enabled" : AIEngine.unavailableReason)
                }
                if let error = everywhere.editError { Text(error) }
            }
        }
        Toggle("Check in All Apps", isOn: Binding(get: { store.prefs.checkEverywhere }, set: { v in
            store.prefs.checkEverywhere = v
            v ? Everywhere.shared.start() : Everywhere.shared.stop()
        }))
        Toggle("AI Suggestions in All Apps", isOn: $store.prefs.aiEverywhere)
        Toggle("Correctness Only", isOn: $store.prefs.correctnessOnly)
        Menu("Pause Checking") {
            Button("For 1 Hour") { everywhere.pausedUntil = Date().addingTimeInterval(3600) }
            Button("Until Tomorrow") { everywhere.pausedUntil = Calendar.current.startOfDay(for: Date().addingTimeInterval(86400)) }
            if everywhere.pausedUntil != nil { Button("Resume Now") { everywhere.pausedUntil = nil } }
        }
        LanguageMenu(store: store)
        if let app = NSWorkspace.shared.menuBarOwningApplication, let bid = app.bundleIdentifier, bid != Bundle.main.bundleIdentifier {
            Button(store.prefs.excludedApps.contains(bid) ? "Resume in \(app.localizedName ?? bid)" : "Pause in \(app.localizedName ?? bid)") {
                if let i = store.prefs.excludedApps.firstIndex(of: bid) { store.prefs.excludedApps.remove(at: i) } else { store.prefs.excludedApps.append(bid) }
            }
        }
        Divider()
        Button("Open Just Type It") { AppDelegate.openMain() }
        Button("\(store.stats.suggestionsAccepted) fixes accepted so far") { AppDelegate.openMain() }
        Button("Check Selected Text  ⌃⌥G") { QuickCheck.shared.run() }
        Button("Rewrite Selected Text  ⌃⌥R") { RewriteAnywhere.shared.run() }
        Toggle(store.prefs.interfaceLanguage == .spanish ? "Actualizaciones semanales de la app" : "Weekly App Updates", isOn: Binding(get: { MacUpdates.shared.enabled }, set: { MacUpdates.shared.enabled = $0 }))
        Toggle("Launch at Login", isOn: Binding(get: { store.prefs.launchAtLogin }, set: { v in
            store.prefs.launchAtLogin = v
            LoginItem.set(v)
        }))
        Divider()
        Button("About Just Type It") { AppDelegate.showAbout() }
        Button("Quit Just Type It") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
