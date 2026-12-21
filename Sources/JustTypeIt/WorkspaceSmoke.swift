// Native workspace smoke test. All input stays inside this process.
import AppKit
import SwiftUI

@MainActor enum WorkspaceSmoke {
    private static func until(_ description: String, _ condition: () -> Bool) -> Bool {
        let deadline = ProcessInfo.processInfo.systemUptime + 4
        repeat {
            if condition() { print("PASS", description); return true }
            _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02))
        } while ProcessInfo.processInfo.systemUptime < deadline
        print("FAIL", description); return false
    }

    private static func control(_ root: AXUIElement, _ label: String) -> AXUIElement? {
        FocusedEditor.search(roots: [root], maxNodes: 750, maxDepth: 30, children: {
            FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? []
        }) { node in
            let role = FocusedEditor.string(node, kAXRoleAttribute) ?? ""
            return ["AXButton", "AXMenuButton", "AXPopUpButton"].contains(role) &&
                [kAXDescriptionAttribute, kAXTitleAttribute].contains { FocusedEditor.string(node, $0) == label }
        }
    }

    static func checkControls(root: AXUIElement, language: InterfaceLanguage) -> Bool {
        for key in ["New document", "Rewrite or translate selected text", "Review options", "Next suggestion"] {
            let label = language.text(key)
            guard until("accessible control: \(label)", { control(root, label) != nil }) else { return false }
        }
        return true
    }

    static func run() -> Int32 {
        let fm = FileManager.default
        let args = CommandLine.arguments
        guard let path = ProcessInfo.processInfo.environment["JTI_SMOKE_HOME"],
              URL(fileURLWithPath: path).deletingLastPathComponent().lastPathComponent.hasPrefix("jti-workspace."),
              let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
              support.resolvingSymlinksInPath().standardizedFileURL.path == URL(fileURLWithPath: path).appendingPathComponent("Library/Application Support").resolvingSymlinksInPath().standardizedFileURL.path,
              !fm.fileExists(atPath: support.appendingPathComponent("JustTypeIt/documents.json").path),
              let i = args.firstIndex(of: "--locale"), i + 1 < args.count,
              let lang = InterfaceLanguage(rawValue: args[i+1]) else {
            print("FAIL run scripts/smoke-workspace-mac.sh with a fresh private home"); return 2
        }
        print("WORKSPACE-SMOKE-v1", lang.rawValue)
        guard lang != .spanish || lang.text("New document") == "Nuevo documento" else {
            print("FAIL Spanish interface resource missing or changed"); return 1
        }
        let store = Store.shared
        store.prefs.interfaceLanguage = lang
        store.prefs.aiChecks = false
        let draft = Document(title: "Smoke fixture", text: "He dont care.")
        store.documents = [draft]
        let model = EditorModel()
        model.load(draft)
        let size = NSSize(width: 1280, height: 800)
        let host = NSHostingView(rootView: MainView(model: model, store: store).frame(width: size.width, height: size.height))
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.appearance = NSAppearance(named: args.contains("--dark") ? .darkAqua : .aqua)
        panel.contentView = host
        panel.title = "Isolated synthetic workspace"
        panel.hidesOnDeactivate = false
        panel.orderBack(nil)
        defer { panel.orderOut(nil) }
        if args.contains("--appearance-cycle") {
            panel.appearance = nil // Exercise the real application preference, not the screenshot override.
            guard until("live editor mounted", { model.textView != nil }), let editor = model.textView else { return 1 }
            let selection = NSRange(location: 3, length: 4)
            editor.setSelectedRange(selection)
            let cases: [(String, Int, NSAppearance.Name?)] = [("SR Mode Light", 0xffffff, .aqua),
                                          ("Light", 0xfbfefa, .aqua), ("Dark", 0x1b211f, .darkAqua),
                                          ("SR Mode Dark", 0x0a0b10, .darkAqua), ("System", -1, nil)]
            for (mode, paper, native) in cases {
                guard let choice = WritingAppearance(rawValue: mode) else { return 1 }
                choice.select()
                var observed = ""
                guard until("\(mode): native appearance and live editor paper", {
                    host.layoutSubtreeIfNeeded()
                    var rgb = -1
                    editor.effectiveAppearance.performAsCurrentDrawingAppearance {
                        if let color = editor.backgroundColor.usingColorSpace(.sRGB) {
                            rgb = [color.redComponent, color.greenComponent, color.blueComponent].reduce(0) { ($0 << 8) | Int(($1 * 255).rounded()) }
                        }
                    }
                    let expected = paper == -1 ? (editor.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? 0x1b211f : 0xfbfefa) : paper
                    observed = "native=\(NSApp.appearance?.name.rawValue ?? "system") paper=\(String(rgb, radix: 16))"
                    return NSApp.appearance?.name == native && rgb == expected
                }), UserDefaults.standard.string(forKey: WritingAppearance.key) == mode,
                      model.textView === editor, editor.selectedRange() == selection, model.docID == draft.id,
                      editor.string == draft.text, model.text == draft.text else { print("Observed:", observed); return 1 }
            }
            print("PASS five appearances preserve editor, selection and draft")
            return 0
        }
        let app = AXUIElementCreateApplication(getpid())
        guard let windows = FocusedEditor.attribute(app, kAXWindowsAttribute) as? [AXUIElement],
              let root = windows.first(where: { FocusedEditor.string($0, kAXTitleAttribute) == panel.title }) else { print("FAIL synthetic window not exposed"); return 1 }
        guard checkControls(root: root, language: lang), let editor = model.textView else { return 1 }
        func press(_ label: String) -> Bool {
            guard let item = control(root, label), AXUIElementPerformAction(item, kAXPressAction as CFString) == .success else {
                print("FAIL press:", label); return false
            }
            return true
        }
        guard press(lang.text("Goals")), until("toolbar opens goals sheet", { panel.attachedSheet != nil }),
              until("goals sheet has Done", { control(root, "Done") != nil }), press("Done"),
              until("Done closes goals without changing draft", { panel.attachedSheet == nil && editor.string == draft.text }),
              until("fixture correction is actionable", { control(root, "Replace with He doesn't") != nil }),
              press(lang.text("Next suggestion")), until("review navigation selects a real issue", { model.selectedIssueID != nil }),
              press("Replace with He doesn't"), until("review applies only the correction", { model.text == "He doesn't care." && model.text == editor.string }),
              let undo = editor.undoManager, undo.canUndo else { return 1 }
        undo.undo()
        guard until("native undo restores draft", { model.text == draft.text && editor.string == draft.text }) else { return 1 }

        // AppKit key events go to our own first responder, never the system keyboard queue.
        guard panel.makeFirstResponder(editor), panel.firstResponder === editor else { print("FAIL editor focus"); return 1 }
        editor.setSelectedRange(NSRange(location: editor.string.utf16.count, length: 0))
        guard let key = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                                         windowNumber: panel.windowNumber, context: nil, characters: "x", charactersIgnoringModifiers: "x", isARepeat: false, keyCode: 7) else { return 1 }
        panel.sendEvent(key)
        guard until("keyboard edit reaches the draft", { model.text == draft.text + "x" && editor.string == model.text }),
              let enter = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                          windowNumber: panel.windowNumber, context: nil, characters: "\r", charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36) else { return 1 }
        panel.sendEvent(enter)
        let edited = draft.text + "x\n"
        guard until("editor Return inserts a newline without replacing text", { editor.string == edited && model.text == edited }) else { return 1 }
        model.focusMode = true
        guard until("focus exit available", { control(root, "Exit focus") != nil }), until("focus mode hides review", { control(root, lang.text("Next suggestion")) == nil }), press("Exit focus"),
              until("leaving focus restores review and the same editor", { !model.focusMode && model.textView === editor && control(root, lang.text("Next suggestion")) != nil }),
              press(lang.text("New document")), until("sidebar opens a new blank draft", { model.docID != draft.id && model.text.isEmpty && store.documents.count == 2 }) else { return 1 }
        let file = support.appendingPathComponent("JustTypeIt/documents.json")
        guard until("both drafts survive autosave", {
            guard let data = try? Data(contentsOf: file), let docs = try? JSONDecoder().decode([Document].self, from: data) else { return false }
            return docs.count == 2 && docs.contains { $0.id == draft.id && $0.title == draft.title && $0.text == edited } && docs.contains { $0.id == model.docID && $0.text.isEmpty }
        }) else { return 1 }
        return 0
    }
}
