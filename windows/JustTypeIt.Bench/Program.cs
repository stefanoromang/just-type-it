using JustTypeIt;
using System.Diagnostics;
using System.Text.Json;

if (args.Contains("test")) {
    var samples = new List<string> { "", "🙂a\r\nñ", "\r\r\n\n" };
    foreach (int n in Enumerable.Range(0, 7))
        foreach (string s in samples.ToArray().Where(s => s.Length == n))
            foreach (char c in "x\r\n") samples.Add(s+c);
    foreach (var s in samples) {
        var map = new List<int> { 0 };
        for (int i=0; i<s.Length;) { i += s.AsSpan(i).StartsWith("\r\n") ? 2 : 1; map.Add(i); }
        foreach (int k in Enumerable.Range(-2,s.Length+6).Append(int.MaxValue))
            if (TextUtil.RawOffset(s,k) != map[Math.Clamp(k,0,map.Count-1)]) throw new Exception(s+" offset "+k);
    }
    Console.WriteLine($"Verified {samples.Count} offset cases at every position"); return;
}
var clock = Stopwatch.StartNew();
var doc = string.Join("\n\n", new[]{"clean-corpus","error-corpus","spanish-errors"}.Select(x => File.ReadAllText("Tests/"+x+".txt").Replace("\r\n","\n")))+"\n🙂 On monday I recieved teh message.";
var issues = RuleEngine.Check(doc,new());
string snapshot=JsonSerializer.Serialize(issues.Select(i=>new {i.Start,i.Length,i.Original,i.Replacements,i.Group,i.Kind,i.Title,i.Explanation,i.Source}));
uint signature=2166136261; foreach(char c in snapshot) signature=unchecked((signature^c)*16777619);
var shown=issues.Where(i=>i.Length<=60).ToArray(); var forms=new[]{doc,doc.Replace("\n","\r\n")};
var setup=clock.Elapsed; clock.Restart(); long sum=0;
for(int round=0;round<900;round++) foreach(var text in forms) foreach(var i in shown) {
    sum+=TextUtil.RawOffset(text,i.Start)+TextUtil.RawOffset(text,i.End);
}
if(args.Contains("profile")) Console.Error.WriteLine($"setup {setup.TotalMilliseconds:F1} ms; offset mapping {clock.Elapsed.TotalMilliseconds:F1} ms");
Console.WriteLine($"{issues.Count} issues, {shown.Length} paint ranges, {signature:x8}, offset sum {sum}");
