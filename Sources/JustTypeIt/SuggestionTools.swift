// Just Type It – created by Stefano Roman Gunness · MIT License
import Foundation

enum SuggestionTools {
    static func visible(_ issues: [Issue], group: IssueGroup? = nil, query: String = "", priority: Bool = false, aiOnly: Bool = false) -> [Issue] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return issues.enumerated().filter { _, issue in
            (group == nil || issue.group == group) && (!aiOnly || issue.source == .ai) && (query.isEmpty ||
                ([issue.original, issue.title, issue.explanation] + issue.replacements).contains { $0.localizedCaseInsensitiveContains(query) })
        }.sorted { lhs, rhs in
            let a = lhs.element, b = rhs.element
            if priority && a.group != b.group {
                return (IssueGroup.allCases.firstIndex(of: a.group) ?? 0) < (IssueGroup.allCases.firstIndex(of: b.group) ?? 0)
            }
            return a.range.location == b.range.location ? lhs.offset < rhs.offset : a.range.location < b.range.location
        }.map(\.element)
    }

    static func next(_ issues: [Issue], current: UUID?, backwards: Bool = false) -> Issue? {
        guard !issues.isEmpty else { return nil }
        guard let index = issues.firstIndex(where: { $0.id == current }) else { return backwards ? issues.last : issues.first }
        return issues[(index + (backwards ? issues.count - 1 : 1)) % issues.count]
    }

    static func copyText(_ issue: Issue) -> String {
        guard let replacement = issue.replacements.first else { return issue.explanation }
        return replacement.isEmpty ? "Remove “\(issue.original)”" : replacement
    }

    static func applying(_ issues: [Issue], to text: String) -> String {
        var result = text as NSString
        var last = result.length
        for issue in issues.sorted(by: { $0.range.location > $1.range.location }) {
            let range = issue.range
            guard let fix = issue.replacements.first, range.location >= 0, range.length > 0, range.length <= 80,
                  range.location <= last, range.length <= last - range.location,
                  TextUtil.substring(text, range) == issue.original else { continue }
            result = result.replacingCharacters(in: range, with: fix) as NSString
            last = range.location
        }
        return result as String
    }

    static func subjectLine(_ output: String) -> String {
        var line = output.components(separatedBy: .newlines).first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }?.trimmingCharacters(in: .whitespaces) ?? ""
        for prefix in ["Subject:", "Asunto:"] where line.lowercased().hasPrefix(prefix.lowercased()) {
            line = String(line.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
        }
        return line
    }

    static func report(_ issues: [Issue]) -> String {
        let escape: (String) -> String = { $0.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "`", with: "'") }
        let items = issues.sorted { $0.range.location < $1.range.location }.enumerated().map { index, issue in
            "\(index + 1). **\(escape(issue.title))** · \(issue.group.label)\(issue.source == .ai ? " · AI suggestion" : "")\n   - Original: `\(escape(issue.original))`\n   - Suggested: `\(escape(copyText(issue)))`\n   - Why: \(escape(issue.explanation))"
        }
        return "# Just Type It — suggestion report\n\n\(issues.count) suggestions. Review before applying; automated advice is not guaranteed correct.\n\n" + items.joined(separator: "\n\n") + "\n"
    }
}
