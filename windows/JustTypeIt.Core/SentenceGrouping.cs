using System;
using System.Collections.Generic;
using System.Linq;

namespace JustTypeIt;

public static class SentenceGrouping
{
    public static IEnumerable<IGrouping<int, Issue>> Groups(IEnumerable<Issue> visible, string text)
    {
        var starts = TextUtil.Sentences(text).Select(s => s.Start).ToArray();
        return visible.GroupBy(issue => {
            int index = Array.BinarySearch(starts, issue.Start);
            return Math.Max(1, index >= 0 ? index + 1 : ~index);
        });
    }
}
