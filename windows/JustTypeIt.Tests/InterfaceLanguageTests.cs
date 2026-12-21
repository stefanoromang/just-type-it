namespace JustTypeIt.Tests;

public class InterfaceLanguageTests
{
    [Fact]
    public void ReviewAndRewriteLabelsFollowInterfaceLanguage()
    {
        Assert.Equal("Sugerencias", InterfaceText.Get("es", "Suggestions"));
        Assert.Equal("Reemplazar", InterfaceText.Get("es", "Replace"));
        Assert.Equal("Suggestions", InterfaceText.Get("en", "Suggestions"));
        foreach (var mode in Enum.GetValues<RewriteMode>()) {
            Assert.NotEqual(mode.Label(), InterfaceText.Get("es", mode.Label()));
            Assert.Equal(mode.Label(), InterfaceText.Get("en", mode.Label()));
        }
    }
}
