// Just Type It – created by Stefano Roman Gunness · MIT License
import Foundation
import AppKit
import SwiftUI

@MainActor enum UpgradeTests {
    /// Render the real suggestion controls without editing or saving a user's document.
    static func ui() -> Int32 {
        if CommandLine.arguments.contains("--workspace-smoke") {
            guard CommandLine.arguments.contains("--main-window") else { return 2 }
            return WorkspaceSmoke.run()
        }
        let savedStats = Store.shared.stats
        defer { Store.shared.stats = savedStats }
        let model = EditorModel()
        model.text = "Their going to the store tomorrow. He dont care."
        model.issues = RuleEngine.check(model.text, options: CheckOptions())
        model.metrics = Metrics.compute(model.text, issues: model.issues)
        let rewrite = CommandLine.arguments.contains("--rewrite-panel")
        let main = CommandLine.arguments.contains("--main-window")
        let story = CommandLine.arguments.contains("--story")
        let screenshotDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("opencode/jti-screenshot-\(UUID().uuidString)")
        let screenshotStore = Store(directory: screenshotDirectory)
        screenshotStore.prefs.interfaceLanguage = Store.shared.prefs.interfaceLanguage
        let sample = Document(title: "A little clearer. A lot more you.", text: model.text)
        screenshotStore.documents = [sample]
        screenshotStore.saveNow()
        defer { try? FileManager.default.removeItem(at: screenshotDirectory) }
        if main { model.docID = sample.id }
        let size = main ? NSSize(width: 1280, height: 800) : story ? NSSize(width: 640, height: 560) : rewrite ? NSSize(width: 600, height: 680) : NSSize(width: 390, height: 700)
        let content = main ? AnyView(MainView(model: model, store: screenshotStore)) : story ? AnyView(OriginStory()) : rewrite ? AnyView(RewritePanelView(original: "Please send order A729 for 24 boxes by Friday.", aiAvailable: AIEngine.available, replace: { _ in }, copy: { _ in }, close: {})) : AnyView(SuggestionsPanel(model: model))
        let flags: [(String, WritingAppearance)] = [("--sr-light", .srLight), ("--sr-dark", .srDark), ("--light", .light), ("--dark", .dark)]
        let mode = flags.first { CommandLine.arguments.contains($0.0) }?.1
        if let mode { WritingTheme.shared.set(mode) } // Process-only preview; never persist this override.
        let view = NSHostingView(rootView: content.frame(width: size.width, height: size.height))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled], backing: .buffered, defer: false)
        if mode != nil { window.appearance = NSApp.appearance }
        window.backgroundColor = .windowBackgroundColor
        window.contentView = view
        window.center(); window.makeKeyAndOrderFront(nil)
        defer { window.orderOut(nil) }
        NSApp.activate(ignoringOtherApps: true)
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        view.layoutSubtreeIfNeeded()
        if main && CommandLine.arguments.contains("--focus-check") {
            let original = model.text
            let originalView = model.textView
            model.focusMode = true
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            model.focusMode = false
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            guard model.text == original, model.textView === originalView else { print("FAIL focus view rebuilt or changed the editor"); return 1 }
            print("PASS focus view restores panels without replacing editor or text")
        }
        if main && CommandLine.arguments.contains("--font-check") {
            let old = Store.shared.prefs.editorFontSize
            screenshotStore.prefs.editorFontSize = 24; Store.shared.prefs.editorFontSize = 24
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            let valid = model.textView?.font?.pointSize == 24
            screenshotStore.prefs.editorFontSize = old; Store.shared.prefs.editorFontSize = old
            guard valid else { print("FAIL native editor text size did not update"); return 1 }
            print("PASS native editor text size changes without editing writing")
        }
        let focusScreenshot = main && CommandLine.arguments.contains("--focus-view")
        if focusScreenshot {
            model.focusMode = true
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        }
        if rewrite && CommandLine.arguments.contains("--generate-preview") {
            let ax = AXUIElementCreateApplication(getpid())
            let action = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }) {
                let label = (FocusedEditor.string($0, kAXTitleAttribute) ?? "") + (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "")
                return FocusedEditor.string($0, kAXRoleAttribute) == "AXButton" && label.contains("More professional")
            }
            if let action { AXUIElementPerformAction(action, kAXPressAction as CFString) }
            let deadline = Date().addingTimeInterval(15)
            var preview: AXUIElement?
            while preview == nil && Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                preview = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }) {
                    (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "").contains("Editable rewrite preview")
                }
            }
            guard preview != nil else { print("FAIL real rewrite preview did not appear"); return 1 }
            print("PASS real rewrite appears in editable native preview")
        }
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { print("FAIL UI rendering unavailable"); return 1 }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        if let index = CommandLine.arguments.firstIndex(of: "--ui-output"), CommandLine.arguments.indices.contains(index + 1), let data = bitmap.representation(using: .png, properties: [:]) {
            do { try data.write(to: URL(fileURLWithPath: CommandLine.arguments[index + 1])) }
            catch { print("FAIL UI snapshot:", error); return 1 }
        }
        if let index = CommandLine.arguments.firstIndex(of: "--screen-output"), CommandLine.arguments.indices.contains(index + 1) {
            let capture = Process(); capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            capture.arguments = ["-x", "-l", String(window.windowNumber), CommandLine.arguments[index + 1]]
            do {
                try capture.run(); capture.waitUntilExit()
                guard capture.terminationStatus == 0, FileManager.default.fileExists(atPath: CommandLine.arguments[index + 1]) else { print("FAIL screenshot capture"); return 1 }
            } catch { print("FAIL screenshot capture:", error); return 1 }
        }
        let ax = AXUIElementCreateApplication(getpid())
        if story { print("PASS story renders with supplied brand asset"); return 0 }
        if focusScreenshot {
            let exit = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }) {
                let label = (FocusedEditor.string($0, kAXTitleAttribute) ?? "") + (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "")
                return FocusedEditor.string($0, kAXRoleAttribute) == "AXButton" && label.contains("Exit focus")
            }
            print(exit == nil ? "FAIL focus exit control missing" : "PASS focus exit control is accessible")
            return exit == nil ? 1 : 0
        }
        if main {
            // The main workspace is not the standalone, searchable suggestions panel.
            return WorkspaceSmoke.checkControls(root: ax, language: screenshotStore.prefs.interfaceLanguage) ? 0 : 1
        }
        if rewrite {
            let action = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }) {
                let label = (FocusedEditor.string($0, kAXTitleAttribute) ?? "") + (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "")
                return FocusedEditor.string($0, kAXRoleAttribute) == "AXButton" && label.contains("More professional")
            }
            window.orderOut(nil)
            print(action != nil ? "PASS native rewrite actions and rendering" : "FAIL native rewrite action unavailable")
            return action == nil ? 1 : 0
        }
        let query = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }) {
            (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "").contains("Search suggestions")
        }
        var searchWorks = false
        if let query {
            AXUIElementSetAttributeValue(query, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            AXUIElementSetAttributeValue(query, kAXValueAttribute as CFString, "dont" as CFString)
            for down in [true, false] { let event = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: down); event?.post(tap: .cghidEventTap) }
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            searchWorks = model.suggestionQuery == "dont" && model.visibleIssues.count == 1 && model.visibleIssues[0].original == "He dont"
        }
        var correctionWorks = false
        if searchWorks, let button = FocusedEditor.search(roots: [ax], maxNodes: 500, maxDepth: 25, children: { FocusedEditor.attribute($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }, matches: {
            FocusedEditor.string($0, kAXRoleAttribute) == "AXButton" && (FocusedEditor.string($0, kAXDescriptionAttribute) ?? "").contains("Replace with He doesn't")
        }) {
            AXUIElementPerformAction(button, kAXPressAction as CFString)
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            correctionWorks = model.text == "Their going to the store tomorrow. He doesn't care."
        }
        window.orderOut(nil)
        print(query == nil ? "FAIL suggestion search accessibility" : "PASS suggestion search accessibility and native rendering")
        print(searchWorks ? "PASS native search updates visible suggestions" : "FAIL native search updates visible suggestions")
        print(correctionWorks ? "PASS native correction button edits only intended text" : "FAIL native correction button edits only intended text")
        return query == nil || !searchWorks || !correctionWorks ? 1 : 0
    }

    static func ai() -> Int32 {
        let cases: [(RewriteMode, String, [String])] = [
            (.empathetic, "The delivery was delayed and the customer is frustrated. We can share the tracking information.", ["delivery", "tracking"]),
            (.direct, "I was wondering if you could perhaps send the invoice for order A729 by Friday.", ["invoice", "A729", "Friday"]),
            (.subject, "Please review the revised budget for the warehouse project before our meeting.", ["budget"]),
            (.actions, "Ana must send the invoice. Marco must review the contract.", ["Ana", "invoice", "Marco", "contract"]),
            (.followUp, "We discussed the delivery quote last week. I am waiting for the revised quote.", ["quote"]),
            (.decline, "Would you join the project planning meeting?", []),
            (.executive, "The supplier approved the discount. The team will review the updated contract on Friday.", ["supplier", "discount", "Friday"]),
            (.agenda, "Review inventory levels, discuss delivery delays, and compare supplier quotes.", ["inventory", "delivery", "supplier"]),
        ]
        var failures = 0
        let semaphore = DispatchSemaphore(value: 0)
        Task { @MainActor in
            for (index, item) in cases.enumerated() {
                let start = Date()
                let output = await Rewriter.versions(of: item.1, mode: item.0, count: 1).first ?? ""
                let valid = !output.isEmpty && item.2.allSatisfy { output.localizedCaseInsensitiveContains($0) }
                    && (item.0 != .subject || !output.contains("\n"))
                    && (item.0 != .actions && item.0 != .agenda || output.contains("-"))
                if !valid { failures += 1 }
                print(valid ? "PASS" : "FAIL", "AI cycle \(index + 1)", item.0.label, String(format: "%.2fs", Date().timeIntervalSince(start)), "→", output)
            }
            let spanish = await Rewriter.versions(of: "Por favor, revisa el presupuesto actualizado para la reunión del viernes.", mode: .subject, count: 1).first ?? ""
            let spanishOK = !spanish.isEmpty && Language.detect(spanish, among: ["en", "es"]) == "es" && !spanish.contains("\n")
            if !spanishOK { failures += 1 }
            print(spanishOK ? "PASS" : "FAIL", "Spanish subject stays Spanish →", spanish)
            let saved = Store.shared.prefs.preserveDetails
            Store.shared.prefs.preserveDetails = true
            let guarded = await Rewriter.versions(of: "Please send invoice A729 for 24.99 euros by Friday.", mode: .direct, count: 1).first ?? ""
            Store.shared.prefs.preserveDetails = saved
            let guardOK = !guarded.isEmpty && guarded.contains("A729") && guarded.contains("24.99")
            if !guardOK { failures += 1 }
            print(guardOK ? "PASS" : "FAIL", "Protected real-AI rewrite →", guarded)
            let model = EditorModel()
            model.text = "She explained me how the system works."
            let oldRequest = Task { @MainActor in await model.runAI() }
            try? await Task.sleep(nanoseconds: 50_000_000)
            model.textChanged("A different draft.")
            model.textChanged("She explained me how the system works.")
            await oldRequest.value
            let staleOK = !model.issues.contains { $0.source == .ai }
            if !staleOK { failures += 1 }
            print(staleOK ? "PASS" : "FAIL", "AI result rejected after edit-away/edit-back")
            semaphore.signal()
        }
        while semaphore.wait(timeout: .now()) == .timedOut { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        print(failures == 0 ? "UPGRADE AI: ALL PASS" : "UPGRADE AI: \(failures) FAILED")
        return failures == 0 ? 0 : 1
    }

    static func run() -> Int32 {
        var failures = 0
        func check(_ number: Int, _ name: String, _ ok: Bool) {
            if !ok { failures += 1 }
            print(ok ? "PASS" : "FAIL", "cycle \(number):", name)
        }
        let modes: [RewriteMode] = [.empathetic, .direct, .subject, .actions, .followUp, .decline, .executive, .agenda]
        let required = ["Do not invent", "courteous", "single line", "owners", "prior contact", "reason", "decision", "attendees"]
        for (index, mode) in modes.enumerated() {
            check(index + 1, mode.label, !mode.label.isEmpty && mode.instruction.contains(required[index]) && !mode.worksOffline
                && mode.languageInstruction.contains("original language") && RewriteMode.normalized([mode]).first == mode)
        }
        check(3, "Subject output normalization", SuggestionTools.subjectLine("\nSubject: Budget review\nextra") == "Budget review" && SuggestionTools.subjectLine("Asunto: Reunión") == "Reunión")
        func warnings(_ text: String) -> [String] { Proactive.preSendWarnings(text, issues: []).map(\.title) }
        check(9, "Spanish attachment reminder", warnings("Te adjunto la factura.").contains("Mentions an attachment") && !warnings("Revisamos la factura.").contains("Mentions an attachment"))
        check(10, "Placeholder reminder", warnings("Hola [Nombre], revisa {{empresa}}.").contains("Unfilled placeholder")
              && !warnings("See [documentation](https://example.com) and [Company](https://example.com).").contains("Unfilled placeholder"))
        check(11, "Ambiguous dates", warnings("Delivery 03/04/2026.").contains("Ambiguous date") && !warnings("Delivery 24/04/2026.").contains("Ambiguous date")
              && !warnings("Delivery 04/04/2026.").contains("Ambiguous date"))
        check(12, "Spanish tone reminder", warnings("Esto es inaceptable.").contains("Tone may come across as harsh")
              && !warnings("The word incompetently is an adverb.").contains("Tone may come across as harsh"))
        check(13, "Missing promised link", warnings("Aquí tienes el enlace.").contains("Promised link is missing")
              && !warnings("Here is the link: https://example.com").contains("Promised link is missing")
              && !warnings("There is no link below.").contains("Promised link is missing"))
        check(14, "Long paragraph coach", warnings(String(repeating: "word ", count: 121)).contains("Long paragraph")
              && !warnings("Short paragraph.").contains("Long paragraph"))
        let a = Issue(range: NSRange(location: 0, length: 4), original: "very", replacements: [""], group: .clarity, kind: "Style/Filler", title: "Filler", explanation: "Remove excess words")
        let b = Issue(range: NSRange(location: 5, length: 3), original: "teh", replacements: ["the"], group: .correctness, kind: "Spelling", title: "Spelling", explanation: "A typo")
        let c = Issue(range: NSRange(location: 9, length: 4), original: "word", replacements: ["term"], group: .correctness, kind: "AI/Grammar", title: "Word choice", explanation: "Review wording", source: .ai)
        let issues = [a, b, c]
        check(15, "Search suggestions", SuggestionTools.visible(issues, query: " THE ").map(\.id) == [b.id]
              && SuggestionTools.visible(issues, query: "excess").map(\.id) == [a.id] && SuggestionTools.visible(issues, query: "absent").isEmpty)
        check(16, "Priority ordering", SuggestionTools.visible(issues, priority: true).map(\.id) == [b.id, c.id, a.id])
        var options = CheckOptions(); options.correctnessOnly = true
        check(17, "Correctness focus", RuleEngine.check("He dont care. In order to make a decision, we wait.", options: options).allSatisfy { $0.group == .correctness }
              && RuleEngine.check("He dont care.", options: options).contains { $0.replacements.contains("He doesn't") })
        check(18, "AI-only view", SuggestionTools.visible(issues, aiOnly: true).map(\.id) == [c.id])
        let scoped = SuggestionTools.visible(issues, group: .correctness, query: "teh")
        check(19, "Scoped correctness fixes", SuggestionTools.applying(scoped, to: "very teh word") == "very the word"
              && SuggestionTools.applying(scoped, to: "very new word") == "very new word"
              && SuggestionTools.applying([b, b], to: "very teh word") == "very the word")
        check(20, "Suggestion navigation", SuggestionTools.next(issues, current: c.id)?.id == a.id && SuggestionTools.next(issues, current: a.id, backwards: true)?.id == c.id
              && SuggestionTools.next([], current: nil) == nil)
        check(21, "Copy individual correction", SuggestionTools.copyText(b) == "the" && SuggestionTools.copyText(a) == "Remove “very”")
        var prefs = Prefs(); prefs.preserveDetails = true; prefs.correctnessOnly = true; prefs.quickActions[0] = .agenda
        let restored = (try? JSONEncoder().encode(prefs)).flatMap { try? JSONDecoder().decode(Prefs.self, from: $0) }
        check(22, "Protected rewrites and saved preferences", Rewriter.translationPreservesDetails("Order 729: 24 https://example.com", "Pedido 729: 24 https://example.com")
              && !Rewriter.translationPreservesDetails("Order 729: 24", "Order 729: 25") && restored?.preserveDetails == true
              && !Rewriter.translationPreservesDetails("Order A729 costs 24.99", "Order B729 costs 24.99")
              && !Rewriter.translationPreservesDetails("Cost 24.99", "Cost 24,99")
              && restored?.correctnessOnly == true && restored?.quickActions.first == .agenda)
        print(failures == 0 ? "UPGRADE 22: ALL PASS" : "UPGRADE 22: \(failures) FAILED")
        return failures == 0 ? 0 : 1
    }

    static func editor() -> Int32 {
        let originalStats = Store.shared.stats
        defer { Store.shared.stats = originalStats }
        var failures = 0
        func check(_ name: String, _ valid: Bool) { print(valid ? "PASS" : "FAIL", name); if !valid { failures += 1 } }
        let model = EditorModel()
        model.text = "teh report"
        let hint = Issue(range: NSRange(location: 0, length: 3), original: "teh", replacements: [], group: .clarity, kind: "Hint", title: "Hint", explanation: "Review")
        check("Hint without replacement cannot delete text", !model.accept(hint) && model.text == "teh report")
        check("Invalid replacement range is rejected", !model.replace(NSRange(location: 300, length: 2), with: "x") && model.text == "teh report")
        let tv = NSTextView()
        tv.allowsUndo = true
        let editorWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
        editorWindow.contentView = tv
        tv.string = model.text
        model.textView = tv
        var fix = hint; fix.replacements = ["the"]
        let before = Store.shared.stats.suggestionsAccepted
        check("Applying a fix updates model and view immediately", model.accept(fix) && model.text == "the report" && tv.string == model.text)
        check("Accepted fix is counted once", Store.shared.stats.suggestionsAccepted == before + 1)
        let now = Store.shared.stats.suggestionsAccepted
        check("Stale fix is rejected without counting", !model.accept(fix) && model.text == "the report" && Store.shared.stats.suggestionsAccepted == now)
        tv.undoManager?.undo()
        check("Accepted correction can be undone", tv.string == "teh report")
        model.textChanged(tv.string)
        tv.string = "Different draft"
        check("Diverged view is never overwritten", !model.replace(NSRange(location: 0, length: 3), with: "new") && tv.string == "Different draft")
        model.filter = .clarity; model.aiOnly = true; model.suggestionQuery = "query"
        let focus = Store.shared.prefs.correctnessOnly
        model.clearSuggestionFilters()
        check("Clear filters restores every local view filter", model.filter == nil && !model.aiOnly && model.suggestionQuery.isEmpty)
        Store.shared.prefs.correctnessOnly = focus
        check("Invalid substring ranges cannot crash", TextUtil.substring("abc", NSRange(location: -1, length: 1)).isEmpty
              && TextUtil.substring("abc", NSRange(location: 1, length: Int.max)).isEmpty)
        print(failures == 0 ? "EDITOR LOGIC: ALL PASS" : "EDITOR LOGIC: \(failures) FAILED")
        return failures == 0 ? 0 : 1
    }
}
