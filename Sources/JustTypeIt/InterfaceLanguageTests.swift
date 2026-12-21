import Foundation

@MainActor enum InterfaceLanguageTests {
    static func run() -> Int32 {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("jti-language-\(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = Store(directory: dir)
        store.prefs.languages = ["fr"]
        for (choice, review, rewrite) in [(InterfaceLanguage.spanish, "Sugerencias", "Reemplazar"), (.english, "Suggestions", "Replace")] {
            store.prefs.interfaceLanguage = choice
            let restored = Store(directory: dir).prefs
            guard restored.interfaceLanguage == choice, restored.languages == ["fr"],
                  restored.interfaceLanguage.text("Suggestions") == review, restored.interfaceLanguage.text("Replace") == rewrite else {
                print("FAIL persisted interface language or labels:", choice); return 1
            }
        }
        guard RewriteMode.allCases.allSatisfy({ InterfaceLanguage.spanish.text($0.label) != $0.label }) else { return 1 }
        print("PASS both interface languages persist independently of French proofreading; review, replace and all rewrite style labels verified")
        return 0
    }
}
