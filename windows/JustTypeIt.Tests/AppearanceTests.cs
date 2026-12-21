namespace JustTypeIt.Tests;

public class AppearanceTests
{
    [Theory]
    [InlineData("SR Mode Light", "Modo SR claro")]
    [InlineData("SR Mode Dark", "Modo SR oscuro")]
    public void SrCaptionsFollowInterfaceLanguage(string name, string spanish)
    {
        Assert.Equal(name, InterfaceText.Get("en", name));
        Assert.Equal(spanish, InterfaceText.Get("es", name));
    }
}
