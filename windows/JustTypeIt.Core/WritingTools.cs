// Just Type It – created by Stefano Roman Gunness · MIT License
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;

namespace JustTypeIt;

public enum WritingTool { SentenceCase, TitleCase, Uppercase, Lowercase, TidySpaces, CompactBlankLines, SortLines, UniqueLines, Bullets, Numbered }

public static class WritingTools
{
    public static string Label(this WritingTool tool) => tool switch {
        WritingTool.SentenceCase => "Sentence case", WritingTool.TitleCase => "Title Case", WritingTool.Uppercase => "UPPERCASE",
        WritingTool.Lowercase => "lowercase", WritingTool.TidySpaces => "Tidy spaces", WritingTool.CompactBlankLines => "Compact blank lines",
        WritingTool.SortLines => "Sort lines A–Z", WritingTool.UniqueLines => "Remove duplicate lines", WritingTool.Bullets => "Lines to bullets", _ => "Lines to numbered list",
    };

    public static string Apply(this WritingTool tool, string text)
    {
        var lines = text.Replace("\r\n", "\n").Split('\n');
        return tool switch {
            WritingTool.SentenceCase => SentenceCase(text.ToLowerInvariant()),
            WritingTool.TitleCase => CultureInfo.InvariantCulture.TextInfo.ToTitleCase(text.ToLowerInvariant()),
            WritingTool.Uppercase => text.ToUpperInvariant(), WritingTool.Lowercase => text.ToLowerInvariant(),
            WritingTool.TidySpaces => Regex.Replace(Regex.Replace(text, @"[\t ]+", " "), @"(?m)^ +| +(?=\r?$)", ""),
            WritingTool.CompactBlankLines => Regex.Replace(text.Replace("\r\n", "\n"), "\n[\\t ]*\n(?:[\\t ]*\n)+", "\n\n"),
            WritingTool.SortLines => string.Join('\n', lines.OrderBy(s => s.ToLowerInvariant(), StringComparer.Ordinal).ThenBy(s => s, StringComparer.Ordinal)),
            WritingTool.UniqueLines => string.Join('\n', lines.Distinct(StringComparer.Ordinal)),
            _ => string.Join('\n', lines.Select(s => s.Trim()).Where(s => s.Length > 0).Select((s, i) =>
                (tool == WritingTool.Bullets ? "- " : $"{i + 1}. ") + Regex.Replace(s, @"^(?:[-*•] |[0-9]+[.)] )", ""))),
        };
    }

    static string SentenceCase(string text) => Regex.Replace(text, @"(^[\s¿¡]*|[.!?\n][\s¿¡]*)(\p{L})", m => m.Groups[1].Value + m.Groups[2].Value.ToUpperInvariant());
    public static double Progress(int words, int target) => target <= 0 ? 0 : Math.Clamp((double)words / target, 0, 1);
}
