// Just Type It for Windows – created by Stefano Roman Gunness
// MIT License · https://github.com/stefanoromang/just-type-it

using System.Text.Json;

namespace JustTypeIt;

public sealed class Prefs
{
    public string InterfaceLanguage { get; set; } = "en";
    public string Appearance { get; set; } = "System";
    public Dialect Dialect { get; set; } = Dialect.American;
    public List<string> Languages { get; set; } = new(JustTypeIt.Languages.Defaults);
    public List<RewriteMode> QuickActions { get; set; } = new(RewriteModes.Primary);
    public bool PreserveDetails { get; set; }
    public bool CorrectnessOnly { get; set; }
    public bool GroupBySentence { get; set; }
    public int WordTarget { get; set; }
    public float EditorFontSize { get; set; } = 12;
    public Goals DefaultGoals { get; set; } = new();
    public List<string> Dictionary { get; set; } = new();
    public List<StyleRule> StyleRules { get; set; } = new();
    public bool CheckEverywhere { get; set; } = true;
    public bool ShowOnTextSelection { get; set; } = true;
    public bool OfferEmailReply { get; set; } = true;
    public bool AIEverywhere { get; set; } = true;
    public bool StartWithWindows { get; set; } = true;
    public bool Passive { get; set; } = true;
    public bool Hedging { get; set; } = true;
    public bool Inclusive { get; set; } = true;
    public List<string> PausedApps { get; set; } = new();
    public int FixesAccepted { get; set; }
    public bool Onboarded { get; set; }
    public bool Autocorrect { get; set; } = true;
    public bool ShowTone { get; set; } = true;
    public bool PreSendCheck { get; set; } = true;
    public int Rewrites { get; set; }
}

/// Settings and documents in %LOCALAPPDATA%\JustTypeIt. Nothing is sent anywhere.
public sealed class Store
{
    static readonly Lazy<Store> shared = new(() => new Store());
    public static Store Shared => shared.Value;
    public static string Dir { get; private set; } = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "JustTypeIt");
    internal static DirectoryInfo StartIsolatedSelfTest()
    {
        if (shared.IsValueCreated) throw new InvalidOperationException("Store already opened");
        var dir = Directory.CreateTempSubdirectory("jti-selftest-");
        Dir = dir.FullName;
        return dir;
    }
    static readonly JsonSerializerOptions Json = new() { WriteIndented = true };

    public Prefs Prefs { get; private set; } = new();
    public string DraftText { get; set; } = "";
    string? savedDraft;

    Store()
    {
        try
        {
            Directory.CreateDirectory(Dir);
            var p = Path.Combine(Dir, "prefs.json");
            if (File.Exists(p)) Prefs = JsonSerializer.Deserialize<Prefs>(File.ReadAllText(p)) ?? new();
            Prefs.Appearance = Appearances.Normalize(Prefs.Appearance);
            Prefs.PausedApps ??= new();
            Prefs.Languages = (Prefs.Languages ?? new()).Where(code => Languages.All.Any(l => l.Code == code)).Distinct().ToList();
            if (Prefs.Languages.Count == 0) Prefs.Languages = new(Languages.Defaults);
            Prefs.QuickActions = RewriteModes.Normalize(Prefs.QuickActions).ToList();
            Prefs.WordTarget = Math.Clamp(Prefs.WordTarget, 0, 100_000);
            Prefs.EditorFontSize = float.IsFinite(Prefs.EditorFontSize) ? Math.Clamp(Prefs.EditorFontSize, 10, 24) : 12;
            var d = Path.Combine(Dir, "draft.txt");
            DraftText = File.Exists(d) ? File.ReadAllText(d) : Welcome;
        }
        catch
        {
            // Do not discard a readable draft just because preferences could not be decoded.
            Prefs = new();
            var draft = Path.Combine(Dir, "draft.txt");
            try { DraftText = File.Exists(draft) ? File.ReadAllText(draft) : Welcome; }
            catch { DraftText = Welcome; }
        }
    }

    public const string Welcome =
        "Welcome to Just Type It! Start typing or paste you're text and suggestions will appear on the right.\r\n\r\n" +
        "Their are a few mistakes in this paragraph so you can see how it work. In order to make a decision, the team have discussed about it alot. " +
        "The report was written by the manager and it was very very good. I think maybe we should of sent it yesterday.\r\n\r\n" +
        "Click any suggestion to fix it in one click. Just Type It also checks what you type in Outlook, Word, Teams, Chrome and other apps.";

    public void Save()
    {
        try { FlushDraft(DraftText); } catch { }
        try
        {
            Directory.CreateDirectory(Dir);
            WriteAtomic(Path.Combine(Dir, "prefs.json"), JsonSerializer.Serialize(Prefs, Json));
        }
        catch { }
    }

    // Explicit exit must report disk errors rather than throwing away a pending editor change.
    internal void FlushDraft(string currentText)
    {
        DraftText = currentText;
        if (savedDraft == currentText) return;
        Directory.CreateDirectory(Dir);
        WriteAtomic(Path.Combine(Dir, "draft.txt"), currentText);
        savedDraft = currentText;
    }

    static void WriteAtomic(string path, string text)
    {
        var temporary = path + ".new";
        try { File.WriteAllText(temporary, text); File.Move(temporary, path, true); }
        finally { if (File.Exists(temporary)) File.Delete(temporary); }
    }

    public CheckOptions Options(Goals? goals = null) => new()
    {
        Dialect = Prefs.Dialect,
        Languages = Prefs.Languages.Count > 0 ? Prefs.Languages : new(JustTypeIt.Languages.Defaults),
        Goals = goals ?? Prefs.DefaultGoals,
        Dictionary = new HashSet<string>(Prefs.Dictionary, StringComparer.OrdinalIgnoreCase),
        StyleRules = Prefs.StyleRules,
        Passive = Prefs.Passive,
        Hedging = Prefs.Hedging,
        Inclusive = Prefs.Inclusive,
        PreserveDetails = Prefs.PreserveDetails,
        CorrectnessOnly = Prefs.CorrectnessOnly,
        Spelling = WindowsSpellChecker.Shared,
    };

    public void AddToDictionary(string word)
    {
        word = word.Trim();
        if (word.Length == 0 || Prefs.Dictionary.Contains(word, StringComparer.OrdinalIgnoreCase)) return;
        Prefs.Dictionary.Add(word);
        Save();
    }
}

