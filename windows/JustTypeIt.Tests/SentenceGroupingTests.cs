using JustTypeIt;

public class SentenceGroupingTests
{
    [Fact] public void GroupsOnlyVisibleIssuesByDocumentSentenceWithoutReplacingOrReorderingMembers()
    {
        const string text = "🙂 Alpha omega.\nFine.\nBeta tail.";
        var issues = new[] { "Beta", "omega", "tail", "Alpha" }.Select(word => new Issue {
            Start = text.IndexOf(word, StringComparison.Ordinal), Length = word.Length, Original = word
        }).ToArray();
        var groups = SentenceGrouping.Groups(issues, text).ToArray();
        Assert.Equal(new[] { 3, 1 }, groups.Select(g => g.Key));
        Assert.Equal(new[] { issues[0], issues[2] }, groups[0]);
        Assert.Equal(new[] { issues[1], issues[3] }, groups[1]);
        Assert.Equal(new[] { issues[0] }, Assert.Single(SentenceGrouping.Groups(issues.Take(1), text)));
        Assert.Empty(SentenceGrouping.Groups(Array.Empty<Issue>(), text));
    }
}
