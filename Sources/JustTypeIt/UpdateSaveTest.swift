import Foundation

extension SelfTest {
    static func updateSave() -> Int32 {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = Store(directory: root), editor = EditorModel(store: store)
        editor.load(store.documents[0]); editor.textChanged("Last keystroke before quit")
        guard store.saveNow(), Store(directory: root).documents.first?.text == editor.text else { return 1 }
        do { try FileManager.default.removeItem(at: root) } catch { return 1 }
        guard !store.saveNow() else { return 1 }
        print("PASS: quit-time save persists the last edit and reports failed writes")
        return 0
    }
}
