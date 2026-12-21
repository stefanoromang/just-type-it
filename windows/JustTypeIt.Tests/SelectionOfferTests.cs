using JustTypeIt;

public class SelectionOfferTests
{
    [Theory]
    [InlineData(false, false, "OUTLOOK", null)]
    [InlineData(true, false, "OUTLOOK", RewriteMode.Improve)]
    [InlineData(false, true, "OUTLOOK", RewriteMode.Reply)]
    [InlineData(true, true, "olk", RewriteMode.Reply)]
    [InlineData(false, true, "thunderbird", RewriteMode.Reply)]
    [InlineData(false, true, "chrome", null)]
    [InlineData(true, true, "notepad", RewriteMode.Improve)]
    public void SeparateSelectionAndMailSwitches(bool selection, bool reply, string process, RewriteMode? expected) =>
        Assert.Equal(expected, RewriteModes.SelectionOffer(selection, reply, process, draftBody: true));

    [Theory]
    [InlineData(true, RewriteMode.Improve)]
    [InlineData(false, null)]
    public void NonDraftFieldsNeverOfferReplies(bool selection, RewriteMode? expected) =>
        Assert.Equal(expected, RewriteModes.SelectionOffer(selection, true, "olk", draftBody: false));
}
