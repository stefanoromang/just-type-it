// Just Type It – created by Stefano Roman Gunness · MIT License
import Foundation

enum WritingTool: String, CaseIterable, Identifiable {
    case sentenceCase, titleCase, uppercase, lowercase, tidySpaces, compactBlankLines, sortLines, uniqueLines, bullets, numbered
    var id: String { rawValue }
    var label: String {
        switch self {
        case .sentenceCase: "Sentence case"
        case .titleCase: "Title Case"
        case .uppercase: "UPPERCASE"
        case .lowercase: "lowercase"
        case .tidySpaces: "Tidy spaces"
        case .compactBlankLines: "Compact blank lines"
        case .sortLines: "Sort lines A–Z"
        case .uniqueLines: "Remove duplicate lines"
        case .bullets: "Lines to bullets"
        case .numbered: "Lines to numbered list"
        }
    }

    func apply(_ text: String) -> String {
        switch self {
        case .sentenceCase:
            // Explicit case conversion, not proofreading: the user opts in to lowercasing names/acronyms.
            var result = text.lowercased() as NSString
            for match in TextUtil.matches("(^[\\s¿¡]*|[.!?\\n][\\s¿¡]*)(\\p{L})", in: result as String, caseInsensitive: false).reversed() {
                let range = match.range(at: 2)
                result = result.replacingCharacters(in: range, with: result.substring(with: range).uppercased()) as NSString
            }
            return result as String
        case .titleCase: return text.lowercased().capitalized
        case .uppercase: return text.uppercased()
        case .lowercase: return text.lowercased()
        case .tidySpaces:
            return text.replacingOccurrences(of: "[\\t ]+", with: " ", options: .regularExpression)
                .replacingOccurrences(of: "(?m)^ +| +$", with: "", options: .regularExpression)
        case .compactBlankLines:
            return text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\n[\\t ]*\n(?:[\\t ]*\n)+", with: "\n\n", options: .regularExpression)
        case .sortLines:
            return lines(text).sorted {
                let a = $0.lowercased(), b = $1.lowercased()
                return a == b ? $0 < $1 : a < b
            }.joined(separator: "\n")
        case .uniqueLines:
            var seen = Set<String>()
            return lines(text).filter { seen.insert($0).inserted }.joined(separator: "\n")
        case .bullets, .numbered:
            return lines(text).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.enumerated().map { index, line in
                let core = line.replacingOccurrences(of: "^(?:[-*•] |[0-9]+[.)] )", with: "", options: .regularExpression)
                return self == .bullets ? "- \(core)" : "\(index + 1). \(core)"
            }.joined(separator: "\n")
        }
    }

    private func lines(_ text: String) -> [String] { text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") }
}

enum WritingProgress {
    static func fraction(words: Int, target: Int) -> Double {
        guard target > 0 else { return 0 }
        return min(1, max(0, Double(words) / Double(target)))
    }
}
