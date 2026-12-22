import Foundation

let en = try String(contentsOfFile: "clean-corpus.txt", encoding: .utf8)
let es = try String(contentsOfFile: "spanish-clean.txt", encoding: .utf8)
let edge = "👩🏽‍💻 e\u{301} l’été don't co-op a-- 42-٥ 東京 한글🙂"
let docs = ["", "......", edge, String(en.prefix(700)), en, es, String(repeating: en + es + edge + "\n", count: 3)]
let oracle = try NSRegularExpression(pattern: "[\\p{L}\\p{N}][\\p{L}\\p{N}'’\\-]*")
for doc in docs {
    let ns = doc as NSString
    let want = oracle.matches(in: doc, range: NSRange(location: 0, length: ns.length))
    let got = TextUtil.words(doc)
    precondition(got.count == want.count)
    for (a,b) in zip(got, want) {
        precondition(a.range == b.range && a.text.utf8.elementsEqual(ns.substring(with: b.range).utf8))
    }
}
var sum = 0
for _ in 0..<Int(ProcessInfo.processInfo.environment["JTI_LOOPS"] ?? "90")! {
    for doc in docs {
        for span in TextUtil.words(doc) { sum &+= span.range.location + span.range.length + span.text.utf8.count }
    }
}
print("verified \(docs.count) documents; checksum \(sum)")
