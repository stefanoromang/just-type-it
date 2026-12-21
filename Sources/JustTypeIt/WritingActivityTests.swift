// Created by Stefano Roman Gunness · MIT License
import AppKit

@MainActor enum WritingActivityTests {
    static func run() -> Int32 {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let model = EditorModel(store: Store(directory: directory))
        let view = NSTextView()
        let delegate = TextEditorView.Coordinator(model)
        view.delegate = delegate; model.textView = view
        func counts(_ tool: Int, _ other: Int) -> Bool {
            model.activity.toolEdits == tool && model.activity.otherEdits == other
        }
        model.load(Document(title: "Fixture", text: "Hi"))
        guard counts(0, 0) else { return 1 }
        view.string = "Hello"; view.didChangeText()
        model.textChanged(view.string) // Duplicate notification, not a second edit.
        guard counts(0, 1) else { return 1 }
        model.applyWritingTool(.uppercase)
        model.applyWritingTool(.uppercase) // No-op.
        guard model.text == "HELLO", counts(1, 1) else { return 1 }
        guard !model.replace(NSRange(location: 100, length: 1), with: "x"), counts(1, 1) else { return 1 }
        model.textView = nil
        model.insertAtCursor("!")
        guard counts(2, 1) else { return 1 }
        model.load(Document(title: "Next fixture", text: "Existing text"))
        guard counts(0, 0) else { return 1 }
        model.textView = view
        func change(_ text: String) {
            view.string = text
            view.setSelectedRange(NSRange(location: text.utf16.count, length: 0))
            view.didChangeText()
        }
        change(";thx")
        guard model.text == "Thank you for your time and consideration.", counts(1, 1) else { return 1 }
        model.store.prefs.languages = ["en"]
        change("teh"); change("teh ")
        guard model.text == "the ", counts(2, 3) else { return 1 }
        print("PASS writing activity: baseline, unattributed change, duplicate event, tool, no-op, invalid range, headless replacement, document switch, snippet, autocorrection")
        return 0
    }
}
