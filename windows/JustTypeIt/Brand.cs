// Just Type It – created by Stefano Roman Gunness · MIT License
namespace JustTypeIt;

static class Brand
{
    static bool dark;
    static bool hc;
    static Appearances.Palette? sr;
    static Brand() => Resolve();
    static void Resolve()
    {
        hc = SystemInformation.HighContrast;
        var mode = Store.Shared.Prefs.Appearance;
        sr = Appearances.PersonalPalette(mode, hc);
        dark = mode switch {
            "Light" or Appearances.SrLight => false, "Dark" or Appearances.SrDark => true,
            _ => Microsoft.Win32.Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1) is 0
        };
    }
    public static Color Canvas => sr?.Canvas ?? (hc ? SystemColors.Control : dark ? Color.FromArgb(23, 30, 28) : Color.FromArgb(246, 248, 246));
    public static Color Panel => sr?.Panel ?? (hc ? SystemColors.Window : dark ? Color.FromArgb(36, 46, 42) : Color.White);
    public static Color Text => sr?.Text ?? (hc ? SystemColors.WindowText : dark ? Color.FromArgb(239, 246, 241) : Color.FromArgb(34, 39, 47));
    public static Color Muted => sr?.SmallRed ?? (hc ? SystemColors.WindowText : dark ? Color.FromArgb(191, 205, 197) : Color.FromArgb(83, 93, 100));
    public static Color Accent => sr?.Main ?? (hc ? SystemColors.HotTrack : dark ? Color.FromArgb(135, 224, 184) : Color.FromArgb(0, 104, 83));
    public static Color Link => sr?.Second ?? Accent;
    public static Color Line => sr?.Second ?? (hc ? SystemColors.WindowText : dark ? Color.FromArgb(89, 104, 96) : Color.FromArgb(212, 218, 216));
    public static Color Mark(IssueGroup group) => hc ? SystemColors.Highlight : sr == null ? group.Color() : group == IssueGroup.Correctness ? sr.Main : sr.Second;
    public static Color Badge(int count, IssueGroup group) => hc ? SystemColors.Highlight : sr != null ? (count == 0 ? sr.Second : Mark(group)) : count == 0 ? Color.SeaGreen : group.Color();
    public static Color BadgeText => hc ? SystemColors.HighlightText : sr != null && dark ? sr.Canvas : Color.White;
    static event Action? Changed;

    public static void Refresh() { Resolve(); Changed?.Invoke(); }

    // Repaint existing cards in place so a focused action is never destroyed by a theme change.
    public enum Role { Surface, Muted, Primary }
    public static void PaintChildren(Control parent)
    {
        foreach (Control c in parent.Controls) {
            if (c is Button b) Button(b, Equals(c.Tag, Role.Primary));
            else if (c is LinkLabel link) link.LinkColor = Link;
            else if (Equals(c.Tag, Role.Surface)) c.BackColor = Panel;
            else if (Equals(c.Tag, Role.Muted)) c.ForeColor = Muted;
            if (c.HasChildren) PaintChildren(c);
        }
    }

    internal static ToolStripRenderer MenuRenderer() => hc ? new ToolStripSystemRenderer() : new ToolStripProfessionalRenderer(new MenuColors());
    sealed class MenuColors : ProfessionalColorTable
    {
        public override Color MenuStripGradientBegin => Panel;
        public override Color MenuStripGradientEnd => Panel;
        public override Color ToolStripDropDownBackground => Panel;
        public override Color ImageMarginGradientBegin => Panel;
        public override Color ImageMarginGradientMiddle => Panel;
        public override Color ImageMarginGradientEnd => Panel;
        public override Color MenuItemSelected => Canvas;
        public override Color MenuItemSelectedGradientBegin => Canvas;
        public override Color MenuItemSelectedGradientEnd => Canvas;
        public override Color MenuItemPressedGradientBegin => Canvas;
        public override Color MenuItemPressedGradientMiddle => Canvas;
        public override Color MenuItemPressedGradientEnd => Canvas;
        public override Color MenuItemBorder => Accent;
        public override Color MenuBorder => Line;
    }

    public static void Watch(Form form, Action paint)
    {
        // SystemEvents may arrive off the UI thread; one UI-thread repaint per open form.
        void SystemChanged(object? sender, Microsoft.Win32.UserPreferenceChangedEventArgs args) {
            if (form.IsDisposed || !form.IsHandleCreated) return;
            try { form.BeginInvoke(() => { if (!form.IsDisposed) { Resolve(); paint(); } }); }
            catch (InvalidOperationException) { /* The window closed before dispatch. */ }
        }
        Changed += paint;
        Microsoft.Win32.SystemEvents.UserPreferenceChanged += SystemChanged;
        form.Disposed += (_, _) => { Changed -= paint; Microsoft.Win32.SystemEvents.UserPreferenceChanged -= SystemChanged; };
        Resolve(); paint();
    }

    public static void Button(Button button, bool primary = false)
    {
        button.FlatStyle = FlatStyle.Flat;
        button.UseVisualStyleBackColor = false;
        button.BackColor = primary ? (hc ? SystemColors.Highlight : Accent) : Panel;
        button.ForeColor = primary ? (hc ? SystemColors.HighlightText : dark ? Canvas : Color.White) : Text;
        button.FlatAppearance.BorderColor = primary ? Accent : Line;
        button.FlatAppearance.MouseOverBackColor = hc ? button.BackColor : sr != null ? (primary ? sr.SmallRed : sr.Canvas) : primary ? (dark ? Color.FromArgb(163, 237, 204) : Color.FromArgb(0, 84, 68)) : (dark ? Color.FromArgb(54, 71, 63) : Color.FromArgb(236, 244, 241));
        button.FlatAppearance.MouseDownBackColor = button.FlatAppearance.MouseOverBackColor;
    }
}
