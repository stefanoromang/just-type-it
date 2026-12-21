// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

using System.Runtime.InteropServices;

namespace JustTypeIt;

/// Base for small top-most windows that never take focus away from the app you're typing in.
public class FloatingForm : Form
{
    protected static string T(string label) => InterfaceText.Get(Store.Shared.Prefs.InterfaceLanguage, label);
    /// Scales a design size (at 100%) to this monitor's DPI.
    protected int Px(int v) => (int)Math.Round(v * DeviceDpi / 96f);

    public FloatingForm()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.Dpi;
    }
    protected override bool ShowWithoutActivation => true;
    const int WS_EX_NOACTIVATE = 0x08000000, WS_EX_TOOLWINDOW = 0x80, WS_EX_TOPMOST = 0x8;
    protected override CreateParams CreateParams
    {
        get { var cp = base.CreateParams; cp.ExStyle |= WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST; return cp; }
    }
    public void ShowQuietly()
    {
        if (!Visible) { Show(); }
        SetWindowPos(Handle, (IntPtr)(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
    }
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
}

/// Transparent window that draws colored underlines; clicking an underline opens the card.
public sealed class UnderlineOverlay : FloatingForm
{
    List<(Issue issue, List<Rectangle> rects)> marks = new();
    readonly SuggestionCard card = new();
    public event Action<Issue, Point>? MarkClicked;

    public UnderlineOverlay()
    {
        BackColor = Color.Magenta;
        TransparencyKey = Color.Magenta;
        DoubleBuffered = true;
        Brand.Watch(this, Invalidate);
    }

    // Click-through everywhere except right on an underline.
    const int WM_NCHITTEST = 0x84, HTTRANSPARENT = -1;
    protected override void WndProc(ref Message m)
    {
        if (m.Msg == WM_NCHITTEST)
        {
            var p = new Point((short)(m.LParam.ToInt64() & 0xFFFF), (short)((m.LParam.ToInt64() >> 16) & 0xFFFF));
            if (!marks.Any(x => x.rects.Any(r => Hit(r).Contains(p)))) { m.Result = (IntPtr)HTTRANSPARENT; return; }
        }
        base.WndProc(ref m);
    }

    static Rectangle Hit(Rectangle r) => new(r.X, r.Bottom - 6, r.Width, 10);

    protected override void OnMouseDown(MouseEventArgs e)
    {
        var p = PointToScreen(e.Location);
        var hit = marks.FirstOrDefault(x => x.rects.Any(r => Hit(r).Contains(p)));
        if (hit.issue != null) MarkClicked?.Invoke(hit.issue, new Point(hit.rects[0].Left, hit.rects[0].Bottom + 4));
    }

    public void Show(Rectangle area, List<(Issue, List<Rectangle>)> m)
    {
        marks = m;
        if (Bounds != area) Bounds = area;
        Invalidate();
        if (marks.Count > 0) ShowQuietly(); else Hide();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        foreach (var (issue, rects) in marks)
            foreach (var r in rects)
            {
                var local = new Rectangle(r.X - Left, r.Y - Top, r.Width, r.Height);
                using var pen = new Pen(Brand.Mark(issue.Group), 2.2f);
                if (issue.Length > 40) pen.DashStyle = System.Drawing.Drawing2D.DashStyle.Dot;
                e.Graphics.DrawLine(pen, local.Left, local.Bottom - 1, local.Right, local.Bottom - 1);
            }
    }

    public void ShowCard(Issue issue, Point at, Action<string> apply, Action dismiss, Action addWord) => card.ShowFor(issue, at, apply, dismiss, addWord);
    public void HideCard() => card.Hide();
    protected override void Dispose(bool disposing) { if (disposing) card.Dispose(); base.Dispose(disposing); }
}

/// The round badge in the corner of the text box with the number of suggestions.
public sealed class SuggestionBadge : FloatingForm
{
    int count;
    IssueGroup group;
    string? tone;
    string? offer;
    public event Action? Clicked;

    public SuggestionBadge()
    {
        Size = new Size(Px(28), Px(28));
        BackColor = Color.Magenta;
        TransparencyKey = Color.Magenta;
        Cursor = Cursors.Hand;
        Brand.Watch(this, Invalidate);
    }

    public void Show(Rectangle field, int n, IssueGroup g, string? toneEmoji = null)
    {
        offer = null; AccessibleName = "Writing suggestions"; count = n; group = g; tone = toneEmoji;
        Size = new Size(Px(tone == null ? 28 : 58), Px(28));
        Location = new Point(field.Right - Width - Px(8), field.Bottom - Height - Px(8));
        Invalidate();
        ShowQuietly();
    }

    protected override void OnMouseDown(MouseEventArgs e) => Clicked?.Invoke();

    public void ShowSelection(Rectangle anchor, bool reply)
    {
        offer = T(reply ? "Write a reply" : "Rewrite");
        AccessibleName = offer;
        Size = new Size(Math.Max(Px(reply ? 108 : 76), TextRenderer.MeasureText(offer, Font).Width + Px(16)), Px(30));
        var screen = Screen.FromRectangle(anchor).WorkingArea;
        int y = anchor.Bottom + Px(4);
        Location = new Point(Math.Clamp(anchor.Left, screen.Left, screen.Right - Width),
            y + Height <= screen.Bottom ? y : Math.Max(screen.Top, anchor.Top - Height - Px(4)));
        Invalidate(); ShowQuietly();
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
        if (offer != null)
        {
            e.Graphics.Clear(Brand.Panel);
            ControlPaint.DrawBorder(e.Graphics, ClientRectangle, Brand.Accent, ButtonBorderStyle.Solid);
            TextRenderer.DrawText(e.Graphics, offer, Font, ClientRectangle, Brand.Text, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
            return;
        }
        int x = 0;
        if (tone != null)
        {
            using var bg = new SolidBrush(Brand.Panel);
            e.Graphics.FillEllipse(bg, 1, 1, Px(25), Px(25));
            using var ef = new Font("Segoe UI Emoji", 10f);
            TextRenderer.DrawText(e.Graphics, tone, ef, new Rectangle(0, 0, Px(28), Px(28)), Brand.Text, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
            x = Px(30);
        }
        using var b = new SolidBrush(Brand.Badge(count, group));
        e.Graphics.FillEllipse(b, x + 1, 1, Px(25), Px(25));
        using var f = new Font("Segoe UI", count > 9 ? 8f : 9.5f, FontStyle.Bold);
        TextRenderer.DrawText(e.Graphics, count == 0 ? "✓" : count > 99 ? "99+" : count.ToString(), f, new Rectangle(x, 0, Px(28), Px(28)), Brand.BadgeText,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
    }
}

/// Card with the fix, the explanation and one-click actions.
public sealed class SuggestionCard : FloatingForm
{
    readonly FlowLayoutPanel panel = new() { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, Padding = new Padding(12), AutoSize = true };

    public SuggestionCard()
    {
        Padding = new Padding(1);
        Controls.Add(panel);
        AutoSize = true;
        AutoSizeMode = AutoSizeMode.GrowAndShrink;
        Brand.Watch(this, () => { BackColor = Brand.Panel; ForeColor = Brand.Text; Brand.PaintChildren(panel); Invalidate(); });
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        using var p = new Pen(Brand.Line);
        e.Graphics.DrawRectangle(p, 0, 0, Width - 1, Height - 1);
    }

    public void ShowFor(Issue issue, Point at, Action<string> apply, Action dismiss, Action addWord)
    {
        BackColor = Brand.Panel; ForeColor = Brand.Text;
        panel.SuspendLayout();
        foreach (Control old in panel.Controls.Cast<Control>().ToArray()) old.Dispose();
        panel.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = T(issue.Group.Label()), ForeColor = Brand.Muted, AutoSize = true });
        panel.Controls.Add(new Label { Text = issue.Title, Font = new Font("Segoe UI", 11f, FontStyle.Bold), AutoSize = true, MaximumSize = new Size(Px(320), 0) });
        if (issue.Length <= 80)
            panel.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = issue.Original, UseMnemonic = false, Font = new Font("Segoe UI", 10f, FontStyle.Strikeout), ForeColor = Brand.Muted, AutoSize = true, MaximumSize = new Size(Px(320), 0) });
        foreach (var r in issue.Replacements.Take(4))
        {
            var b = new Button { Text = r.Length == 0 ? T("Remove") : r, AutoSize = true, UseMnemonic = false, Padding = new Padding(6, 3, 6, 3), Margin = new Padding(0, 4, 0, 0), MaximumSize = new Size(Px(320), 0) };
            if (r == issue.Replacements[0]) b.Tag = Brand.Role.Primary;
            Brand.Button(b, r == issue.Replacements[0]);
            var rep = r;
            b.Click += (_, _) => { Hide(); apply(rep); };
            panel.Controls.Add(b);
        }
        panel.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = issue.Explanation, AutoSize = true, MaximumSize = new Size(Px(320), 0), ForeColor = Brand.Muted, Font = new Font("Segoe UI", 9f), Margin = new Padding(0, 8, 0, 4) });
        var row = new FlowLayoutPanel { AutoSize = true, FlowDirection = FlowDirection.LeftToRight };
        var dis = new LinkLabel { Text = T("Dismiss"), LinkColor = Brand.Link, AutoSize = true };
        dis.Click += (_, _) => { Hide(); dismiss(); };
        row.Controls.Add(dis);
        if (issue.Kind.StartsWith("Spelling"))
        {
            var add = new LinkLabel { Text = T("Add to dictionary"), LinkColor = Brand.Link, AutoSize = true };
            add.Click += (_, _) => { Hide(); addWord(); };
            row.Controls.Add(add);
        }
        panel.Controls.Add(row);
        panel.ResumeLayout();
        var screen = Screen.FromPoint(at).WorkingArea;
        var size = GetPreferredSize(new Size(Px(360), 0));
        Location = new Point(Math.Max(screen.Left, Math.Min(at.X, screen.Right - size.Width - 4)), Math.Max(screen.Top, at.Y + size.Height > screen.Bottom ? at.Y - size.Height - 30 : at.Y));
        ShowQuietly();
    }
}

