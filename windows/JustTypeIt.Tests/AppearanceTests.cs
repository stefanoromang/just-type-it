namespace JustTypeIt.Tests;

public class AppearanceTests
{
    [Fact]
    public void AllFiveSettingsSurviveNormalizationAndHighContrastOverridesAll()
    {
        Assert.Equal(new[] { "System", "Light", "Dark", "SR Mode Light", "SR Mode Dark" }, Appearances.Choices);
        foreach (var mode in Appearances.Choices) {
            Assert.Equal(mode, Appearances.Normalize(mode));
            Assert.Null(Appearances.PersonalPalette(mode, true));
        }
        Assert.Equal("System", Appearances.Normalize(null));
        Assert.Equal("System", Appearances.Normalize("future-mode"));
    }

    [Theory]
    [InlineData("SR Mode Light", "eef6f9 ffffff 0a2230 e60012 b8000f 1447e6")]
    [InlineData("SR Mode Dark", "000000 0a0b10 f2f5ff ff1a1a ff5c5c fff200")]
    public void PersonalColorsMatchTheApprovedPalette(string mode, string expected)
    {
        var p = Assert.IsType<Appearances.Palette>(Appearances.PersonalPalette(mode, false));
        Assert.Equal(expected, string.Join(" ", new[] { p.Canvas, p.Panel, p.Text, p.Main, p.SmallRed, p.Second }.Select(c => (c.ToArgb() & 0xffffff).ToString("x6"))));
    }

    [Theory]
    [InlineData("SR Mode Light", "Modo SR claro")]
    [InlineData("SR Mode Dark", "Modo SR oscuro")]
    public void SrCaptionsFollowInterfaceLanguage(string name, string spanish)
    {
        Assert.Equal(name, InterfaceText.Get("en", name));
        Assert.Equal(spanish, InterfaceText.Get("es", name));
    }
}
