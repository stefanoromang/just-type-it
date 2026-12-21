// Just Type It – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Works in any app: press ⌃⌥G with text selected to check it in a floating panel,
/// then paste the corrected text back.
@MainActor
final class QuickCheck {
    static let shared = QuickCheck()
    private var panel: NSPanel?
    private var sourceApp: NSRunningApplication?
    private var sourceElement: AXUIElement?
    private var sourceRange: NSRange?
    private var originalText = ""
    private var sourceSnapshot: String?
    private var hotKeyRef: EventHotKeyRef?

    func installHotkey() {
        let id = EventHotKeyID(signature: OSType(0x4A54_4954), id: 1) // 'JTIT'
        RegisterEventHotKey(UInt32(kVK_ANSI_G), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    func run() {
        sourceApp = NSWorkspace.shared.frontmostApplication
        if sourceApp?.bundleIdentifier == Bundle.main.bundleIdentifier { sourceApp = nil }
        sourceElement = nil; sourceRange = nil; sourceSnapshot = nil
        if let app = sourceApp {
            let ax = AXUIElementCreateApplication(app.processIdentifier)
            if let el = FocusedEditor.resolve(app: ax, pid: app.processIdentifier, bundleID: app.bundleIdentifier ?? "") {
                sourceElement = el
                sourceRange = AccessibilityEdit.selection(el)
                sourceSnapshot = FocusedEditor.string(el, kAXValueAttribute)
            }
        }
        Task {
            let text = await copySelection()
            guard let text, !text.isEmpty else {
                show(text: "", canReplace: false, note: "Select some text in any app, then press ⌃⌥G. (Allow Accessibility for Just Type It in System Settings › Privacy & Security if nothing happens.)")
                return
            }
            originalText = text
            show(text: text, canReplace: true)
        }
    }

    func show(text: String, canReplace: Bool, note: String? = nil) {
        panel?.close()
        let model = EditorModel()
        model.text = text
        let view = QuickCheckView(model: model, original: text, canReplace: canReplace && sourceApp != nil, note: note) { [weak self] result in
            self?.finish(result)
        }
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 760, height: 520), styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .utilityWindow],
                        backing: .buffered, defer: false)
        p.title = "Just Type It – Quick Check"
        p.isFloatingPanel = true
        p.level = .floating
        p.contentView = NSHostingView(rootView: view)
        p.center()
        p.isReleasedWhenClosed = false
        NSApp.activate(ignoringOtherApps: true)
        p.makeKeyAndOrderFront(nil)
        panel = p
    }

    private func finish(_ result: String?) {
        panel?.close()
        guard let result, let app = sourceApp else { return }
        app.activate()
        Task { @MainActor in
            guard await Self.waitUntilFrontmost(app) else {
                copyWithNotice(result, "Couldn't switch back to \(app.localizedName ?? "the app"). The corrected text is on your clipboard; press ⌘V to paste it.")
                return
            }
            if let el = sourceElement, let range = sourceRange, let full = FocusedEditor.string(el, kAXValueAttribute),
               full == sourceSnapshot, TextUtil.substring(full, range) == originalText,
               await AccessibilityEdit.apply(editor: el, appPID: app.processIdentifier, bundleID: app.bundleIdentifier ?? "",
                                             snapshot: full, range: range, original: originalText, replacement: result) { return }
            copyWithNotice(result, "The original selection could not be verified. The corrected text is on your clipboard; select where it belongs and press ⌘V.")
        }
    }

    /// Waits (up to 2 s) until the given app is really in front, so a paste never lands in the wrong window.
    static func waitUntilFrontmost(_ app: NSRunningApplication) async -> Bool {
        for _ in 0..<40 {
            if NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier {
                try? await Task.sleep(nanoseconds: 120_000_000)   // let its window take focus
                return !Task.isCancelled && NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return false
    }

    /// Saves every clipboard item and format, so restoring never loses images or rich text.
    static func saveClipboard() -> [[NSPasteboard.PasteboardType: Data]] {
        (NSPasteboard.general.pasteboardItems ?? []).map { item in
            var d: [NSPasteboard.PasteboardType: Data] = [:]
            for t in item.types { if let v = item.data(forType: t) { d[t] = v } }
            return d
        }
    }

    static func restoreClipboard(_ items: [[NSPasteboard.PasteboardType: Data]], ifUnchangedSince change: Int) {
        let pb = NSPasteboard.general
        guard pb.changeCount == change else { return }   // the user copied something new meanwhile
        pb.clearContents()
        let objs = items.map { d -> NSPasteboardItem in let it = NSPasteboardItem(); for (t, v) in d { it.setData(v, forType: t) }; return it }
        if !objs.isEmpty { pb.writeObjects(objs) }
    }

    /// Pastes text into the frontmost app's current selection, then restores the clipboard.
    func pastePublic(_ text: String) {
        let pb = NSPasteboard.general
        let saved = Self.saveClipboard()
        pb.clearContents()
        pb.setString(text, forType: .string)
        pb.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        let change = pb.changeCount
        sendKey(CGKeyCode(kVK_ANSI_V))
        Task { @MainActor in
            // Electron apps (Slack, Teams, Notion) read the clipboard slowly; wait before restoring.
            try? await Task.sleep(nanoseconds: 900_000_000)
            Self.restoreClipboard(saved, ifUnchangedSince: change)
        }
    }

    func copySelectionPublic() async -> String? { await copySelection() }

    private func copySelection() async -> String? {
        // Accessibility first, then ⌘C as a fallback.
        if AXIsProcessTrusted() {
            let sys = AXUIElementCreateSystemWide()
            if let f = FocusedEditor.element(sys, kAXFocusedUIElementAttribute),
               let s = FocusedEditor.string(f, kAXSelectedTextAttribute), !s.isEmpty { return s }
        } else {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
        }
        let pb = NSPasteboard.general
        let saved = Self.saveClipboard()
        let before = pb.changeCount
        sendKey(CGKeyCode(kVK_ANSI_C))
        for _ in 0..<50 {
            try? await Task.sleep(nanoseconds: 20_000_000)
            if pb.changeCount != before { break }
        }
        guard pb.changeCount != before else {
            return nil
        }
        let s = pb.string(forType: .string)
        Self.restoreClipboard(saved, ifUnchangedSince: pb.changeCount)
        return s
    }

    private func sendKey(_ code: CGKeyCode) {
        let src = CGEventSource(stateID: .combinedSessionState)
        let d = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true)
        let u = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)
        d?.flags = .maskCommand
        u?.flags = .maskCommand
        d?.post(tap: .cghidEventTap)
        u?.post(tap: .cghidEventTap)
    }
}

