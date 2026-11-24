// Just Type It – created by Stefano Roman Gunness · MIT License
using JustTypeIt;

public class UpgradeTests
{
    static string[] Warnings(string text) => Proactive.PreSendWarnings(text, Array.Empty<Issue>()).Select(w => w.Title).ToArray();
    static Issue Make(int start, string original, string replacement, IssueGroup group, IssueSource source = IssueSource.Rules) =>
        new() { Start = start, Length = original.Length, Original = original, Replacements = new() { replacement }, Group = group, Source = source,
            Kind = "Test", Title = "Suggestion", Explanation = "Review excess wording" };

    [Theory]
    [InlineData(1, RewriteMode.Empathetic, "Do not invent")]
    [InlineData(2, RewriteMode.Direct, "courteous")]
    [InlineData(3, RewriteMode.Subject, "single line")]
    [InlineData(4, RewriteMode.Actions, "owners")]
    [InlineData(5, RewriteMode.FollowUp, "prior contact")]
    [InlineData(6, RewriteMode.Decline, "reason")]
    [InlineData(7, RewriteMode.Executive, "decision")]
    [InlineData(8, RewriteMode.Agenda, "attendees")]
    public void NewActionsAreAvailableAndConstrained(int cycle, RewriteMode mode, string required)
    {
        Assert.InRange(cycle, 1, 8);
        Assert.Contains(required, mode.Instruction());
        Assert.Contains("original language", mode.LanguageInstruction());
        Assert.False(mode.WorksOffline());
        Assert.Equal(mode, RewriteModes.Normalize(new[] { mode })[0]);
    }

    [Fact] public void Cycle09SpanishAttachments() {
        Assert.Contains("Mentions an attachment", Warnings("Te adjunto la factura."));
        Assert.DoesNotContain("Mentions an attachment", Warnings("Revisamos la factura."));
    }
    [Fact] public void Cycle10Placeholders() {
        Assert.Contains("Unfilled placeholder", Warnings("Hola [Nombre], revisa {{empresa}}."));
        Assert.DoesNotContain("Unfilled placeholder", Warnings("See [documentation](https://example.com) and [Company](https://example.com)."));
    }
    [Fact] public void Cycle11AmbiguousDates() {
        Assert.Contains("Ambiguous date", Warnings("Delivery 03/04/2026."));
        Assert.DoesNotContain("Ambiguous date", Warnings("Delivery 24/04/2026."));
        Assert.DoesNotContain("Ambiguous date", Warnings("Delivery 04/04/2026."));
    }
    [Fact] public void Cycle12SpanishTone() {
        Assert.Contains("Tone may come across as harsh", Warnings("Esto es inaceptable."));
        Assert.DoesNotContain("Tone may come across as harsh", Warnings("The word incompetently is an adverb."));
    }
    [Fact] public void Cycle13PromisedLink() {
        Assert.Contains("Promised link is missing", Warnings("Aquí tienes el enlace."));
        Assert.DoesNotContain("Promised link is missing", Warnings("Here is the link: https://example.com"));
        Assert.DoesNotContain("Promised link is missing", Warnings("There is no link below."));
    }
    [Fact] public void Cycle14LongParagraph() {
        Assert.Contains("Long paragraph", Warnings(string.Concat(Enumerable.Repeat("word ", 121))));
        Assert.DoesNotContain("Long paragraph", Warnings("Short paragraph."));
    }

    static List<Issue> Issues() => new() {
        Make(0, "very", "", IssueGroup.Clarity), Make(5, "teh", "the", IssueGroup.Correctness), Make(9, "word", "term", IssueGroup.Correctness, IssueSource.AI)
    };
    [Fact] public void SubjectLineNormalization() {
        Assert.Equal("Budget review", SuggestionTools.SubjectLine("\nSubject: Budget review\nextra"));
        Assert.Equal("Reunión", SuggestionTools.SubjectLine("Asunto: Reunión"));
    }
    [Fact] public void InvalidSubstringRangesAreRejected() {
        Assert.Equal("", TextUtil.Sub("abc", -1, 1));
        Assert.Equal("", TextUtil.Sub("abc", 1, int.MaxValue));
    }
    [Fact] public void Cycle15Search() {
        var issues = Issues();
        Assert.Same(issues[1], Assert.Single(SuggestionTools.Visible(issues, query: " THE ")));
        Assert.Empty(SuggestionTools.Visible(issues, query: "absent"));
        Assert.Equal(3, SuggestionTools.Visible(issues, query: "excess").Count);
    }
    [Fact] public void Cycle16Priority() {
        var issues = Issues(); Assert.Equal(new[] { issues[1], issues[2], issues[0] }, SuggestionTools.Visible(issues, priority: true));
    }
    [Fact] public void Cycle17CorrectnessFocus() {
        var issues = RuleEngine.Check("He dont care. In order to make a decision, we wait.", new CheckOptions { CorrectnessOnly = true });
        Assert.NotEmpty(issues); Assert.All(issues, i => Assert.Equal(IssueGroup.Correctness, i.Group));
    }
    [Fact] public void Cycle18AIOnly() {
        var issues = Issues(); Assert.Same(issues[2], Assert.Single(SuggestionTools.Visible(issues, aiOnly: true)));
    }
    [Fact] public void Cycle19ScopedBatchFix() {
        var visible = SuggestionTools.Visible(Issues(), query: "teh").Where(i => i.Group == IssueGroup.Correctness);
        Assert.Equal("very the word", Rewriter.ApplyIssues("very teh word", visible));
        Assert.Equal("very new word", Rewriter.ApplyIssues("very new word", visible));
        var duplicate = Issues()[1];
        Assert.Equal("very the word", Rewriter.ApplyIssues("very teh word", new[] { duplicate, duplicate }));
    }
    [Fact] public void Cycle20Navigation() {
        var issues = Issues(); Assert.Same(issues[0], SuggestionTools.Next(issues, issues[2].Id));
        Assert.Same(issues[2], SuggestionTools.Next(issues, issues[0].Id, true));
        Assert.Null(SuggestionTools.Next(Array.Empty<Issue>(), null));
        Assert.Equal(3, TextUtil.RawOffset("a\r\nb", 2));
        Assert.Equal(2, TextUtil.RawOffset("a\nb", 2));
    }
    [Fact] public void Cycle21CopyCorrection() {
        var issues = Issues(); Assert.Equal("the", SuggestionTools.CopyText(issues[1])); Assert.Equal("Remove “very”", SuggestionTools.CopyText(issues[0]));
    }
    [Fact] public void Cycle22ProtectedDetails() {
        Assert.True(Rewriter.TranslationPreservesDetails("Order 729: 24 https://example.com", "Pedido 729: 24 https://example.com"));
        Assert.False(Rewriter.TranslationPreservesDetails("Order 729: 24", "Order 729: 25"));
        Assert.False(Rewriter.TranslationPreservesDetails("Order A729 costs 24.99", "Order B729 costs 24.99"));
        Assert.False(Rewriter.TranslationPreservesDetails("Cost 24.99", "Cost 24,99"));
        var o = new CheckOptions { PreserveDetails = true, CorrectnessOnly = true };
        var restored = System.Text.Json.JsonSerializer.Deserialize<CheckOptions>(System.Text.Json.JsonSerializer.Serialize(o));
        Assert.True(restored!.PreserveDetails && restored.CorrectnessOnly);
    }
}
