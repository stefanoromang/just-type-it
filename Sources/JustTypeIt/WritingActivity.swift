// Created by Stefano Roman Gunness · MIT License

/// Counts editor changes since the document was opened, not characters or authors.
struct WritingActivity {
    private(set) var toolEdits = 0
    private(set) var otherEdits = 0

    mutating func record(tool: Bool) {
        if tool { toolEdits += 1 } else { otherEdits += 1 }
    }
}
