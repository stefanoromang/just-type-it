// Just Type It – created by Stefano Roman Gunness · MIT License
import AppKit

@MainActor enum Release19Tests {
    static func run() -> Int32 {
        var failures = 0
        func check(_ number: Int, _ name: String, _ valid: Bool) {
            if !valid { failures += 1 }
            print(valid ? "PASS" : "FAIL", "feature \(number):", name)
        }
        let cases: [(WritingTool, String, String)] = [
            (.sentenceCase, "hELLO WORLD. hOW ARE YOU?", "Hello world. How are you?"),
            (.titleCase, "a BETTER message", "A Better Message"),
            (.uppercase, "Olá, mañana", "OLÁ, MAÑANA"), (.lowercase, "OLÁ, MAÑANA", "olá, mañana"),
            (.tidySpaces, "  hello   world \n next\tline  ", "hello world\nnext line"),
            (.compactBlankLines, "one\n\n\n  \ntwo", "one\n\ntwo"),
            (.sortLines, "pear\nApple\nbanana", "Apple\nbanana\npear"),
            (.uniqueLines, "one\ntwo\none\nOne", "one\ntwo\nOne"),
            (.bullets, "one\n- two\n3. three", "- one\n- two\n- three"),
            (.numbered, "• one\n- two\n9) three", "1. one\n2. two\n3. three"),
        ]
        for (index, item) in cases.enumerated() { check(index + 1, item.0.label, item.0.apply(item.1) == item.2) }
        check(1, "Spanish sentence case", WritingTool.sentenceCase.apply("¿cÓMO ESTÁS? ¡mUY BIEN!") == "¿Cómo estás? ¡Muy bien!")
        let modes: [(RewriteMode, String)] = [(.welcome, "promises"), (.thanks, "commitments"), (.support, "refunds"), (.explain, "already correct"), (.social, "claims"), (.bilingual, "English")]
        for (index, item) in modes.enumerated() { check(index + 11, item.0.label, item.0.instruction.contains(item.1) && !item.0.worksOffline) }
        check(16, "Bilingual protected details", Rewriter.bilingualPreservesDetails("Order A729: 24", "English:\nOrder A729: 24\nEspañol:\nPedido A729: 24")
              && !Rewriter.bilingualPreservesDetails("Order A729: 24", "English:\nOrder A729: 24\nEspañol:\nPedido B729: 24")
              && !RewriteMode.bilingual.languageInstruction.contains("Keep the original"))
        let prefs = try? JSONDecoder().decode(Prefs.self, from: Data("{\"wordTarget\":-20,\"editorFontSize\":999}".utf8))
        check(17, "Word target and bounded progress", WritingProgress.fraction(words: 200, target: 100) == 1 && WritingProgress.fraction(words: -1, target: 100) == 0 && WritingProgress.fraction(words: 5, target: 0) == 0 && prefs?.wordTarget == 0)
        let model = EditorModel(); model.text = "keep THIS unchanged"
        let view = NSTextView(); view.allowsUndo = true; view.string = model.text
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = view; model.textView = view
        view.setSelectedRange(NSRange(location: 5, length: 4)); model.applyWritingTool(.lowercase)
        check(18, "Editor selection survives view/tool workflow", model.text == "keep this unchanged" && view.string == model.text)
        view.undoManager?.undo()
        check(18, "Offline tool undo", view.string == "keep THIS unchanged")
        check(19, "Text size migration", prefs?.editorFontSize == 28 && ((try? JSONDecoder().decode(Prefs.self, from: Data("{}".utf8)))?.editorFontSize == 16))
        let wordPrefs = try? JSONDecoder().decode(Prefs.self, from: Data("{\"wordTarget\":999999,\"editorFontSize\":-10}".utf8))
        check(17, "Word goal and font boundaries", wordPrefs?.wordTarget == 100_000 && wordPrefs?.editorFontSize == 12)
        let issue = Issue(range: NSRange(location: 0, length: 3), original: "teh", replacements: ["the"], group: .correctness, kind: "Spelling", title: "Spelling", explanation: "Use the", source: .ai)
        let report = SuggestionTools.report([issue])
        check(20, "Suggestion report", report.contains("1 suggestions") && report.contains("AI suggestion") && report.contains("`teh`") && report.contains("`the`"))
        if let logo = Brand.logo { print("PASS supplied brand artwork loads", logo.size) }
        else { failures += 1; print("FAIL supplied brand artwork missing") }
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let contrast = [Brand.canvasColor, Brand.panelColor, Brand.paperColor, Brand.cardColor].map { Brand.textContrast(on: $0, appearance: appearance) }.min() ?? 0
            let valid = contrast >= 4.5
            if !valid { failures += 1 }
            print(valid ? "PASS" : "FAIL", "Primary text contrast", appearance.rawValue, String(format: "%.1f:1", contrast))
        }
        print(failures == 0 ? "RELEASE 1.9: ALL PASS" : "RELEASE 1.9: \(failures) FAILED")
        return failures == 0 ? 0 : 1
    }

    static func ai() -> Int32 {
        let cases: [(RewriteMode, String, [String])] = [
            (.welcome, "Welcome Ana to the restaurant operations team.", ["Ana", "team"]),
            (.thanks, "Thank Marco for reviewing the supplier contract.", ["Marco", "contract"]),
            (.support, "The delivery arrived late. The customer is asking for the tracking details.", ["delivery", "tracking"]),
            (.explain, "Explain why 'she go' should be 'she goes'.", ["she", "goes"]),
            (.social, "Our inventory guide helps restaurants organize weekly stock checks.", ["inventory", "restaurants"]),
            (.bilingual, "Please send order A729 for 24 boxes by Friday.", ["English:", "Español:", "A729", "24"]),
        ]
        var failures = 0
        let semaphore = DispatchSemaphore(value: 0)
        Task { @MainActor in
            for item in cases {
                let start = Date()
                let result = await Rewriter.versions(of: item.1, mode: item.0, count: 1).first ?? ""
                let valid = !result.isEmpty && item.2.allSatisfy { result.localizedCaseInsensitiveContains($0) }
                if !valid { failures += 1 }
                print(valid ? "PASS" : "FAIL", item.0.label, String(format: "%.2fs", Date().timeIntervalSince(start)), "→", result)
            }
            semaphore.signal()
        }
        while semaphore.wait(timeout: .now()) == .timedOut { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        print(failures == 0 ? "RELEASE 1.9 AI: ALL PASS" : "RELEASE 1.9 AI: \(failures) FAILED")
        return failures == 0 ? 0 : 1
    }
}
