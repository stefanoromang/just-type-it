import Foundation

enum SentenceGrouping {
    static func groups<Item>(_ items: [Item], in text: String, start: KeyPath<Item, Int>) -> [(number: Int, items: [Item])] {
        guard !items.isEmpty else { return [] }
        let sentences = TextUtil.sentences(text)
        var order: [Int] = []
        var grouped: [Int: [Item]] = [:]
        for item in items {
            // Count sentence starts at or before this UTF-16 offset, including separators with the preceding sentence.
            var lo = 0, hi = sentences.count
            while lo < hi {
                let mid = lo + (hi - lo) / 2
                if sentences[mid].range.location <= item[keyPath: start] { lo = mid + 1 } else { hi = mid }
            }
            let number = max(1, lo)
            if grouped[number] == nil { order.append(number) }
            grouped[number, default: []].append(item)
        }
        return order.map { ($0, grouped[$0]!) }
    }
}
