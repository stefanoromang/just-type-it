// Just Type It for Windows – created by Stefano Roman Gunness · MIT License
using System;
using System.Collections.Generic;
using System.Linq;

namespace JustTypeIt;

public static class SuggestionTools
{
    public static List<Issue> Visible(IEnumerable<Issue> issues, IssueGroup? group = null, string query = "", bool priority = false, bool aiOnly = false)
    {
        query = query.Trim();
        return issues.Where(i => (group == null || i.Group == group) && (!aiOnly || i.Source == IssueSource.AI)
            && (query.Length == 0 || new[] { i.Original, i.Title, i.Explanation }.Concat(i.Replacements)
                .Any(s => s.Contains(query, StringComparison.OrdinalIgnoreCase))))
            .OrderBy(i => priority ? (int)i.Group : 0).ThenBy(i => i.Start).ToList();
    }

    public static Issue? Next(IReadOnlyList<Issue> issues, Guid? current, bool backwards = false)
    {
        if (issues.Count == 0) return null;
        int index = -1;
        for (int i = 0; i < issues.Count; i++) if (issues[i].Id == current) { index = i; break; }
        return index < 0 ? (backwards ? issues[^1] : issues[0]) : issues[(index + (backwards ? issues.Count - 1 : 1)) % issues.Count];
    }

    public static string CopyText(Issue issue) => issue.Replacements.Count == 0 ? issue.Explanation
        : issue.Replacements[0].Length == 0 ? $"Remove “{issue.Original}”" : issue.Replacements[0];

    public static string SubjectLine(string output)
    {
        var line = output.Split('\n').FirstOrDefault(s => !string.IsNullOrWhiteSpace(s))?.Trim() ?? "";
        foreach (var prefix in new[] { "Subject:", "Asunto:" })
            if (line.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)) line = line[prefix.Length..].Trim();
        return line;
    }

    public static string Report(IEnumerable<Issue> source)
    {
        var issues = source.OrderBy(i => i.Start).ToList();
        string Escape(string s) => s.Replace('\r', ' ').Replace('\n', ' ').Replace('`', '\'');
        return $"# Just Type It — suggestion report\n\n{issues.Count} suggestions. Review before applying; automated advice is not guaranteed correct.\n\n"
            + string.Join("\n\n", issues.Select((i, n) => $"{n + 1}. **{Escape(i.Title)}** · {i.Group}{(i.Source == IssueSource.AI ? " · AI suggestion" : "")}\n   - Original: `{Escape(i.Original)}`\n   - Suggested: `{Escape(CopyText(i))}`\n   - Why: {Escape(i.Explanation)}")) + "\n";
    }
}
