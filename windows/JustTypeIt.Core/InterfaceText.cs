using System.Collections.Generic;
using System.Text.Json;

namespace JustTypeIt;

public static class InterfaceText
{
    static readonly Dictionary<string, string> Spanish = Load();

    static Dictionary<string, string> Load()
    {
        using var stream = typeof(InterfaceText).Assembly.GetManifestResourceStream("JustTypeIt.interface-es.json")!;
        return JsonSerializer.Deserialize<Dictionary<string, string>>(stream)!;
    }

    public static string Get(string language, string label) => language == "es" && Spanish.TryGetValue(label, out var text) ? text : label;
}
