// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

namespace JustTypeIt;

/// The editor window: write or paste text, see underlines and suggestions, fix with a click.
public sealed class MainWindow : Form
{
    static string T(string label) => InterfaceText.Get(Store.Shared.Prefs.InterfaceLanguage, label);
    readonly RichTextBox editor = new() { Dock = DockStyle.Fill, BorderStyle = BorderStyle.None, DetectUrls = false, AccessibleName = "Draft text" };
    readonly FlowLayoutPanel cards = new() { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true, Padding = new Padding(16, 4, 8, 12) };
    readonly Label score = new() { Dock = DockStyle.Top, Height = 48, Padding = new Padding(18, 0, 16, 0) };
    readonly Label stats = new() { Dock = DockStyle.Bottom, Height = 48, Padding = new Padding(24, 6, 16, 0) };
    readonly System.Windows.Forms.Timer debounce = new() { Interval = 350 };
    readonly WritingActivity activity = new();
    List<Issue> issues = new();
    bool painting;
    readonly TextBox suggestionQuery = new() { Width = 270, AccessibleName = "Search suggestions", Margin = new Padding(0, 0, 0, 8) };
    readonly CheckBox priority = new() { Text = "Priority", AutoSize = true };
    readonly CheckBox aiOnly = new() { Text = "AI only", AutoSize = true };
    readonly CheckBox correctness = new() { Text = "Correctness only", AutoSize = true };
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
        var work = Screen.FromPoint(Cursor.Position).WorkingArea;
        Size = new Size(Math.Min(1200, work.Width), Math.Min(760, work.Height));
        MinimumSize = new Size(860, 520);
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Brand.Canvas;
        ForeColor = Brand.Text;
        editor.BackColor = Brand.Panel;
        editor.ForeColor = ForeColor;
        score.ForeColor = stats.ForeColor = Brand.Muted;
        AutoScaleMode = AutoScaleMode.Dpi;