/// The "Languages" menu shared by the tray and the main window: tick any of the 27 languages
/// (at least one stays on). English and Spanish are on by default.
static class LanguageMenu
{
    public static void Fill(ToolStripMenuItem root, Action? changed = null)
    {
        void Build()
        {
            var p = Store.Shared.Prefs;
            root.Text = InterfaceText.Get(p.InterfaceLanguage, "Writing languages") + ": " + Languages.Summary(p.Languages);
            root.DropDownItems.Clear();
            root.DropDownItems.Add(new ToolStripMenuItem("Checks each paragraph in its own language") { Enabled = false });
            root.DropDownItems.Add(new ToolStripSeparator());
            foreach (var l in Languages.All)
            {
                var item = new ToolStripMenuItem(l.MenuLabel) { Checked = p.Languages.Contains(l.Code) };
                item.Click += (_, _) =>
                {
                    if (p.Languages.Contains(l.Code)) { if (p.Languages.Count > 1) p.Languages.Remove(l.Code); }
                    else p.Languages.Add(l.Code);
                    Store.Shared.Save(); Build(); changed?.Invoke();
                };
                root.DropDownItems.Add(item);
            }
            root.DropDownItems.Add(new ToolStripSeparator());
            var variety = new ToolStripMenuItem("English variety");
            foreach (var d in Enum.GetValues<Dialect>())
            {
                var item = new ToolStripMenuItem(d + " English") { Checked = p.Dialect == d };
                item.Click += (_, _) => { p.Dialect = d; Store.Shared.Save(); Build(); changed?.Invoke(); };
                variety.DropDownItems.Add(item);
            }
            root.DropDownItems.Add(variety);
            root.DropDownItems.Add("Reset to English + Spanish", null, (_, _) => { p.Languages = new(Languages.Defaults); Store.Shared.Save(); Build(); changed?.Invoke(); });
        }
        Build();
    }
}
