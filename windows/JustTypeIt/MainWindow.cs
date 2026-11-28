// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

namespace JustTypeIt;

/// The editor window: write or paste text, see underlines and suggestions, fix with a click.
public sealed class MainWindow : Form
{
    readonly RichTextBox editor = new() { Dock = DockStyle.Fill, BorderStyle = BorderStyle.None, Font = new Font("Segoe UI", 12f), DetectUrls = false, AcceptsTab = true };
    readonly FlowLayoutPanel cards = new() { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true, Padding = new Padding(10) };
    readonly Label score = new() { Dock = DockStyle.Top, Height = 74, Font = new Font("Segoe UI", 10.5f, FontStyle.Bold), Padding = new Padding(16, 14, 0, 0) };
    readonly Label stats = new() { Dock = DockStyle.Bottom, Height = 26, ForeColor = Color.Gray, Padding = new Padding(16, 4, 0, 0) };
    readonly ComboBox formality = new() { DropDownStyle = ComboBoxStyle.DropDownList, Width = 110 };
    readonly ComboBox domain = new() { DropDownStyle = ComboBoxStyle.DropDownList, Width = 110 };
    readonly System.Windows.Forms.Timer debounce = new() { Interval = 350 };
    List<Issue> issues = new();
    bool painting;
    readonly TextBox suggestionQuery = new() { Width = 270, PlaceholderText = "Search suggestions", AccessibleName = "Search suggestions", Margin = new Padding(0, 0, 0, 8) };
    readonly CheckBox priority = new() { Text = "Priority", AutoSize = true };
    readonly CheckBox aiOnly = new() { Text = "AI only", AutoSize = true };
    Guid? currentSuggestion;
    readonly HashSet<string> dismissed = new();
    Font regularText = new("Segoe UI", 12f, FontStyle.Regular);
    Font underlineText = new("Segoe UI", 12f, FontStyle.Underline);
    CancellationTokenSource? aiCheck;
    List<Issue> aiIssues = new();
    string aiText = "";
    long revision;
    bool focusMode;
    SplitContainer? editorSplit;
    readonly ProgressBar targetProgress = new() { Dock = DockStyle.Bottom, Height = 4, Maximum = 1000, Visible = false };
    List<Issue> VisibleIssues => SuggestionTools.Visible(issues, query: suggestionQuery.Text, priority: priority.Checked, aiOnly: aiOnly.Checked);