        var toolbar = new MenuStrip { Dock = DockStyle.Top, BackColor = Brand.Panel, ForeColor = Brand.Text, Padding = new Padding(16, 10, 16, 10), ImageScalingSize = new Size(32, 32) };
        MainMenuStrip = toolbar;
        toolbar.Items.Add(new ToolStripLabel("Just Type It", Icon.ToBitmap()) { Font = new Font("Segoe UI", 12f, FontStyle.Bold), Margin = new Padding(0, 0, 24, 0) });
        var file = new ToolStripMenuItem("&File");
        file.DropDownItems.Add("Open…", null, (_, _) => OpenFile());
        file.DropDownItems.Add("Save as…", null, (_, _) => SaveFile());
        file.DropDownItems.Add("Copy all text", null, (_, _) => { if (editor.TextLength > 0) Clipboard.SetText(editor.Text); });
        toolbar.Items.Add(file);
        var tools = new ToolStripMenuItem("Writing &tools");
        foreach (var tool in Enum.GetValues<WritingTool>()) tools.DropDownItems.Add(tool.Label(), null, (_, _) => ApplyTool(tool));
        tools.DropDownItems.Add(new ToolStripSeparator());
        var focus = new ToolStripMenuItem("Focus view") { Name = "FocusView" };
        focus.Click += (_, _) => { ToggleFocus(); focus.Checked = focusMode; };
        tools.DropDownItems.Add(focus);
        tools.DropDownItems.Add("Word target…", null, (_, _) => SetWordTarget());
        var size = new ToolStripMenuItem("Text size");
        foreach (var points in new[] { 10, 12, 14, 16, 18, 20, 24 }) size.DropDownItems.Add($"{points} pt", null, (_, _) => SetTextSize(points));
        tools.DropDownItems.Add(size);
        tools.DropDownItems.Add("Export suggestion report…", null, (_, _) => ExportReport());
        var activityItem = new ToolStripMenuItem();
        void LabelActivity() => activityItem.Text = Store.Shared.Prefs.InterfaceLanguage == "es" ? "Actividad de escritura…" : "Writing activity…";
        LabelActivity(); tools.DropDownOpening += (_, _) => LabelActivity();
        activityItem.Click += (_, _) => ShowWritingActivity();
        tools.DropDownItems.Add(activityItem);
        toolbar.Items.Add(tools);
        var settings = new ToolStripMenuItem("&Settings");
        var interfaceMenu = new ToolStripMenuItem("Interface language") { Name = "InterfaceLanguage" };
        settings.DropDownItems.Add(interfaceMenu);
        var languages = new ToolStripMenuItem();
        settings.DropDownItems.Add(languages);
        var goals = Store.Shared.Prefs.DefaultGoals;
        void Choice<T>(string title, Func<T> get, Action<T> set) where T : struct, Enum {
            var group = new ToolStripMenuItem(title);
            foreach (var value in Enum.GetValues<T>()) {
                var item = new ToolStripMenuItem(value.ToString());
                group.DropDownOpening += (_, _) => item.Checked = value.Equals(get());
                item.Click += (_, _) => { set(value); Store.Shared.Save(); Recheck(); };
                group.DropDownItems.Add(item);
            }
            settings.DropDownItems.Add(group);
        }
        Choice("Formality", () => goals.Formality, value => goals.Formality = value);
        Choice("Writing context", () => goals.Domain, value => goals.Domain = value);
        var appearance = new ToolStripMenuItem("Appearance") { Name = "Appearance" };
        foreach (var mode in Appearances.Choices) {
            var item = new ToolStripMenuItem(mode) { Name = mode };
            appearance.DropDownOpening += (_, _) => item.Checked = Store.Shared.Prefs.Appearance == mode;
            item.Click += (_, _) => { Store.Shared.Prefs.Appearance = mode; Store.Shared.Save(); Brand.Refresh(); };
            appearance.DropDownItems.Add(item);
        }
        settings.DropDownItems.Add(appearance);
        settings.DropDownItems.Add("App block list…", null, (_, _) => ManagePausedApps());
        toolbar.Items.Add(settings);
        var rewriteAction = toolbar.Items.Add("&Rewrite…", null, (_, _) => RewriteSelection());
        rewriteAction.Name = "Rewrite";
        var help = new ToolStripMenuItem("&Help");
        help.DropDownItems.Add("How to use", null, (_, _) => ShowHowTo());
        help.DropDownItems.Add("Give feedback on GitHub…", null, (_, _) => OpenIssuePage("Feedback"));
        help.DropDownItems.Add("Report an issue on GitHub…", null, (_, _) => OpenIssuePage("Bug"));
        toolbar.Items.Add(help);

