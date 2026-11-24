// Just Type It – created by Stefano Roman Gunness · MIT License
import Foundation
import AppKit
import SwiftUI

@MainActor enum UpgradeTests {
    /// Render the real suggestion controls without editing or saving a user's document.
    static func ui() -> Int32 {
        let model = EditorModel()
        model.text = "Their going to the store tomorrow. He dont care."
        model.issues = RuleEngine.check(model.text, options: CheckOptions())
        model.metrics = Metrics.compute(model.text, issues: model.issues)
        let view = NSHostingView(rootView: SuggestionsPanel(model: model).frame(width: 390, height: 700))
        if CommandLine.arguments.contains("--light") { view.appearance = NSAppearance(named: .aqua) }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 390, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
        if CommandLine.arguments.contains("--light") { window.appearance = NSAppearance(named: .aqua) }
        window.backgroundColor = .windowBackgroundColor
        window.contentView = view
        window.center(); window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { print("FAIL UI rendering unavailable"); return 1 }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        if let index = CommandLine.arguments.firstIndex(of: "--ui-output"), CommandLine.arguments.indices.contains(index + 1), let data = bitmap.representation(using: .png, properties: [:]) {
            do { try data.write(to: URL(fileURLWithPath: CommandLine.arguments[index + 1])) }
            catch { print("FAIL UI snapshot:", error); return 1 }
        }
        if let index = CommandLine.arguments.firstIndex(of: "--screen-output"), CommandLine.arguments.indices.contains(index + 1) {
            let capture = Process(); capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            capture.arguments = ["-x", "-l", String(window.windowNumber), CommandLine.arguments[index + 1]]
            do { try capture.run(); capture.waitUntilExit() } catch { print("Snapshot unavailable:", error) }
        }
        let ax = AXUIElementCreateApplication(getpid())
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
        window.orderOut(nil)
        print(query == nil ? "FAIL suggestion search accessibility" : "PASS suggestion search accessibility and native rendering")
        print(searchWorks ? "PASS native search updates visible suggestions" : "FAIL native search updates visible suggestions")
        return query == nil || !searchWorks ? 1 : 0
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
}