/// List of every suggestion in the current text box, with Fix and Fix all.
public sealed class SummaryWindow : FloatingForm
{
    static SummaryWindow? open;

    public static void CloseOpen() { if (open != null && !open.IsDisposed) open.Close(); open = null; }

    public static void ShowFor(string app, List<Issue> issues, List<Proactive.SendWarning> warnings, Func<Issue, Task<bool>> fix, Func<Task> fixAll)
    {
        open?.Close();
        open = new SummaryWindow(app, issues, warnings, fix, fixAll);
        var cursor = Cursor.Position;
        var screen = Screen.FromPoint(cursor).WorkingArea;
        open.Location = new Point(Math.Max(screen.Left, Math.Min(cursor.X - open.Width + 20, screen.Right - open.Width)), Math.Max(screen.Top, cursor.Y - open.Height - 20));
        open.ShowQuietly();
    }

    SummaryWindow(string app, List<Issue> issues, List<Proactive.SendWarning> warnings, Func<Issue, Task<bool>> fix, Func<Task> fixAll)
    {
        Size = new Size(Px(380), Px(420));
        BackColor = Brand.Canvas;
        ForeColor = Brand.Text;
        var header = new Label { Text = $"Just Type It · {app} · {issues.Count} suggestion{(issues.Count == 1 ? "" : "s")}", Dock = DockStyle.Top, Height = Px(34), Font = new Font("Segoe UI", 10f, FontStyle.Bold), Padding = new Padding(10, 8, 0, 0) };
        var close = new Button { Text = "×", AccessibleName = "Close suggestions", Dock = DockStyle.Right, Width = Px(34), FlatStyle = FlatStyle.Flat };
        close.FlatAppearance.BorderSize = 0;
        Brand.Button(close);
        close.Click += (_, _) => Close();
        header.Controls.Add(close);
        var list = new FlowLayoutPanel { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true, Padding = new Padding(8) };
        foreach (var w in warnings)
            list.Controls.Add(new Label { Tag = Brand.Role.Surface, Text = $"⚠ {w.Title} · {w.Detail}", AutoSize = true, MaximumSize = new Size(Px(340), 0), BackColor = Brand.Panel, Padding = new Padding(6), Margin = new Padding(0, 0, 0, 6) });
        if (issues.Count == 0)
            list.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = T("No suggestions right now."), AutoSize = true, ForeColor = Brand.Muted, Padding = new Padding(4) });
        foreach (var i in issues.Take(60))
        {
            var row = new Panel { Width = Px(340), Height = Px(46), Margin = new Padding(0, 0, 0, Px(6)), BackColor = Brand.Panel };
            row.Controls.Add(new Label { Text = i.Replacements.Count > 0 ? $"{Trim(i.Original)} → {(i.Replacements[0].Length == 0 ? "remove" : Trim(i.Replacements[0]))}" : Trim(i.Original), Location = new Point(Px(10), Px(5)), AutoSize = true, Font = new Font("Segoe UI", 9.5f) });
            row.Tag = Brand.Role.Surface;
            row.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = i.Title, Location = new Point(Px(10), Px(25)), AutoSize = true, ForeColor = Brand.Muted, Font = new Font("Segoe UI", 8.5f) });
            if (i.Replacements.Count > 0)
            {
                var b = new Button { Text = "Fix", Size = new Size(Px(48), Px(26)), Location = new Point(Px(284), Px(10)), FlatStyle = FlatStyle.Flat };
                var issue = i;
                Brand.Button(b);
                b.Click += async (_, _) => { b.Enabled = false; if (await fix(issue)) row.Visible = false; else b.Enabled = true; };
                row.Controls.Add(b);
            }
            list.Controls.Add(row);
        }
        var bottom = new Panel { Dock = DockStyle.Bottom, Height = Px(44) };
        var all = new Button { Text = $"Fix all ({issues.Count(x => x.Replacements.Count > 0)})", Size = new Size(Px(140), Px(30)), Location = new Point(Px(228), Px(7)), FlatStyle = FlatStyle.Flat, BackColor = IssueGroup.Clarity.Color(), ForeColor = Color.White };
        Brand.Button(all, true);
        all.Click += async (_, _) => { Close(); await fixAll(); };
        bottom.Controls.Add(all);
        Controls.Add(list);
        Controls.Add(bottom);
        Controls.Add(header);
        all.Tag = Brand.Role.Primary;
        Brand.Watch(this, () => { BackColor = Brand.Canvas; ForeColor = Brand.Text; Brand.PaintChildren(this); Invalidate(); });
    }

    static string Trim(string s) => s.Length > 34 ? s[..33] + "…" : s;

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        using var p = new Pen(Brand.Line);
        e.Graphics.DrawRectangle(p, 0, 0, Width - 1, Height - 1);
    }
}