        var split = new SplitContainer { Dock = DockStyle.Fill, Size = ClientSize, SplitterDistance = ClientSize.Width - 400, FixedPanel = FixedPanel.Panel2, BackColor = Brand.Line, SplitterWidth = 3, Panel1MinSize = 270, Panel2MinSize = 370 };
        editorSplit = split;
        split.Panel1.BackColor = Brand.Panel;
        var editorHost = new Panel { Dock = DockStyle.Fill, Padding = new Padding(42, 12, 42, 12), BackColor = editor.BackColor };
        editorHost.Controls.Add(editor);
        split.Panel1.Controls.Add(editorHost);
        split.Panel1.Controls.Add(new Label { Text = "My draft", Dock = DockStyle.Top, Height = 78, Padding = new Padding(40, 24, 0, 0), Font = new Font("Segoe UI", 23f, FontStyle.Bold) });
        split.Panel1.Controls.Add(stats);
        split.Panel1.Controls.Add(targetProgress);
        split.Panel2.BackColor = BackColor;
        split.Panel2.Controls.Add(cards);
        var filters = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(16, 8, 16, 12), BackColor = split.Panel2.BackColor };
        var searchLabel = new Label { AutoSize = true, Margin = new Padding(0, 0, 0, 3) };
        filters.Controls.Add(searchLabel);
        filters.SetFlowBreak(searchLabel, true);
        filters.Controls.Add(suggestionQuery);
        correctness.Checked = Store.Shared.Prefs.CorrectnessOnly;
        correctness.CheckedChanged += (_, _) => { Store.Shared.Prefs.CorrectnessOnly = correctness.Checked; Store.Shared.Save(); Recheck(); };
        var reviewOptions = new ContextMenuStrip();
        foreach (var checkbox in new[] { priority, aiOnly, correctness })
        {
            var option = new ToolStripMenuItem(checkbox.Text) { Checked = checkbox.Checked, CheckOnClick = true };
            option.CheckedChanged += (_, _) => checkbox.Checked = option.Checked;
            checkbox.CheckedChanged += (_, _) => option.Checked = checkbox.Checked;
            reviewOptions.Items.Add(option);
        }
        reviewOptions.Items.Add("Clear filters", null, (_, _) => ClearFilters());
        var groupBySentence = new ToolStripMenuItem("Group by sentence") { CheckOnClick = true, Checked = Store.Shared.Prefs.GroupBySentence };
        groupBySentence.CheckedChanged += (_, _) => { Store.Shared.Prefs.GroupBySentence = groupBySentence.Checked; Store.Shared.Save(); BuildCards(); };
        reviewOptions.Items.Add(groupBySentence);
        void ActionButton(string label, Action action) { var button = new Button { Text = label, AutoSize = true }; Brand.Button(button); button.Click += (_, _) => action(); filters.Controls.Add(button); }
        reviewOptions.Items.Add(new ToolStripSeparator());
        reviewOptions.Items.Add("Fix correctness", null, (_, _) => ApplyBatch(VisibleIssues.Where(i => i.Group == IssueGroup.Correctness)));
        reviewOptions.Items.Add("Accept all shown", null, (_, _) => AcceptAll());
        var options = new Button { Text = "Options", AutoSize = true, ContextMenuStrip = reviewOptions };
        Brand.Button(options);
        options.Click += (_, _) => reviewOptions.Show(options, new Point(0, options.Height));
        filters.Controls.Add(options);
        ActionButton("Previous", () => NavigateSuggestion(true));
        ActionButton("Next", () => NavigateSuggestion(false));
        tools.DropDownItems.Add("Check before sending…", null, (_, _) => {
            var warnings = Proactive.PreSendWarnings(Norm(editor.Text), issues);
            MessageBox.Show(warnings.Count == 0 ? "No pre-send warnings found. Review the message before sending." : string.Join("\n\n", warnings.Select(w => w.Title + ": " + w.Detail)), "Ready to send?");
        });
        split.Panel2.Controls.Add(filters);
        split.Panel2.Controls.Add(score);
        split.Panel2.Controls.Add(new Label { Text = "Suggestions", Dock = DockStyle.Top, Height = 54, Padding = new Padding(16, 15, 0, 0), Font = new Font("Segoe UI", 17f, FontStyle.Bold) });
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
        // Capture only static chrome, never draft text, suggestions or replacement strings.
        var captions = new List<(string Key, Action<string> Set)>();
        void BindMenu(ToolStripItemCollection items) {
            foreach (ToolStripItem item in items) {
                if (item == languages || item is ToolStripSeparator) continue;
                if (item.Text is string key) captions.Add((key, value => item.Text = value));
                if (item is ToolStripDropDownItem sub && sub.HasDropDownItems) BindMenu(sub.DropDownItems);
            }
        }
        BindMenu(toolbar.Items); BindMenu(reviewOptions.Items);
        foreach (var control in split.Panel1.Controls.OfType<Label>().Concat(split.Panel2.Controls.OfType<Label>()).Cast<Control>().Concat(filters.Controls.OfType<Button>()))
            if (control != score && control != stats) captions.Add((control.Text, value => control.Text = value));
        foreach (var (code, name) in new[] { ("en", "English"), ("es", "Español") }) {
            var item = interfaceMenu.DropDownItems.Add(name);
            item.Name = code;
            item.Click += (_, _) => {
                Store.Shared.Prefs.InterfaceLanguage = code;
                Store.Shared.Save(); RefreshLanguage(); UpdateStats(); BuildCards();
            };
            interfaceMenu.DropDownOpening += (_, _) => ((ToolStripMenuItem)item).Checked = Store.Shared.Prefs.InterfaceLanguage == code;
        }
        void RefreshLanguage() {
            foreach (var (key, set) in captions) set(T(key));
            searchLabel.Text = suggestionQuery.AccessibleName = T("Search suggestions");
            interfaceMenu.ToolTipText = T("Advanced settings, rule explanations and some dialogs remain in English.");
            LanguageMenu.Fill(languages, Recheck);
        }
        RefreshLanguage();
        Shown += (_, _) => split.SplitterDistance = Math.Clamp(split.Width - LogicalToDeviceUnits(400), split.Panel1MinSize, split.Width - split.Panel2MinSize - split.SplitterWidth);

        editor.Text = Store.Shared.DraftText;
        SetTextSize(Store.Shared.Prefs.EditorFontSize, save: false);
        var lastText = editor.Text;
        editor.TextChanged += (_, _) => {
            if (painting || editor.Text == lastText) return;
            lastText = editor.Text; activity.RecordChange();
            aiCheck?.Cancel(); revision++; debounce.Stop(); debounce.Start();
        };
        debounce.Tick += (_, _) => { debounce.Stop(); Store.Shared.DraftText = editor.Text; Store.Shared.Save(); Recheck(); };
        Brand.Watch(this, () => {
            BackColor = split.Panel2.BackColor = filters.BackColor = Brand.Canvas;
            ForeColor = suggestionQuery.ForeColor = Brand.Text;
            split.BackColor = Brand.Line;
            editor.BackColor = editorHost.BackColor = split.Panel1.BackColor = suggestionQuery.BackColor = Brand.Panel;
            score.ForeColor = stats.ForeColor = Brand.Muted;
            toolbar.Renderer = Brand.MenuRenderer();
            toolbar.BackColor = Brand.Panel; toolbar.ForeColor = Brand.Text;
            // Drop-downs live in their own native windows rather than in the menu bar.
            void MenuColors(ToolStrip strip) {
                strip.ForeColor = Brand.Text; strip.BackColor = Brand.Panel; strip.Renderer = toolbar.Renderer;
                foreach (var item in strip.Items.OfType<ToolStripDropDownItem>()) if (item.HasDropDownItems) MenuColors(item.DropDown);
            }
            MenuColors(toolbar); MenuColors(reviewOptions);
            foreach (var b in filters.Controls.OfType<Button>()) Brand.Button(b);
            Underline(appearanceChanged: true); Brand.PaintChildren(cards);
        });
        Recheck();
    }

    void OpenIssuePage(string title)
    {
        try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo($"https://github.com/stefanoromang/just-type-it/issues/new?title={title}%3A%20") { UseShellExecute = true }); }
        catch (Exception e) { MessageBox.Show(this, "Could not open your browser: " + e.Message, "Just Type It"); }
    }

    static string Norm(string s) => s.Replace("\r\n", "\n");

    void ShowWritingActivity()
    {
        bool es = Store.Shared.Prefs.InterfaceLanguage == "es";
        var text = es
            ? $"Cambios con herramientas de Just Type It: {activity.ToolEdits:N0}\nOtros cambios: {activity.OtherEdits:N0}\n\nLos otros cambios incluyen escribir, pegar y deshacer. Los recuentos son solo de esta sesión y este documento. No indican quién escribió el texto."
            : $"Changes from Just Type It tools: {activity.ToolEdits:N0}\nOther changes: {activity.OtherEdits:N0}\n\nOther changes include typing, pasting, and undoing. These counts cover only this document in this session. They don’t identify who wrote the text.";
        MessageBox.Show(this, text, es ? "Actividad de escritura" : "Writing activity", MessageBoxButtons.OK, MessageBoxIcon.Information);
    }

    void ClearFilters() { suggestionQuery.Clear(); priority.Checked = false; aiOnly.Checked = false; correctness.Checked = false; }

    void ShowHowTo()
    {
        var sections = new[] {
            T("Review a draft") + "\n" + T("Type or paste in the editor. Each suggestion explains why the change is offered. Choose a replacement to accept it, or Dismiss to keep your wording."),
            T("Choose your languages") + "\n" + T("In Settings, enable English, Spanish or both for checking. Interface language changes menu labels, not your draft."),
            T("Appearance") + "\n" + (Store.Shared.Prefs.InterfaceLanguage == "es" ? "En Ajustes → Apariencia, elige Sistema, Claro, Oscuro, Modo SR claro o Modo SR oscuro. El contraste alto de Windows tiene prioridad." : "In Settings → Appearance, choose System, Light, Dark, SR Mode Light or SR Mode Dark. Windows high contrast takes priority."),
            T("Use the seven Quick Actions") + "\n" + T("Select text and choose Rewrite. Without a selection, Rewrite uses the whole draft. The defaults are professional, enthusiastic, casual, shorter, grammar only, translate to Spanish and translate to English.") + " " + T("Use Customize seven Quick Actions to change the buttons, then Save. Press Ctrl+Z in the editor to undo an edit. File → Save as saves a copy."),
            T("Checking in other apps and updates") + "\n" + T("Right-click the app icon in the taskbar notification area and choose Pause checking for a break. Basic checks work without AI. The same menu controls optional local AI suggestions and, on supported installations, weekly updates.")
        };
        MessageBox.Show(this, string.Join("\n\n", sections), T("How to use"), MessageBoxButtons.OK, MessageBoxIcon.Information);
    }

    void ManagePausedApps()
    {
        var paused = Store.Shared.Prefs.PausedApps;
        var names = Everywhere.Shared.ObservedApps.Concat(paused).Distinct(StringComparer.OrdinalIgnoreCase).OrderBy(Everywhere.FriendlyName).ToList();
        using var dialog = new Form { Text = "Pause in apps", Icon = Icon, ClientSize = new Size(440, 340), BackColor = Brand.Canvas, Padding = new Padding(18), StartPosition = FormStartPosition.CenterParent, AutoScaleMode = AutoScaleMode.Dpi, MinimizeBox = false, MaximizeBox = false };
        var hint = new Label { Text = names.Count == 0 ? "No apps yet. After Just Type It checks a supported writing field, its app appears here." : "Select the apps where automatic checking should pause. Clear a checkmark to resume.", Dock = DockStyle.Top, Height = 54 };
        var list = new CheckedListBox { Dock = DockStyle.Fill, AccessibleName = "Apps with automatic checking paused", CheckOnClick = true, IntegralHeight = false };
        foreach (var name in names) list.Items.Add($"{Everywhere.FriendlyName(name)} ({name}.exe)", paused.Contains(name, StringComparer.OrdinalIgnoreCase));
        var save = new Button { Text = "Save", AutoSize = true, DialogResult = DialogResult.OK };
        Brand.Button(save, true);
        var cancel = new Button { Text = "Cancel", AutoSize = true, DialogResult = DialogResult.Cancel };
        Brand.Button(cancel);
        var actions = new FlowLayoutPanel { Dock = DockStyle.Bottom, AutoSize = true, FlowDirection = FlowDirection.RightToLeft };
        actions.Controls.AddRange(new Control[] { save, cancel });
        dialog.Controls.Add(list); dialog.Controls.Add(hint); dialog.Controls.Add(actions);
        dialog.AcceptButton = save; dialog.CancelButton = cancel;
        Brand.Watch(dialog, () => { dialog.BackColor = Brand.Canvas; dialog.ForeColor = list.ForeColor = Brand.Text; list.BackColor = Brand.Panel; Brand.Button(save, true); Brand.Button(cancel); });
        if (dialog.ShowDialog(this) != DialogResult.OK) return;
        Store.Shared.Prefs.PausedApps = list.CheckedIndices.Cast<int>().Select(index => names[index]).ToList();
        Store.Shared.Save();
    }

    void Recheck()
    {
        var text = Norm(editor.Text);
        var previous = issues.FirstOrDefault(i => i.Id == currentSuggestion);
        if (!Store.Shared.Prefs.AIEverywhere) { aiCheck?.Cancel(); aiIssues.Clear(); aiText = ""; }
        issues = RuleEngine.Check(text, Store.Shared.Options()).Where(i => !dismissed.Contains(i.Key)).ToList();
        if (aiText == text && Store.Shared.Prefs.AIEverywhere) issues.AddRange(aiIssues.Where(i => !dismissed.Contains(i.Key) && (!Store.Shared.Prefs.CorrectnessOnly || i.Group == IssueGroup.Correctness)));
        if (previous != null) currentSuggestion = issues.FirstOrDefault(i => i.Start == previous.Start && i.Kind == previous.Kind && i.Original == previous.Original)?.Id;
        UpdateStats();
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

    void UpdateStats()
    {
        var m = Metrics.Compute(Norm(editor.Text), issues);
        score.Text = $"{T("Writing score")}: {m.Overall}\n" + string.Join("   ", Enum.GetValues<IssueGroup>().Select(g => $"{T(g.Label())}: {m.GroupCounts[g]}"));
        stats.Text = $"{m.Words} {T("words")} · {m.Characters} {T("characters")} · {Math.Max(1, (int)Math.Ceiling(m.ReadingMinutes))} {T("min read")} · {T("readability")} {m.Readability:0} ({m.ReadabilityLabel}) · {T("tone")}: {string.Join(", ", m.Tones.Select(t => t.name))}";
        if (Store.Shared.Prefs.WordTarget > 0) stats.Text = $"{m.Words} / {Store.Shared.Prefs.WordTarget} {T("words")} · " + stats.Text;
        targetProgress.Visible = Store.Shared.Prefs.WordTarget > 0;
        targetProgress.Value = (int)(WritingTools.Progress(m.Words, Store.Shared.Prefs.WordTarget) * targetProgress.Maximum);
    }

    void Underline(bool appearanceChanged = false)
    {
        painting = true;
        int selStart = editor.SelectionStart, selLen = editor.SelectionLength;
        editor.SuspendLayout();
        try
        {
            NativeFormatting.Apply(editor, () =>
            {
                if (appearanceChanged) editor.ForeColor = Brand.Text;
                editor.SelectAll();
                if (appearanceChanged) editor.SelectionColor = Brand.Text;
                editor.SelectionBackColor = editor.BackColor;
                editor.SelectionFont = regularText;
                foreach (var i in issues.Where(x => x.Length <= 60))
                {
                    int start = TextUtil.RawOffset(editor.Text, i.Start), end = TextUtil.RawOffset(editor.Text, i.End);
                    editor.Select(start, end - start);
                    editor.SelectionFont = underlineText;
                    var color = Brand.Mark(i.Group);
                    if (!SystemInformation.HighContrast) editor.SelectionBackColor = Color.FromArgb((editor.BackColor.R * 4 + color.R) / 5, (editor.BackColor.G * 4 + color.G) / 5, (editor.BackColor.B * 4 + color.B) / 5);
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
            cards.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = T(editor.TextLength == 0 ? "Start writing to see suggestions." : issues.Count == 0 ? "No suggestions right now." : "No matching suggestions."), AutoSize = true, ForeColor = Brand.Muted, Padding = new Padding(10), MaximumSize = new Size(320, 0) });
            if (!string.IsNullOrEmpty(suggestionQuery.Text) || aiOnly.Checked || correctness.Checked) {
                var reset = new Button { Text = T("Clear filters"), AutoSize = true };
                Brand.Button(reset);
                reset.Click += (_, _) => ClearFilters();
                cards.Controls.Add(reset);
            }
        }
        var shown = visible.Take(100);
        if (Store.Shared.Prefs.GroupBySentence && visible.Count > 0)
        {
            foreach (var group in SentenceGrouping.Groups(shown, Norm(editor.Text)))
            {
                cards.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = $"{InterfaceText.Get(Store.Shared.Prefs.InterfaceLanguage, "Sentence")} {group.Key}", AutoSize = true, ForeColor = Brand.Muted });
                foreach (var issue in group) AddCard(issue);
            }
        }
        else foreach (var issue in shown) AddCard(issue);
        cards.ResumeLayout();

        void AddCard(Issue i)
        {
            int w = LogicalToDeviceUnits(332), inside = LogicalToDeviceUnits(294);
            var inner = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, MinimumSize = new Size(w, 0), MaximumSize = new Size(w, 0), Padding = new Padding(LogicalToDeviceUnits(12)), Margin = new Padding(0, 0, 0, LogicalToDeviceUnits(8)), BackColor = Brand.Panel, WrapContents = false };
            inner.Tag = Brand.Role.Surface;
            inner.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = T(i.Group.Label()) + (i.Source == IssueSource.AI ? " · " + T("AI") : ""), ForeColor = Brand.Muted, AutoSize = true });
            inner.Controls.Add(new Label { Text = i.Title, Font = new Font("Segoe UI", 11f, FontStyle.Bold), AutoSize = true, MaximumSize = new Size(inside, 0) });
            if (i.Length <= 80) inner.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = i.Original, UseMnemonic = false, Font = new Font("Segoe UI", 10f, i.Replacements.Count > 0 ? FontStyle.Strikeout : FontStyle.Regular), ForeColor = Brand.Muted, AutoSize = true, MaximumSize = new Size(inside, 0) });
            foreach (var r in i.Replacements.Take(3))
            {
                var b = new Button { Text = r.Length == 0 ? T("Remove") : r, UseMnemonic = false, AutoSize = true, MaximumSize = new Size(inside, 0), Padding = new Padding(6, 3, 6, 3) };
                Brand.Button(b, r == i.Replacements[0]);
                if (r == i.Replacements[0]) b.Tag = Brand.Role.Primary;
                var issue = i; var rep = r;
                b.Click += (_, _) => Apply(issue, rep);
                inner.Controls.Add(b);
            }
            inner.Controls.Add(new Label { Tag = Brand.Role.Muted, Text = i.Explanation, UseMnemonic = false, AutoSize = true, MaximumSize = new Size(inside, 0), ForeColor = Brand.Muted, Margin = new Padding(3, 5, 3, 6) });
            var row = new FlowLayoutPanel { AutoSize = true };
            var dismiss = new LinkLabel { Text = T("Dismiss"), AutoSize = true, LinkColor = Brand.Link };
            var dIssue = i;
            dismiss.Click += (_, _) => { dismissed.Add(dIssue.Key); Recheck(); };
            row.Controls.Add(dismiss);
            var copy = new LinkLabel { Text = T("Copy fix"), AutoSize = true, LinkColor = Brand.Link };
            copy.Click += (_, _) => Clipboard.SetText(SuggestionTools.CopyText(dIssue));
            row.Controls.Add(copy);
            if (i.Kind.StartsWith("Spelling"))
            {
                var add = new LinkLabel { Text = T("Add to dictionary"), AutoSize = true, LinkColor = Brand.Link };
                add.Click += (_, _) => { Store.Shared.AddToDictionary(dIssue.Original); Recheck(); };
                row.Controls.Add(add);
            }
            inner.Controls.Add(row);
            var sel = i;
            inner.Click += (_, _) => { editor.Focus(); int start = TextUtil.RawOffset(editor.Text, sel.Start), end = TextUtil.RawOffset(editor.Text, sel.End); editor.Select(start, end - start); editor.ScrollToCaret(); };
            cards.Controls.Add(inner);
        }
    }

    void Apply(Issue i, string replacement)
    {
        var text = Norm(editor.Text);
        if (replacement == i.Original || i.Start < 0 || i.Length <= 0 || i.Start > text.Length || i.Length > text.Length - i.Start || TextUtil.Sub(text, i.Start, i.Length) != i.Original) { Recheck(); return; }
        var raw = editor.Text;
        int rawStart = TextUtil.RawOffset(raw, i.Start), rawEnd = TextUtil.RawOffset(raw, i.End);
        editor.Select(rawStart, rawEnd - rawStart);
        activity.WithToolEdit(() => editor.SelectedText = replacement);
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
        activity.WithToolEdit(() => editor.SelectedText = fixedText);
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
        editor.Select(start, length); activity.WithToolEdit(() => editor.SelectedText = output);
        Recheck();
    }

    void ToggleFocus()
    {
        focusMode = !focusMode;
        if (editorSplit != null) {
            if (focusMode && editorSplit.Panel2.ContainsFocus) editor.Focus();
            editorSplit.Panel2Collapsed = focusMode;
        }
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
        using var dialog = new Form { Text = "Word target", Width = 360, Height = 170, StartPosition = FormStartPosition.CenterParent };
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
        var selection = (editor.SelectionStart, editor.SelectionLength);
        int start = editor.SelectionLength > 0 ? editor.SelectionStart : 0;
        int length = src.Length;
        if (src.Trim().Length == 0) return;
        var menu = new ContextMenuStrip { Renderer = Brand.MenuRenderer(), BackColor = Brand.Panel, ForeColor = Brand.Text };
        menu.Closed += (_, _) => BeginInvoke(menu.Dispose);
        void AddAction(ToolStripItemCollection target, RewriteMode mode)
        {
            target.Add(T(mode.Label()), null, async (_, _) =>
            {
                var v = await Rewriter.Versions(src.Replace("\r\n", "\n"), mode, count: 1, options: Store.Shared.Options());
                if (v.Count == 0) { MessageBox.Show(mode.WorksOffline() ? "No changes needed." : "This style needs a local AI model (install Ollama).", "Just Type It"); return; }
                if (Norm(v[0]) == Norm(src)) return;
                if (revision != sourceRevision || editor.Text != full) { Clipboard.SetText(v[0]); MessageBox.Show("The draft changed. The result is on your clipboard instead.", "Just Type It"); return; }
                if (!ContainsFocus || selection != (editor.SelectionStart, editor.SelectionLength)) {
                    Clipboard.SetText(v[0]);
                    MessageBox.Show(Store.Shared.Prefs.InterfaceLanguage == "es" ? "Cambió el foco o la selección. El resultado está en el portapapeles." : "Focus or selection changed. The result is on your clipboard instead.", "Just Type It");
                    return;
                }
                editor.Select(start, length);
                activity.WithToolEdit(() => editor.SelectedText = v[0]);
            });
        }
        foreach (var mode in RewriteModes.Normalize(Store.Shared.Prefs.QuickActions)) AddAction(menu.Items, mode);
        var more = new ToolStripMenuItem(T("More styles…"));
        foreach (var mode in Enum.GetValues<RewriteMode>()) AddAction(more.DropDownItems, mode);
        menu.Items.Add(more);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(T("Customize seven Quick Actions…"), null, (_, _) => RewriteWindow.Configure(this));
        var rewrite = MainMenuStrip!.Items["Rewrite"]!;
        menu.Show(MainMenuStrip, new Point(rewrite.Bounds.Left, rewrite.Bounds.Bottom));
        await Task.CompletedTask;
    }

    void OpenFile()
    {
        using var d = new OpenFileDialog { Filter = "Text and documents|*.txt;*.md;*.rtf|All files|*.*" };
        if (d.ShowDialog(this) != DialogResult.OK) return;
        try { LoadDocument(d.FileName); }
        catch (Exception e) { MessageBox.Show(this, "Could not open the document: " + e.Message, "Just Type It"); }
    }

    internal void LoadDocument(string path)
    {
        if (path.EndsWith(".rtf", StringComparison.OrdinalIgnoreCase)) editor.LoadFile(path, RichTextBoxStreamType.RichText);
        else editor.Text = File.ReadAllText(path);
        activity.Reset();
    }

    void SaveFile()
    {
        using var d = new SaveFileDialog { Filter = "Text|*.txt|Rich text|*.rtf", FileName = "Document" };
        if (d.ShowDialog(this) != DialogResult.OK) return;
        if (d.FileName.EndsWith(".rtf", StringComparison.OrdinalIgnoreCase)) editor.SaveFile(d.FileName, RichTextBoxStreamType.RichText);
        else File.WriteAllText(d.FileName, editor.Text);
    }

    internal void FlushDraft() => Store.Shared.FlushDraft(editor.Text);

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
    internal (long Tool, long Other) TestActivity => (activity.ToolEdits, activity.OtherEdits);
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
