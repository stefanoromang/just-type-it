import Foundation

// Headless: swiftc Sources/JustTypeIt/{TextUtil,SentenceGrouping}.swift Tests/JustTypeItTests/SentenceGroupingTests.swift -o "$OUT/tests" && "$OUT/tests"
@main struct SentenceGroupingTests {
    static func main() {
        let text = "🙂 Alpha omega.\nFine.\nBeta tail."
        let ns = text as NSString
        let visible = ["Beta", "omega", "tail", "Alpha"].map { ns.range(of: $0) }
        let groups = SentenceGrouping.groups(visible, in: text, start: \.location)
        precondition(groups.map(\.number) == [3, 1])
        precondition(groups.map(\.items) == [[visible[0], visible[2]], [visible[1], visible[3]]])
        precondition(SentenceGrouping.groups(Array(visible.prefix(1)), in: text, start: \.location).map(\.items) == [[visible[0]]])
        precondition(SentenceGrouping.groups([NSRange](), in: text, start: \.location).isEmpty)
        print("PASS sentence grouping: filtered inputs, priority order, UTF-16 ranges and empty list")
    }
}