    public MainWindow()
    {
        Text = "Just Type It";
        Icon = Program.AppIcon;
        Size = new Size(1200, 760);
        MinimumSize = new Size(860, 520);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(17, 23, 43);
        ForeColor = Color.FromArgb(238, 241, 252);
        editor.BackColor = Color.FromArgb(23, 30, 50);
        editor.ForeColor = ForeColor;
        score.ForeColor = ForeColor;
        stats.ForeColor = Color.FromArgb(180, 193, 218);
        AutoScaleMode = AutoScaleMode.Dpi;

        var toolbar = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(12, 10, 0, 6), BackColor = Color.FromArgb(24, 33, 56) };
        void AddButton(string text, Action a) { var b = new Button { Text = text, AutoSize = true, Padding = new Padding(8, 3, 8, 3), Margin = new Padding(0, 0, 8, 6) }; Brand.Button(b); b.Click += (_, _) => a(); toolbar.Controls.Add(b); }
        AddButton("Open…", OpenFile);
        AddButton("Save as…", SaveFile);
        AddButton("Copy all", () => { if (editor.TextLength > 0) Clipboard.SetText(editor.Text); });
        AddButton("Accept all", AcceptAll);
        AddButton("Rewrite…", RewriteSelection);
        using (var stream = typeof(Program).Assembly.GetManifestResourceStream("JustTypeIt.AppIcon.ico"))
            if (stream != null) { using var icon = new Icon(stream, 48, 48); toolbar.Controls.Add(new PictureBox { Image = icon.ToBitmap(), Width = 36, Height = 36, SizeMode = PictureBoxSizeMode.Zoom, AccessibleName = "Just Type It" }); }
        var langStrip = new MenuStrip { AutoSize = true, Dock = DockStyle.None, BackColor = toolbar.BackColor, Padding = new Padding(4, 2, 0, 0) };
        var langMenu = new ToolStripMenuItem("Languages");
        LanguageMenu.Fill(langMenu, Recheck);
        langStrip.Items.Add(langMenu);
        toolbar.Controls.Add(langStrip);
        toolbar.Controls.Add(new Label { Text = "  Formality:", AutoSize = true, Padding = new Padding(0, 6, 0, 0) });
        formality.Items.AddRange(Enum.GetNames<Formality>());
        formality.ForeColor = Color.FromArgb(30, 35, 48); formality.BackColor = Color.FromArgb(244, 245, 252);
        formality.SelectedItem = Store.Shared.Prefs.DefaultGoals.Formality.ToString();
        formality.SelectedIndexChanged += (_, _) => { Store.Shared.Prefs.DefaultGoals.Formality = Enum.Parse<Formality>((string)formality.SelectedItem!); Store.Shared.Save(); Recheck(); };
        toolbar.Controls.Add(formality);
        toolbar.Controls.Add(new Label { Text = "  Domain:", AutoSize = true, Padding = new Padding(0, 6, 0, 0) });
        domain.Items.AddRange(Enum.GetNames<Domain>());
        domain.ForeColor = Color.FromArgb(30, 35, 48); domain.BackColor = Color.FromArgb(244, 245, 252);
        domain.SelectedItem = Store.Shared.Prefs.DefaultGoals.Domain.ToString();
        domain.SelectedIndexChanged += (_, _) => { Store.Shared.Prefs.DefaultGoals.Domain = Enum.Parse<Domain>((string)domain.SelectedItem!); Store.Shared.Save(); Recheck(); };
        toolbar.Controls.Add(domain);

