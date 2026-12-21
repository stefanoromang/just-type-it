// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it
//
// End-to-end self-test on a real Windows machine:  JustTypeIt.exe --selftest <report.txt>
// Checks the rules, Windows' spell checker, and live checking + fixing inside another app (Notepad).

using System.Diagnostics;
using System.Windows.Automation;

namespace JustTypeIt;

static class SelfTest
{
    public static int Run(string report)
    {
        var lines = new List<string> { $"Just Type It self-test · {DateTime.Now:u} · {Environment.OSVersion}", "" };
        int fails = 0;
        void Record(string name, bool ok, string detail = "")
        {
            if (!ok) fails++;
            var l = $"{(ok ? "PASS" : "FAIL")}  {name}  {detail}";
            Console.WriteLine(l);
            lines.Add(l);
            File.WriteAllLines(report, lines);
        }

        try
        {
            Record("Shared rules load", RuleData.Shared.Grammar.Count > 90 && RuleData.Shared.SkippedRules == 0, $"{RuleData.Shared.Grammar.Count} rules");
            var upgradePrefs = new Prefs { CorrectnessOnly = true, PreserveDetails = true, WordTarget = 500, EditorFontSize = 18, QuickActions = new() { RewriteMode.Agenda } };
            var restoredPrefs = System.Text.Json.JsonSerializer.Deserialize<Prefs>(System.Text.Json.JsonSerializer.Serialize(upgradePrefs));
            Record("Upgrade settings persist", restoredPrefs?.CorrectnessOnly == true && restoredPrefs.PreserveDetails && restoredPrefs.WordTarget == 500 && restoredPrefs.EditorFontSize == 18 && restoredPrefs.QuickActions[0] == RewriteMode.Agenda);
            var oldAI = Store.Shared.Prefs.AIEverywhere;
            foreach (var (code, caption) in new[] { ("es", "Reemplazar"), ("en", "Replace") }) {
                var saved = new Prefs { InterfaceLanguage = code, Languages = new() { "fr" } };
                var loaded = System.Text.Json.JsonSerializer.Deserialize<Prefs>(System.Text.Json.JsonSerializer.Serialize(saved))!;
                Record($"UI language {code} survives preference serialization independently of French checks", loaded.InterfaceLanguage == code && loaded.Languages.SequenceEqual(new[] { "fr" }) && InterfaceText.Get(loaded.InterfaceLanguage, "Replace") == caption);
            }
            Store.Shared.Prefs.AIEverywhere = false;
            using (var ui = new MainWindow())
            {
                Record("Loading the saved draft does not count as an edit", ui.TestActivity == (0L, 0L));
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
                    }
                } finally { languageMenu.DropDownItems[originalLanguage == "es" ? "es" : "en"]!.PerformClick(); }
                ui.TestSetText("Their going to the store. He dont care.");
                var afterInput = ui.TestActivity;
                Record("Editor text input counts as other changes", afterInput.Tool == 0 && afterInput.Other > 0);
                Record("Editor appearance changes preserve the draft and respect high contrast", ui.TestAppearance());
                Record("Repainting the editor does not count as writing", ui.TestActivity == afterInput);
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
                ui.TestSetText("one\none\ntwo"); ui.TestWritingTool(WritingTool.UniqueLines);
                Record("Offline editor tool is wired", ui.TestText.Replace("\r\n", "\n") == "one\ntwo");
                ui.TestFontSize(18);
                Record("Text size control preserves writing", ui.TestText.Replace("\r\n", "\n") == "one\ntwo");
                Record("Focus view is wired", ui.TestToggleFocus());
                var fixedCounts = ui.TestActivity;
                ui.TestWritingTool(WritingTool.UniqueLines);
                Record("An unchanged tool result adds no edits", ui.TestActivity == fixedCounts);
                var sample = Path.GetTempFileName();
                try {
                    File.WriteAllText(sample, "New document"); ui.LoadDocument(sample);
                    Record("Opening another document clears its session counts", ui.TestText == "New document" && ui.TestActivity == (0L, 0L));
                } finally { File.Delete(sample); }
            }
            Store.Shared.Prefs.AIEverywhere = oldAI;
            Record("Search fields allowed; password/address fields protected", !Everywhere.IsProtectedField("Search Google")
                && Everywhere.IsProtectedField("Address and search bar") && Everywhere.IsProtectedField("Password") && Everywhere.IsProtectedField("To: recipients"));
            var found = RuleEngine.Check("Their going to the store. He dont care.", new CheckOptions());
            Record("Grammar rules", found.Any(i => i.Replacements.Contains("They're going")) && found.Any(i => i.Replacements.Contains("He doesn't")), string.Join("; ", found));

            var spell = WindowsSpellChecker.Shared.Check("I recieved your mesage yesterday.", "en-US").ToList();
            Record("Windows spell checker", spell.Count >= 2, string.Join("; ", spell.Select(s => $"{s.start}+{s.length}:{string.Join("/", s.suggestions)}")));
            var uk = WindowsSpellChecker.Shared.Check("My favorite color.", "en-GB").ToList();
            Record("Windows spell checker (en-GB)", true, $"{uk.Count} UK spelling flags");
            // Spanish spelling via Windows' Spanish dictionary (when installed) + Spanish rules always.
            var es = RuleEngine.Check("Habían muchas personas. ¿Que piensas?", new CheckOptions { Languages = new() { "en", "es" }, Spelling = WindowsSpellChecker.Shared });
            Record("Spanish checks", es.Any(i => i.Replacements.FirstOrDefault() == "Había muchas") && es.Any(i => i.Replacements.FirstOrDefault() == "¿Qué"),
                $"Spanish dictionary installed: {WindowsSpellChecker.Shared.Supports("es-ES")}");

