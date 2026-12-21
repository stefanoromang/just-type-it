using System;
using System.Collections.Generic;
using System.Drawing;

namespace JustTypeIt;

public static class Appearances
{
    public const string SrLight = "SR Mode Light", SrDark = "SR Mode Dark";
    public static IReadOnlyList<string> Choices { get; } = Array.AsReadOnly(new[] { "System", "Light", "Dark", SrLight, SrDark });
    public static string Normalize(string? value) => value is "Light" or "Dark" or SrLight or SrDark ? value : "System";

    public sealed record Palette(Color Canvas, Color Panel, Color Text, Color Main, Color SmallRed, Color Second);
    static Color Rgb(int rgb) => Color.FromArgb(unchecked((int)0xff000000) | rgb);
    static readonly Palette Light = new(Rgb(0xeef6f9), Rgb(0xffffff), Rgb(0x0a2230), Rgb(0xe60012), Rgb(0xb8000f), Rgb(0x1447e6));
    static readonly Palette Dark = new(Rgb(0x000000), Rgb(0x0a0b10), Rgb(0xf2f5ff), Rgb(0xff1a1a), Rgb(0xff5c5c), Rgb(0xfff200));
    public static Palette? PersonalPalette(string mode, bool highContrast) => highContrast ? null : mode switch { SrLight => Light, SrDark => Dark, _ => null };
}
