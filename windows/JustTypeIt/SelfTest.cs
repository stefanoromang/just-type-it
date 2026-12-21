// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it
//
// JustTypeIt.exe --selftest <new-report.txt> [--live-desktop (GitHub-hosted runners only)]
// Checks the rules, Windows' spell checker, and live checking + fixing inside another app (Notepad).

using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows.Automation;

namespace JustTypeIt;

static class SelfTest
{
    static IEnumerable<Control> Descendants(Control root) => root.Controls.Cast<Control>().SelectMany(c => Descendants(c).Prepend(c));

    static void TestAppearances(MainWindow ui, Action<string, bool, string> record)
    {
        const string fixture = "Their going to the store. He dont care.";
        var menu = (ToolStripMenuItem)ui.MainMenuStrip!.Items.Find("Appearance", true).Single();
        var editor = Descendants(ui).OfType<RichTextBox>().Single();
        var focusView = (ToolStripMenuItem)ui.MainMenuStrip.Items.Find("FocusView", true).Single();
        var originalMode = Store.Shared.Prefs.Appearance;
        var shots = Environment.GetEnvironmentVariable("JTI_THEME_SCREENSHOTS");
        using var rewrite = new RewriteWindow("Synthetic rewrite selection", IntPtr.Zero, null);
        using var card = new SuggestionCard();
        ui.Show();
        try {
            foreach (var mode in Appearances.Choices) {
                ui.TestSetText(fixture);
                editor.ClearUndo(); editor.Select(editor.TextLength, 0); editor.SelectedText = " Test.";
                editor.Select(0, 5);
                var action = Descendants(ui).OfType<Button>().First(b => Equals(b.Tag, Brand.Role.Primary));
                ui.Activate();
                bool focused = action.Focus();
                var before = ui.TestActivity;
                menu.DropDownItems[mode]!.PerformClick();
                var saved = System.Text.Json.JsonSerializer.Deserialize<Prefs>(File.ReadAllText(Path.Combine(Store.Dir, "prefs.json")))!;
                record(mode + ": menu persists selection without moving focus or changing text", saved.Appearance == mode &&
                    editor.Text == fixture + " Test." && editor.SelectedText == "Their" && ui.TestActivity == before && focused && action.Focused, "");
                bool dark = mode is "Dark" or Appearances.SrDark || mode == "System" && Microsoft.Win32.Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1) is 0;
                var sr = Appearances.PersonalPalette(mode, SystemInformation.HighContrast);
                var paper = SystemInformation.HighContrast ? SystemColors.Window : sr?.Panel ?? (dark ? Color.FromArgb(36, 46, 42) : Color.White);
                var canvas = SystemInformation.HighContrast ? SystemColors.Control : sr?.Canvas ?? (dark ? Color.FromArgb(23, 30, 28) : Color.FromArgb(246, 248, 246));
                var ink = SystemInformation.HighContrast ? SystemColors.WindowText : sr?.Text ?? (dark ? Color.FromArgb(239, 246, 241) : Color.FromArgb(34, 39, 47));
                var accent = SystemInformation.HighContrast ? SystemColors.Highlight : sr?.Main ?? (dark ? Color.FromArgb(135, 224, 184) : Color.FromArgb(0, 104, 83));
                record(mode + ": editor, rewrite and overlay use the resolved colors", ui.BackColor.ToArgb() == canvas.ToArgb() && editor.BackColor.ToArgb() == paper.ToArgb() &&
                    editor.SelectionColor.ToArgb() == ink.ToArgb() && action.BackColor.ToArgb() == accent.ToArgb() && rewrite.BackColor.ToArgb() == canvas.ToArgb() &&
                    Descendants(rewrite).OfType<TextBox>().All(t => t.BackColor.ToArgb() == paper.ToArgb() && t.ForeColor.ToArgb() == ink.ToArgb()) &&
                    card.BackColor.ToArgb() == paper.ToArgb() && card.ForeColor.ToArgb() == ink.ToArgb(), SystemInformation.HighContrast ? "Windows high contrast" : "");
                if (mode != "System" && !string.IsNullOrWhiteSpace(shots)) CaptureEditor(ui, shots, mode);
                focusView.PerformClick();
                bool focusEntered = focusView.Checked && editor.Focused && editor.SelectedText == "Their" && !action.Visible;
                focusView.PerformClick();
                record(mode + ": focus view returns to the same draft selection", focusEntered && !focusView.Checked && action.Visible && editor.SelectedText == "Their", "");
                editor.Undo();
                bool undoKept = editor.Text == fixture;
                editor.Focus(); editor.Select(0, 5); editor.SelectedText = "They're";
                bool edited = editor.Text == "They're" + fixture[5..];
                editor.Undo();
                record(mode + ": text edits and native undo work across the switch", undoKept && edited && editor.Focused && editor.Text == fixture, "");
            }
        } finally { menu.DropDownItems[originalMode]!.PerformClick(); ui.Hide(); }
    }

    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr hwnd, IntPtr dc, uint flags);
    static void CaptureEditor(MainWindow ui, string directory, string mode)
    {
        // Render only this fixture window, never the desktop, clipboard or adjacent applications.
        Directory.CreateDirectory(directory);
        ui.Refresh();
        using var bitmap = new Bitmap(ui.ClientSize.Width, ui.ClientSize.Height);
        using (var graphics = Graphics.FromImage(bitmap)) {
            var dc = graphics.GetHdc();
            try { if (!PrintWindow(ui.Handle, dc, 3)) throw new IOException("Could not render editor window"); }
            finally { graphics.ReleaseHdc(dc); }
        }
        using var file = new FileStream(Path.Combine(directory, "windows-editor-" + mode.ToLowerInvariant().Replace(' ', '-') + ".png"), FileMode.CreateNew);
        bitmap.Save(file, System.Drawing.Imaging.ImageFormat.Png);
    }

    public static int Run(string report, bool liveDesktop)
    {
        var dir = Store.StartIsolatedSelfTest();
        try { ApplicationConfiguration.Initialize(); return RunIsolated(report, liveDesktop); }
        finally { dir.Delete(recursive: true); }
    }

    static int RunIsolated(string report, bool liveDesktop)
    {
        using var log = new StreamWriter(new FileStream(report, FileMode.CreateNew, FileAccess.Write, FileShare.Read)) { AutoFlush = true };
        log.WriteLine($"Just Type It self-test · {DateTime.Now:u} · {Environment.OSVersion}");
        int fails = 0, skips = 0;
        void Skip(string name) { skips++; log.WriteLine("SKIP  " + name); }
        void Record(string name, bool ok, string detail = "")
        {
            if (!ok) fails++;
            var l = $"{(ok ? "PASS" : "FAIL")}  {name}  {detail}";
            Console.WriteLine(l);
            log.WriteLine(l);
        }

        try
        {
            Record("Shared rules load", RuleData.Shared.Grammar.Count > 90 && RuleData.Shared.SkippedRules == 0, $"{RuleData.Shared.Grammar.Count} rules");
            var upgradePrefs = new Prefs { CorrectnessOnly = true, PreserveDetails = true, WordTarget = 500, EditorFontSize = 18, QuickActions = new() { RewriteMode.Agenda } };
            var restoredPrefs = System.Text.Json.JsonSerializer.Deserialize<Prefs>(System.Text.Json.JsonSerializer.Serialize(upgradePrefs));
            Record("Upgrade settings persist", restoredPrefs?.CorrectnessOnly == true && restoredPrefs.PreserveDetails && restoredPrefs.WordTarget == 500 && restoredPrefs.EditorFontSize == 18 && restoredPrefs.QuickActions[0] == RewriteMode.Agenda);
            const string seed = "Isolated self-test draft.";
            File.WriteAllText(Path.Combine(Store.Dir, "draft.txt"), seed);
            foreach (var (code, caption) in new[] { ("es", "Reemplazar"), ("en", "Replace") }) {
                var saved = new Prefs { InterfaceLanguage = code, Languages = new() { "fr" } };
                var loaded = System.Text.Json.JsonSerializer.Deserialize<Prefs>(System.Text.Json.JsonSerializer.Serialize(saved))!;
                Record($"UI language {code} survives preference serialization independently of French checks", loaded.InterfaceLanguage == code && loaded.Languages.SequenceEqual(new[] { "fr" }) && InterfaceText.Get(loaded.InterfaceLanguage, "Replace") == caption);
            }
            Store.Shared.Prefs.AIEverywhere = false;
            using (var ui = new MainWindow())
            {
                Record("Loading the isolated saved draft does not count as an edit", ui.TestText == seed && ui.TestActivity == (0L, 0L));
                var originalLanguage = Store.Shared.Prefs.InterfaceLanguage;
                var writingLanguages = Store.Shared.Prefs.Languages.ToArray();
                var languageMenu = (ToolStripMenuItem)ui.MainMenuStrip!.Items.Find("InterfaceLanguage", true).Single();
                var draft = ui.TestText;
                try {
                    foreach (var (code, title) in new[] { ("es", "R&eescribir…"), ("en", "&Rewrite…") }) {
                        languageMenu.DropDownItems[code]!.PerformClick();
                        var restored = System.Text.Json.JsonSerializer.Deserialize<Prefs>(File.ReadAllText(Path.Combine(Store.Dir, "prefs.json")))!;
                        Record("Language selector updates actual rewrite caption and saved preference: " + code,
                            ui.MainMenuStrip.Items["Rewrite"]!.Text == title && ui.TestText == draft && restored.InterfaceLanguage == code && restored.Languages.SequenceEqual(writingLanguages));
                        var appearanceMenu = (ToolStripMenuItem)ui.MainMenuStrip.Items.Find("Appearance", true).Single();
                        Record("Appearance menu labels: " + code, appearanceMenu.Text == InterfaceText.Get(code, "Appearance") && Appearances.Choices.All(m => appearanceMenu.DropDownItems[m]?.Text == InterfaceText.Get(code, m)));
                    }
                } finally { languageMenu.DropDownItems[originalLanguage == "es" ? "es" : "en"]!.PerformClick(); }
                ui.TestSetText("Their going to the store. He dont care.");
                var afterInput = ui.TestActivity;
                Record("Editor text input counts as other changes", afterInput.Tool == 0 && afterInput.Other > 0);
                ui.TestSearch("He dont");
                Record("Editor search filters visible suggestions", ui.TestVisibleCount == 1);
                ui.TestFixCorrectness();
                var afterFix = ui.TestActivity;
                Record("A batch fix counts as tool changes only", afterFix.Tool > 0 && afterFix.Other == afterInput.Other);
                Record("Fix correctness respects search", ui.TestText.Contains("He doesn't") && ui.TestText.Contains("Their going"));
                ui.TestBatchUndo();
                Record("Undo is an unattributed change", ui.TestActivity.Tool == afterFix.Tool && ui.TestActivity.Other > afterFix.Other);
                Record("Batch correction supports undo", ui.TestText.Contains("He dont"));
                ui.TestSearch(""); ui.TestNavigate();
                ui.TestAIOnly(true);
                Record("AI-only view excludes deterministic suggestions", ui.TestVisibleCount == 0);
                ui.TestAIOnly(false);
                TestAppearances(ui, Record);
                ui.TestSetText("one\none\ntwo"); ui.TestWritingTool(WritingTool.UniqueLines);
                Record("Offline editor tool is wired", ui.TestText.Replace("\r\n", "\n") == "one\ntwo");
                ui.TestFontSize(18);
                Record("Text size control preserves writing", ui.TestText.Replace("\r\n", "\n") == "one\ntwo");
                Record("Focus view is wired", ui.TestToggleFocus());
                var fixedCounts = ui.TestActivity;
                ui.TestWritingTool(WritingTool.UniqueLines);
                Record("An unchanged tool result adds no edits", ui.TestActivity == fixedCounts);
                var sample = Path.Combine(Store.Dir, "sample.txt");
                File.WriteAllText(sample, "New document"); ui.LoadDocument(sample);
                Record("Opening another document clears its session counts", ui.TestText == "New document" && ui.TestActivity == (0L, 0L));
            }
            Record("Search fields allowed; password/address fields protected", !Everywhere.IsProtectedField("Search Google")
                && Everywhere.IsProtectedField("Address and search bar") && Everywhere.IsProtectedField("Password") && Everywhere.IsProtectedField("To: recipients"));
            var found = RuleEngine.Check("Their going to the store. He dont care.", new CheckOptions());
            Record("Grammar rules", found.Any(i => i.Replacements.Contains("They're going")) && found.Any(i => i.Replacements.Contains("He doesn't")), string.Join("; ", found));

            var spell = WindowsSpellChecker.Shared.Check("I recieved your mesage yesterday.", "en-US").ToList();
            Record("Windows spell checker", spell.Count >= 2, string.Join("; ", spell.Select(s => $"{s.start}+{s.length}:{string.Join("/", s.suggestions)}")));
            // The checker can fall back to another English dictionary: do not claim dialect coverage.
            if (WindowsSpellChecker.Shared.Supports("en-GB"))
                Record("English spelling via en-GB request (fallback allowed)", WindowsSpellChecker.Shared.Check("I recieved it.", "en-GB").Any(e => e.start == 2 && e.length == "recieved".Length));
            else Skip("en-GB spelling request: no English dictionary available");
            // Spanish spelling via Windows' Spanish dictionary (when installed) + Spanish rules always.
            var es = RuleEngine.Check("Habían muchas personas. ¿Que piensas?", new CheckOptions { Languages = new() { "en", "es" }, Spelling = WindowsSpellChecker.Shared });
            Record("Spanish checks", es.Any(i => i.Replacements.FirstOrDefault() == "Había muchas") && es.Any(i => i.Replacements.FirstOrDefault() == "¿Qué"),
                $"Spanish dictionary installed: {WindowsSpellChecker.Shared.Supports("es-ES")}");

            // Autocorrect logic shared with the Mac app.
            var ac = Proactive.Autocorrect("I think teh ", 12);
            Record("Autocorrect logic", ac != null && ac.Replacement == "the" && Proactive.Autocorrect("I feel ill ", 11) == null);
            Record("Pre-send warnings", Proactive.PreSendWarnings("Please see attached. This is unacceptable.", Array.Empty<Issue>()).Count == 2);
            // Rewrite (rule-based path, available on every PC).
            var rw = Rewriter.Offline("hey so i think maybe we should move the meeting to thursday because alot of people cant make it", RewriteMode.Professional);
            Record("Rewrite: more professional (offline)", rw != null && rw.StartsWith("Hello") && rw.Contains("Thursday") && rw.Contains("can't"), rw ?? "null");
            if (!liveDesktop) Skip("Live Notepad and clipboard: --live-desktop not requested");
            else if (Environment.GetEnvironmentVariable("GITHUB_ACTIONS") != "true" || Environment.GetEnvironmentVariable("RUNNER_ENVIRONMENT") != "github-hosted")
                Record("Live desktop requires a disposable GitHub-hosted runner", false);
            else LiveNotepad(Record);
            // Quick Check applies overlapping fixes safely (no crash, no garbled text).
            var messy = "Their going to the store tomorrow and he dont care about the affect it has on the team or the budget this quarter at all.";
            var quickFixed = Rewriter.ApplyIssues(messy, RuleEngine.Check(messy, new CheckOptions()));
            Record("Quick Check fixes apply without overlap", quickFixed.Contains("They're going") && quickFixed.Contains("he doesn't") && quickFixed.Contains("the effect"), quickFixed);
        }
        catch (Exception e) { Record("Unexpected error", false, e.ToString()); }
        log.WriteLine($"{skips} skipped");
        Record(fails == 0 ? "ALL PASS" : $"{fails} FAILED", fails == 0);
        return fails == 0 ? 0 : 1;
    }

    [DllImport("user32.dll")]
    static extern uint GetClipboardSequenceNumber();
    [DllImport("user32.dll")]
    static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint message, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);

    static void LiveNotepad(Action<string, bool, string> record)
    {
        var token = "jti-" + Guid.NewGuid().ToString("N");
        var file = Path.Combine(Store.Dir, token + ".txt");
        const string sentence = "He dont care.";
        var text = token + ". Their going to the store tomorrow. " + sentence;
        File.WriteAllText(file, text);
        using var p = Process.Start(new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "notepad.exe")) { UseShellExecute = false, ArgumentList = { file } })
            ?? throw new InvalidOperationException("Notepad did not launch");
        try
        {
            void Until(string name, Func<bool> ready)
            {
                if (!SpinWait.SpinUntil(() => {
                    if (p.HasExited) throw new InvalidOperationException("Owned Notepad exited: " + name);
                    try { return ready(); } catch (ElementNotAvailableException) { return false; }
                }, TimeSpan.FromSeconds(10))) throw new TimeoutException(name);
                record(name, true, "");
            }
            AutomationElement? edit = null;
            TextPattern? pattern = null;
            Until("Owned Notepad edit control has TextPattern and exact fixture text", () => {
                p.Refresh();
                if (p.MainWindowHandle == IntPtr.Zero || !p.MainWindowTitle.Contains(token, StringComparison.Ordinal)) return false;
                var window = AutomationElement.FromHandle(p.MainWindowHandle);
                foreach (AutomationElement el in window.FindAll(TreeScope.Descendants, new PropertyCondition(AutomationElement.ProcessIdProperty, p.Id)))
                {
                    if (el.Current.NativeWindowHandle == 0 || !el.TryGetCurrentPattern(TextPattern.Pattern, out var obj) || obj is not TextPattern tp || tp.DocumentRange.GetText(-1).TrimEnd('\r','\n') != text) continue;
                    edit = el; pattern = tp; return true;
                }
                return false;
            });
            var tp = pattern!;
            var range = tp.DocumentRange.FindText(sentence, false, false) ?? throw new InvalidOperationException("Fixture sentence not found");
            Until("Word positions for underlines", () => tp.DocumentRange.FindText("dont", false, false)?.GetBoundingRectangles().Any(r => r.Width > 0 && r.Height > 0) == true);
            edit!.SetFocus(); range.Select();
            InputHelper.SelectionSnapshot? snapshot = null;
            Until("Selected fixture sentence matches", () => (snapshot = InputHelper.CaptureSelection(edit))?.Selected == sentence && InputHelper.MatchesSelection(snapshot));
            tp.DocumentRange.Select();
            Until("Changed selection is rejected", () => tp.GetSelection().SingleOrDefault()?.GetText(-1).TrimEnd('\r','\n') == text && !InputHelper.MatchesSelection(snapshot));
            range.Select();
            Until("Original fixture selection restored", () => InputHelper.MatchesSelection(snapshot));
            var replacement = Rewriter.Offline(sentence, RewriteMode.GrammarOnly);
            if (replacement != "He doesn't care.") throw new InvalidOperationException("Unexpected fixture rewrite");
            if (Clipboard.GetDataObject()?.GetFormats(false).Length > 0) throw new InvalidOperationException("Refusing to replace a nonempty desktop clipboard");
            uint owned = 0;
            try
            {
                var fixture = new DataObject();
                fixture.SetText("fixture clipboard ✓");
                const string rtf = @"{\rtf1 fixture clipboard}";
                fixture.SetData(DataFormats.Rtf, rtf);
                Clipboard.SetDataObject(fixture, true); owned = GetClipboardSequenceNumber();
                var saved = InputHelper.SaveClipboard() ?? throw new InvalidOperationException("Could not snapshot fixture clipboard");
                if (GetClipboardSequenceNumber() != owned) throw new InvalidOperationException("Clipboard ownership changed");
                Clipboard.SetText(replacement); owned = GetClipboardSequenceNumber();
                // WM_PASTE addresses only this owned edit HWND, never the desktop's current focus.
                var hwnd = (IntPtr)edit.Current.NativeWindowHandle;
                GetWindowThreadProcessId(hwnd, out var pid);
                if (pid != p.Id || p.HasExited || !InputHelper.MatchesSelection(snapshot) || SendMessageTimeout(hwnd, 0x0302, IntPtr.Zero, IntPtr.Zero, 2, 3000, out _) == IntPtr.Zero)
                    throw new InvalidOperationException("Paste to owned fixture refused or timed out");
                Until("Rewrite replaces only the fixture selection", () => tp.DocumentRange.GetText(-1).TrimEnd('\r','\n') == text.Replace(sentence, replacement));
                if (GetClipboardSequenceNumber() != owned) throw new InvalidOperationException("Clipboard ownership changed");
                InputHelper.RestoreClipboard(saved); owned = GetClipboardSequenceNumber();
                var back = Clipboard.GetDataObject();
                record("Fixture clipboard restored (text + rich text)", back?.GetData(DataFormats.UnicodeText) as string == "fixture clipboard ✓" && back.GetData(DataFormats.Rtf) as string == rtf, "");
            }
            finally { if (owned != 0 && GetClipboardSequenceNumber() == owned) Clipboard.Clear(); }
        }
        finally { if (!p.HasExited) { p.Kill(); if (!p.WaitForExit(5000)) throw new TimeoutException("Owned Notepad cleanup"); } }
    }
}
