// Just Type It – created by Stefano Roman Gunness · MIT License
namespace JustTypeIt;

static class Brand
{
    public static readonly Color Canvas = Color.FromArgb(17, 23, 43);
    public static readonly Color Panel = Color.FromArgb(24, 33, 56);
    public static readonly Color Card = Color.FromArgb(30, 39, 64);
    public static readonly Color Text = Color.FromArgb(238, 241, 252);
    public static readonly Color Muted = Color.FromArgb(187, 199, 222);
    public static readonly Color Violet = Color.FromArgb(183, 161, 255);
    public static readonly Color Cyan = Color.FromArgb(127, 210, 245);

    public static void Button(Button button, bool primary = false)
    {
        button.FlatStyle = FlatStyle.Flat;
        button.BackColor = primary ? Color.FromArgb(102, 66, 185) : Card;
        button.ForeColor = Text;
        button.FlatAppearance.BorderColor = primary ? Violet : Color.FromArgb(68, 82, 115);
        button.FlatAppearance.MouseOverBackColor = Color.FromArgb(53, 63, 94);
    }
}