        var split = new SplitContainer { Dock = DockStyle.Fill, SplitterDistance = 760, FixedPanel = FixedPanel.Panel2 };
        editorSplit = split;
        AddButton("Writing tools…", () => {
            var menu = new ContextMenuStrip();
            foreach (var tool in Enum.GetValues<WritingTool>()) menu.Items.Add(tool.Label(), null, (_, _) => ApplyTool(tool));
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add(focusMode ? "Exit focus view" : "Focus writing view", null, (_, _) => ToggleFocus());
            menu.Items.Add("Word target…", null, (_, _) => SetWordTarget());
            var size = new ToolStripMenuItem("Text size");
            foreach (var points in new[] { 10, 12, 14, 16, 18, 20, 24 }) size.DropDownItems.Add($"{points} pt", null, (_, _) => SetTextSize(points));
            menu.Items.Add(size);
            menu.Items.Add("Export suggestion report…", null, (_, _) => ExportReport());
            menu.Show(Cursor.Position);
        });
        var editorHost = new Panel { Dock = DockStyle.Fill, Padding = new Padding(28, 20, 20, 10), BackColor = editor.BackColor };
        editorHost.Controls.Add(editor);
        split.Panel1.Controls.Add(editorHost);
        split.Panel1.Controls.Add(stats);
        split.Panel1.Controls.Add(targetProgress);
        split.Panel2.BackColor = BackColor;
        split.Panel2.Controls.Add(cards);
        split.Panel2.Controls.Add(score);
        var filters = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(16, 8, 16, 12), BackColor = split.Panel2.BackColor };
        filters.Controls.Add(suggestionQuery);
        var correctness = new CheckBox { Text = "Correctness only", Checked = Store.Shared.Prefs.CorrectnessOnly, AutoSize = true };
        correctness.CheckedChanged += (_, _) => { Store.Shared.Prefs.CorrectnessOnly = correctness.Checked; Store.Shared.Save(); Recheck(); };
        var reviewOptions = new ContextMenuStrip();
        foreach (var checkbox in new[] { priority, aiOnly, correctness })
        {
            var option = new ToolStripMenuItem(checkbox.Text) { Checked = checkbox.Checked, CheckOnClick = true };
            option.CheckedChanged += (_, _) => checkbox.Checked = option.Checked;
            reviewOptions.Items.Add(option);
        }
        reviewOptions.Items.Add("Clear filters", null, (_, _) => { suggestionQuery.Clear(); priority.Checked = false; aiOnly.Checked = false; correctness.Checked = false; foreach (ToolStripItem item in reviewOptions.Items) if (item is ToolStripMenuItem m && m.CheckOnClick) m.Checked = false; });
        void ActionButton(string label, Action action) { var button = new Button { Text = label, AutoSize = true }; Brand.Button(button); button.Click += (_, _) => action(); filters.Controls.Add(button); }
        ActionButton("Review options…", () => reviewOptions.Show(Cursor.Position));
        ActionButton("Fix correctness", () => ApplyBatch(VisibleIssues.Where(i => i.Group == IssueGroup.Correctness)));
        ActionButton("Previous", () => NavigateSuggestion(true));
        ActionButton("Next", () => NavigateSuggestion(false));
        ActionButton("Ready to send?", () => {
            var warnings = Proactive.PreSendWarnings(Norm(editor.Text), issues);
            MessageBox.Show(warnings.Count == 0 ? "No pre-send warnings found. Review the message before sending." : string.Join("\n\n", warnings.Select(w => w.Title + ": " + w.Detail)), "Ready to send?");
        });
        split.Panel2.Controls.Add(filters);
        suggestionQuery.BackColor = Brand.Panel; suggestionQuery.ForeColor = Brand.Text;
        suggestionQuery.TextChanged += (_, _) => BuildCards();
        priority.CheckedChanged += (_, _) => BuildCards();
        aiOnly.CheckedChanged += (_, _) => BuildCards();
        KeyPreview = true;
        KeyDown += (_, e) => {
            if (e.Control && e.Alt && e.KeyCode is Keys.Up or Keys.Down) { NavigateSuggestion(e.KeyCode == Keys.Up); e.SuppressKeyPress = true; }
        };
        Controls.Add(split);
        Controls.Add(toolbar);
        Shown += (_, _) => split.SplitterDistance = Math.Max(400, ClientSize.Width - 400);

        editor.Text = Store.Shared.DraftText;
        SetTextSize(Store.Shared.Prefs.EditorFontSize, save: false);
        editor.TextChanged += (_, _) => { if (painting) return; aiCheck?.Cancel(); revision++; debounce.Stop(); debounce.Start(); };
        debounce.Tick += (_, _) => { debounce.Stop(); Store.Shared.DraftText = editor.Text; Store.Shared.Save(); Recheck(); };
        Recheck();
    }

    static string Norm(string s) => s.Replace("\r\n", "\n");

    void Recheck()
    {
        var text = Norm(editor.Text);
        var previous = issues.FirstOrDefault(i => i.Id == currentSuggestion);
        if (!Store.Shared.Prefs.AIEverywhere) { aiCheck?.Cancel(); aiIssues.Clear(); aiText = ""; }
        issues = RuleEngine.Check(text, Store.Shared.Options()).Where(i => !dismissed.Contains(i.Key)).ToList();
        if (aiText == text && Store.Shared.Prefs.AIEverywhere) issues.AddRange(aiIssues.Where(i => !dismissed.Contains(i.Key) && (!Store.Shared.Prefs.CorrectnessOnly || i.Group == IssueGroup.Correctness)));
        var m = Metrics.Compute(text, issues);
        if (previous != null) currentSuggestion = issues.FirstOrDefault(i => i.Start == previous.Start && i.Kind == previous.Kind && i.Original == previous.Original)?.Id;
        score.Text = $"Make your words shine.   ·   Score {m.Overall}\n" +
                     string.Join("   ", Enum.GetValues<IssueGroup>().Select(g => $"{g}: {m.GroupCounts[g]}"));
        stats.Text = $"{m.Words} words · {m.Characters} characters · {Math.Max(1, (int)Math.Ceiling(m.ReadingMinutes))} min read · readability {m.Readability:0} ({m.ReadabilityLabel}) · tone: {string.Join(", ", m.Tones.Select(t => t.name))}";
        if (Store.Shared.Prefs.WordTarget > 0) stats.Text = $"{m.Words} / {Store.Shared.Prefs.WordTarget} words · " + stats.Text;
        targetProgress.Visible = Store.Shared.Prefs.WordTarget > 0;
        targetProgress.Value = (int)(WritingTools.Progress(m.Words, Store.Shared.Prefs.WordTarget) * targetProgress.Maximum);
        Underline();
        BuildCards();
        if (text != aiText && Store.Shared.Prefs.AIEverywhere) ScheduleAI(text);
    }

    async void ScheduleAI(string snapshot)
    {
        aiCheck?.Cancel();
        var cts = aiCheck = new CancellationTokenSource();
        var checkedRevision = revision;
        try
        {
            await Task.Delay(1500, cts.Token);
            if (snapshot != Norm(editor.Text)) return;
            var found = await Rewriter.Proofread(snapshot, Store.Shared.Options(), cts.Token);
            if (cts.IsCancellationRequested || IsDisposed || checkedRevision != revision || !ReferenceEquals(aiCheck, cts) || snapshot != Norm(editor.Text)) return;
            aiText = snapshot; aiIssues = found;
            Recheck();
        }
        catch (OperationCanceledException) { }
        catch { }
        finally { if (ReferenceEquals(aiCheck, cts)) aiCheck = null; cts.Dispose(); }
    }

    void Underline()
    {
        painting = true;
        int selStart = editor.SelectionStart, selLen = editor.SelectionLength;
        editor.SuspendLayout();
        try
        {
            NativeFormatting.Apply(editor, () =>
            {
                editor.SelectAll();
                editor.SelectionBackColor = editor.BackColor;
                editor.SelectionFont = regularText;
                foreach (var i in issues.Where(x => x.Length <= 60))
                {
                    int start = TextUtil.RawOffset(editor.Text, i.Start), end = TextUtil.RawOffset(editor.Text, i.End);
                    editor.Select(start, end - start);
                    editor.SelectionFont = underlineText;
                    var color = i.Group.Color();
                    editor.SelectionBackColor = Color.FromArgb((editor.BackColor.R * 4 + color.R) / 5, (editor.BackColor.G * 4 + color.G) / 5, (editor.BackColor.B * 4 + color.B) / 5);
                }
            });
        }
        finally
        {
            editor.Select(Math.Min(selStart, editor.TextLength), Math.Min(selLen, Math.Max(0, editor.TextLength - selStart)));
            editor.ResumeLayout();
            painting = false;
        }
    }

    void BuildCards()
    {
        cards.SuspendLayout();
        foreach (Control card in cards.Controls.Cast<Control>().ToArray()) card.Dispose();
        cards.Controls.Clear();
        var visible = VisibleIssues;
        if (visible.Count == 0)
        {
            cards.Controls.Add(new Label { Text = issues.Count == 0 ? "No suggestions found. Keep your ideas coming." : "No matches. Clear search or change filters.", AutoSize = true, ForeColor = Brand.Muted, Font = new Font("Segoe UI", 11f, FontStyle.Bold), Padding = new Padding(10), MaximumSize = new Size(320, 0) });
            if (!string.IsNullOrEmpty(suggestionQuery.Text) || aiOnly.Checked) {
                var reset = new Button { Text = "Clear filters", AutoSize = true };
                Brand.Button(reset);
                reset.Click += (_, _) => { aiOnly.Checked = false; suggestionQuery.Clear(); BuildCards(); };
                cards.Controls.Add(reset);
            }
        }
        foreach (var i in visible.Take(100))
        {
            var card = new Panel { Width = 340, BackColor = Color.FromArgb(30, 39, 64), Padding = new Padding(14), Margin = new Padding(0, 0, 0, 10), AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink };
            var inner = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true, WrapContents = false, Dock = DockStyle.Fill };
            inner.Controls.Add(new Label { Text = i.Title + (i.Source == IssueSource.AI ? " · AI" : ""), ForeColor = ForeColor, Font = new Font("Segoe UI", 10f, FontStyle.Bold), AutoSize = true });
            if (i.Length <= 80) inner.Controls.Add(new Label { Text = i.Original, Font = new Font("Segoe UI", 10f, i.Replacements.Count > 0 ? FontStyle.Strikeout : FontStyle.Regular), ForeColor = Color.FromArgb(182, 194, 217), AutoSize = true, MaximumSize = new Size(310, 0) });
            foreach (var r in i.Replacements.Take(3))
            {
                var color = i.Group.Color();
                var b = new Button { Text = r.Length == 0 ? "Remove" : r, AutoSize = true, FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(235 + color.R / 13, 235 + color.G / 13, 235 + color.B / 13), ForeColor = Color.FromArgb(35, 40, 48), Font = new Font("Segoe UI", 9.5f, FontStyle.Bold), MaximumSize = new Size(310, 0), Padding = new Padding(6, 3, 6, 3) };
                b.FlatAppearance.BorderColor = Color.FromArgb(210, 215, 220);
                var issue = i; var rep = r;
                b.Click += (_, _) => Apply(issue, rep);
                inner.Controls.Add(b);
            }
            inner.Controls.Add(new Label { Text = i.Explanation, AutoSize = true, MaximumSize = new Size(310, 0), ForeColor = Color.FromArgb(195, 205, 228) });
            var row = new FlowLayoutPanel { AutoSize = true };
            var dismiss = new LinkLabel { Text = "Dismiss", AutoSize = true, LinkColor = Color.FromArgb(127, 210, 245) };
            var dIssue = i;
            dismiss.Click += (_, _) => { dismissed.Add(dIssue.Key); Recheck(); };
            row.Controls.Add(dismiss);
            var copy = new LinkLabel { Text = "Copy fix", AutoSize = true, LinkColor = Color.FromArgb(127, 210, 245) };
            copy.Click += (_, _) => Clipboard.SetText(SuggestionTools.CopyText(dIssue));
            row.Controls.Add(copy);
            if (i.Kind.StartsWith("Spelling"))
            {
                var add = new LinkLabel { Text = "Add to dictionary", AutoSize = true, LinkColor = Brand.Cyan };
                add.Click += (_, _) => { Store.Shared.AddToDictionary(dIssue.Original); Recheck(); };
                row.Controls.Add(add);
            }
            inner.Controls.Add(row);
            card.Controls.Add(inner);
            var sel = i;
            card.Click += (_, _) => { editor.Focus(); int start = TextUtil.RawOffset(editor.Text, sel.Start), end = TextUtil.RawOffset(editor.Text, sel.End); editor.Select(start, end - start); editor.ScrollToCaret(); };
            cards.Controls.Add(card);
        }
        cards.ResumeLayout();
    }

    void Apply(Issue i, string replacement)
    {
        var text = Norm(editor.Text);
        if (replacement == i.Original || i.Start < 0 || i.Length <= 0 || i.Start > text.Length || i.Length > text.Length - i.Start || TextUtil.Sub(text, i.Start, i.Length) != i.Original) { Recheck(); return; }
        var raw = editor.Text;
        int rawStart = TextUtil.RawOffset(raw, i.Start), rawEnd = TextUtil.RawOffset(raw, i.End);
        editor.Select(rawStart, rawEnd - rawStart);
        editor.SelectedText = replacement;
        Store.Shared.Prefs.FixesAccepted++;
        Store.Shared.DraftText = editor.Text; Store.Shared.Save();
        Recheck();
    }

    void AcceptAll()
    {
        ApplyBatch(VisibleIssues);
    }

    void ApplyBatch(IEnumerable<Issue> suggestions)
    {
        var text = Norm(editor.Text);
        var fixedText = Rewriter.ApplyIssues(text, suggestions);
        if (fixedText == text) return;
        editor.SelectAll();
        editor.SelectedText = fixedText;
        Store.Shared.DraftText = editor.Text; Store.Shared.Save();
        Recheck();
    }

    void ApplyTool(WritingTool tool)
    {
        int start = editor.SelectionLength > 0 ? editor.SelectionStart : 0;
        int length = editor.SelectionLength > 0 ? editor.SelectionLength : editor.TextLength;
        var source = editor.Text.Substring(start, length);
        var output = tool.Apply(source);
        if (output == source) return;
        editor.Select(start, length); editor.SelectedText = output;
        Recheck();
    }

    void ToggleFocus()
    {
        focusMode = !focusMode;
        if (editorSplit != null) editorSplit.Panel2Collapsed = focusMode;
    }

    void SetTextSize(float size, bool save = true)
    {
        size = Math.Clamp(size, 10, 24);
        var oldRegular = regularText; var oldUnderline = underlineText;
        regularText = new Font("Segoe UI", size); underlineText = new Font("Segoe UI", size, FontStyle.Underline);
        Underline(); oldRegular.Dispose(); oldUnderline.Dispose();
        if (save) { Store.Shared.Prefs.EditorFontSize = size; Store.Shared.Save(); }
    }

    void SetWordTarget()
    {
        using var dialog = new Form { Text = "A little writing goal", Width = 360, Height = 170, StartPosition = FormStartPosition.CenterParent };
        var number = new NumericUpDown { Minimum = 0, Maximum = 100000, Increment = 50, Value = Store.Shared.Prefs.WordTarget, Dock = DockStyle.Top, AccessibleName = "Word target, zero disables" };
        var save = new Button { Text = "Save target", Dock = DockStyle.Bottom, DialogResult = DialogResult.OK };
        dialog.Controls.Add(new Label { Text = "Words to aim for. Set 0 to turn it off.", Dock = DockStyle.Top, Height = 36 });
        dialog.Controls.Add(number); dialog.Controls.Add(save); dialog.AcceptButton = save;
        if (dialog.ShowDialog(this) == DialogResult.OK) { Store.Shared.Prefs.WordTarget = (int)number.Value; Store.Shared.Save(); Recheck(); }
    }

    void ExportReport()
    {
        using var dialog = new SaveFileDialog { Filter = "Markdown|*.md", FileName = "Writing suggestions.md" };
        if (dialog.ShowDialog(this) != DialogResult.OK) return;
        try { File.WriteAllText(dialog.FileName, SuggestionTools.Report(VisibleIssues)); }
        catch (Exception e) { MessageBox.Show("Could not save the report: " + e.Message, "Just Type It"); }
    }

    void NavigateSuggestion(bool backwards)
    {
        var issue = SuggestionTools.Next(VisibleIssues, currentSuggestion, backwards);
        if (issue == null || TextUtil.Sub(Norm(editor.Text), issue.Start, issue.Length) != issue.Original) return;
        currentSuggestion = issue.Id;
        var raw = editor.Text;
        int start = TextUtil.RawOffset(raw, issue.Start), end = TextUtil.RawOffset(raw, issue.End);
        editor.Focus(); editor.Select(start, end - start); editor.ScrollToCaret();
    }

    async void RewriteSelection()
    {
        var src = editor.SelectionLength > 0 ? editor.SelectedText : editor.Text;
        var full = editor.Text;
        var sourceRevision = revision;
        int start = editor.SelectionLength > 0 ? editor.SelectionStart : 0;
        int length = src.Length;
        if (src.Trim().Length == 0) return;
        var menu = new ContextMenuStrip();
        void AddAction(ToolStripItemCollection target, RewriteMode mode)
        {
            target.Add(mode.Label(), null, async (_, _) =>
            {
                var v = await Rewriter.Versions(src.Replace("\r\n", "\n"), mode, count: 1, options: Store.Shared.Options());
                if (v.Count == 0) { MessageBox.Show(mode.WorksOffline() ? "No changes needed." : "This style needs a local AI model (install Ollama).", "Just Type It"); return; }
                if (revision != sourceRevision || editor.Text != full) { Clipboard.SetText(v[0]); MessageBox.Show("The draft changed. The result is on your clipboard instead.", "Just Type It"); return; }
                editor.Select(start, length);
                editor.SelectedText = v[0];
            });
        }
        foreach (var mode in RewriteModes.Normalize(Store.Shared.Prefs.QuickActions)) AddAction(menu.Items, mode);
        var more = new ToolStripMenuItem("More styles…");
        foreach (var mode in Enum.GetValues<RewriteMode>()) AddAction(more.DropDownItems, mode);
        menu.Items.Add(more);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add("Customize seven Quick Actions…", null, (_, _) => RewriteWindow.Configure(this));
        menu.Show(Cursor.Position);
        await Task.CompletedTask;
    }

    void OpenFile()
    {
        using var d = new OpenFileDialog { Filter = "Text and documents|*.txt;*.md;*.rtf|All files|*.*" };
        if (d.ShowDialog(this) != DialogResult.OK) return;
        if (d.FileName.EndsWith(".rtf", StringComparison.OrdinalIgnoreCase)) editor.LoadFile(d.FileName, RichTextBoxStreamType.RichText);
        else editor.Text = File.ReadAllText(d.FileName);
    }

    void SaveFile()
    {
        using var d = new SaveFileDialog { Filter = "Text|*.txt|Rich text|*.rtf", FileName = "Document" };
        if (d.ShowDialog(this) != DialogResult.OK) return;
        if (d.FileName.EndsWith(".rtf", StringComparison.OrdinalIgnoreCase)) editor.SaveFile(d.FileName, RichTextBoxStreamType.RichText);
        else File.WriteAllText(d.FileName, editor.Text);
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        // Keep running in the tray so checking continues in other apps.
        if (e.CloseReason == CloseReason.UserClosing) { e.Cancel = true; Hide(); }
        Store.Shared.DraftText = editor.Text; Store.Shared.Save();
        base.OnFormClosing(e);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) { aiCheck?.Cancel(); debounce.Dispose(); }
        base.Dispose(disposing);
        if (disposing) { regularText.Dispose(); underlineText.Dispose(); }
    }

    internal void TestSetText(string value) { editor.Text = value; debounce.Stop(); Recheck(); }
    internal string TestText => editor.Text;
    internal int TestVisibleCount => VisibleIssues.Count;
    internal void TestSearch(string query) { suggestionQuery.Text = query; }
    internal void TestFixCorrectness() => ApplyBatch(VisibleIssues.Where(i => i.Group == IssueGroup.Correctness));
    internal void TestAIOnly(bool value) { aiOnly.Checked = value; }
    internal void TestNavigate() => NavigateSuggestion(false);
    internal void TestBatchUndo() => editor.Undo();
    internal void TestWritingTool(WritingTool tool) => ApplyTool(tool);
    internal void TestFontSize(float size) => SetTextSize(size, save: false);
    internal bool TestToggleFocus() { ToggleFocus(); return focusMode && editorSplit?.Panel2Collapsed == true; }
}