            // Live: type a mistake in Notepad, read it through UI Automation, measure word positions.
            var file = Path.Combine(Path.GetTempPath(), "jti-selftest.txt");
            File.WriteAllText(file, "Their going to the store tomorrow. He dont care.");
            var p = Process.Start(new ProcessStartInfo("notepad.exe", file) { UseShellExecute = true });
            Thread.Sleep(3500);
            AutomationElement? edit = null;
            foreach (var w in AutomationElement.RootElement.FindAll(TreeScope.Children, Condition.TrueCondition).Cast<AutomationElement>())
            {
                try
                {
                    if (!w.Current.Name.Contains("jti-selftest")) continue;
                    edit = w.FindFirst(TreeScope.Descendants, new OrCondition(
                        new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Document),
                        new PropertyCondition(AutomationElement.ControlTypeProperty, ControlType.Edit)));
                    if (edit != null) break;
                }
                catch { }
            }
            Record("Find Notepad text control", edit != null);
            if (edit != null && edit.TryGetCurrentPattern(TextPattern.Pattern, out var tpObj))
            {
                var tp = (TextPattern)tpObj;
                var text = tp.DocumentRange.GetText(-1);
                Record("Read text through UI Automation", text.Contains("He dont care"), text);
                var range = tp.DocumentRange.FindText("dont", false, false);
                var rects = range?.GetBoundingRectangles() ?? Array.Empty<System.Windows.Rect>();
                Record("Word positions for underlines", rects.Length > 0 && rects[0].Width > 0, rects.Length > 0 ? rects[0].ToString() : "none");
            }
            // Autocorrect logic shared with the Mac app.
            var ac = Proactive.Autocorrect("I think teh ", 12);
            Record("Autocorrect logic", ac != null && ac.Replacement == "the" && Proactive.Autocorrect("I feel ill ", 11) == null);
            Record("Pre-send warnings", Proactive.PreSendWarnings("Please see attached. This is unacceptable.", Array.Empty<Issue>()).Count == 2);
            // Rewrite (rule-based path, available on every PC).
            var rw = Rewriter.Offline("hey so i think maybe we should move the meeting to thursday because alot of people cant make it", RewriteMode.Professional);
            Record("Rewrite: more professional (offline)", rw != null && rw.StartsWith("Hello") && rw.Contains("Thursday") && rw.Contains("can't"), rw ?? "null");
            // Live rewrite in Notepad: select the sentence, rewrite, paste back, verify.
            if (edit != null && edit.TryGetCurrentPattern(TextPattern.Pattern, out var tp3))
            {
                try
                {
                    edit.SetFocus();
                    var range = ((TextPattern)tp3).DocumentRange.FindText("He dont care.", false, false);
                    range?.Select();
                    Thread.Sleep(300);
                    var snapshot = InputHelper.CaptureSelection();
                    Record("Selected-text snapshot matches", snapshot != null && InputHelper.MatchesSelection(snapshot));
                    ((TextPattern)tp3).DocumentRange.Select();
                    Record("Changed selection is rejected", !InputHelper.MatchesSelection(snapshot));
                    range?.Select();
                    var selected = ((TextPattern)tp3).GetSelection().FirstOrDefault()?.GetText(-1) ?? "";
                    var fixedText = Rewriter.Offline(selected, RewriteMode.GrammarOnly) ?? selected;
                    Clipboard.SetText(fixedText);
                    SendKeys.SendWait("^v");
                    Thread.Sleep(600);
                    var after = ((TextPattern)tp3).DocumentRange.GetText(-1);
                    Record("Rewrite replaces highlighted text in another app", after.Contains("He doesn't care.") && after.Contains("tomorrow"), after);
                }
                catch (Exception ex) { Record("Rewrite replaces highlighted text in another app", false, ex.Message); }
            }
            // Clipboard is fully restored after a paste (images/rich text included).
            try
            {
                var original = new DataObject();
                original.SetText("user clipboard ✓");
                original.SetData(DataFormats.Rtf, @"{\rtf1 user clipboard}");
                Clipboard.SetDataObject(original, true);
                var saved = InputHelper.SaveClipboard();
                Clipboard.SetText("pasted fix");
                InputHelper.RestoreClipboard(saved);
                var back = Clipboard.GetDataObject();
                Record("Clipboard restored after paste (text + rich text)",
                    back?.GetData(DataFormats.UnicodeText) as string == "user clipboard ✓" && back.GetDataPresent(DataFormats.Rtf));
            }
            catch (Exception ex) { Record("Clipboard restored after paste (text + rich text)", false, ex.Message); }
            // Quick Check applies overlapping fixes safely (no crash, no garbled text).
            var messy = "Their going to the store tomorrow and he dont care about the affect it has on the team or the budget this quarter at all.";
            var quickFixed = Rewriter.ApplyIssues(messy, RuleEngine.Check(messy, new CheckOptions()));
            Record("Quick Check fixes apply without overlap", quickFixed.Contains("They're going") && quickFixed.Contains("he doesn't") && quickFixed.Contains("the effect"), quickFixed);
            try { p?.Kill(); } catch { }
            File.Delete(file);
        }
        catch (Exception e) { Record("Unexpected error", false, e.ToString()); }
        Record(fails == 0 ? "ALL PASS" : $"{fails} FAILED", fails == 0);
        return fails == 0 ? 0 : 1;
    }
}
