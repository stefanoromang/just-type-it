// Just Type It – created by Stefano Roman Gunness · MIT License
using JustTypeIt;

public class Release19Tests
{
    [Theory]
    [InlineData(WritingTool.SentenceCase, "hELLO WORLD. hOW ARE YOU?", "Hello world. How are you?")]
    [InlineData(WritingTool.SentenceCase, "¿cÓMO ESTÁS? ¡mUY BIEN!", "¿Cómo estás? ¡Muy bien!")]
    [InlineData(WritingTool.TitleCase, "a BETTER message", "A Better Message")]
    [InlineData(WritingTool.Uppercase, "Olá, mañana", "OLÁ, MAÑANA")]
    [InlineData(WritingTool.Lowercase, "OLÁ, MAÑANA", "olá, mañana")]
    [InlineData(WritingTool.TidySpaces, "  hello   world \n next\tline  ", "hello world\nnext line")]
    [InlineData(WritingTool.CompactBlankLines, "one\n\n\n  \ntwo", "one\n\ntwo")]
    [InlineData(WritingTool.SortLines, "pear\nApple\nbanana", "Apple\nbanana\npear")]
    [InlineData(WritingTool.UniqueLines, "one\ntwo\none\nOne", "one\ntwo\nOne")]
    [InlineData(WritingTool.Bullets, "one\n- two\n3. three", "- one\n- two\n- three")]
    [InlineData(WritingTool.Numbered, "• one\n- two\n9) three", "1. one\n2. two\n3. three")]
    public void OfflineTools(WritingTool tool, string source, string expected) => Assert.Equal(expected, tool.Apply(source));

    [Theory]
    [InlineData(RewriteMode.Welcome, "promises")]
    [InlineData(RewriteMode.Thanks, "commitments")]
    [InlineData(RewriteMode.Support, "refunds")]
    [InlineData(RewriteMode.Explain, "already correct")]
    [InlineData(RewriteMode.Social, "claims")]
    [InlineData(RewriteMode.Bilingual, "English")]
    public void NewAIInstructions(RewriteMode mode, string constraint) { Assert.Contains(constraint, mode.Instruction()); Assert.False(mode.WorksOffline()); }

    [Fact] public void BilingualDetailsMustMatchTwice() {
        Assert.True(Rewriter.BilingualPreservesDetails("Order A729: 24", "English:\nOrder A729: 24\nEspañol:\nPedido A729: 24"));
        Assert.False(Rewriter.BilingualPreservesDetails("Order A729: 24", "English:\nOrder A729: 24\nEspañol:\nPedido B729: 24"));
        Assert.DoesNotContain("Keep the original", RewriteMode.Bilingual.LanguageInstruction());
    }
    [Theory]
    [InlineData(200, 100, 1)] [InlineData(-1, 100, 0)] [InlineData(5, 0, 0)] [InlineData(50, 100, 0.5)]
    public void WordTarget(int words, int target, double expected) => Assert.Equal(expected, WritingTools.Progress(words, target));
    [Fact] public void ReportExportsSuggestions() {
        var report = SuggestionTools.Report(new[] { new Issue { Original = "teh", Replacements = new() { "the" }, Title = "Spelling", Explanation = "Use the", Source = IssueSource.AI, Group = IssueGroup.Correctness } });
        Assert.Contains("1 suggestions", report); Assert.Contains("AI suggestion", report); Assert.Contains("`teh`", report); Assert.Contains("`the`", report);
    }
}