struct QuickCheckView: View {
    @ObservedObject private var theme = WritingTheme.shared
    private var appearance: WritingAppearance { theme.mode }
    @ObservedObject var model: EditorModel
    let original: String
    let canReplace: Bool
    var note: String?
    let done: (String?) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let note {
                Text(note).padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HSplitView {
                    TextEditorView(model: model).frame(minWidth: 380)
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            if model.issues.isEmpty {
                                Label("Looks great!", systemImage: "checkmark.seal.fill").foregroundStyle(.green).padding(.top, 30)
                            }
                            ForEach(model.issues) { IssueCard(issue: $0, model: model) }
                        }.padding(12)
                    }.frame(minWidth: 280, maxWidth: 340)
                }
            }
            Divider()
            HStack {
                Text("Score \(model.metrics.overall)").font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                if model.aiChecking { ProgressView().controlSize(.small); Text("AI checking…").font(.caption).foregroundStyle(.secondary) }
                Spacer()
                Button("Fix all") { model.acceptAll() }.disabled(model.issues.isEmpty)
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(model.text, forType: .string)
                }
                Button("Cancel") { done(nil) }.keyboardShortcut(.cancelAction)
                if canReplace {
                    Button("Replace in app") { done(model.text) }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
                }
            }.padding(12)
        }
        .onAppear { if note == nil { model.recheck(immediate: true) } }
        .background(appearance.isSR ? appearance.canvas : Color.clear)
        .foregroundColor(appearance.ink).tint(appearance.isSR ? appearance.actionText : nil)
    }
}
