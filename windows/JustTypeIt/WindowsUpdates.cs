using System.Diagnostics;
using System.Reflection;
using System.Security.Principal;
using Microsoft.Win32;

namespace JustTypeIt;

// Stage while the tray runs; only install before opening the editor on a later launch.
internal static class WindowsUpdates
{
    const string Settings = @"HKEY_CURRENT_USER\Software\JustTypeIt\Updates";
    const string Uninstall = @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{6F8B2C4E-3D7A-4E21-9B5C-1A2D3E4F5A6B}_is1";
    const string Root = "https://github.com/stefanoromang/just-type-it/releases/";
    const string Manifest = "windows-update.txt";
    static readonly string PublicKey = typeof(WindowsUpdates).Assembly.GetCustomAttributes<AssemblyMetadataAttribute>()
        .FirstOrDefault(a => a.Key == "WindowsUpdatePublicKey")?.Value ?? "";
    static readonly Version Current = typeof(WindowsUpdates).Assembly.GetName().Version!;
    static readonly TimeSpan Week = TimeSpan.FromDays(7), Retry = TimeSpan.FromHours(6);
    static readonly HttpClient Web = new() { Timeout = TimeSpan.FromMinutes(4) };
    static string Cache => Path.Combine(Store.Dir, "updates");
    static string Package => Path.Combine(Cache, "setup.exe");

    internal static bool Supported()
    {
        try
        {
            if (PublicKey.Length == 0) return false;
            using var identity = WindowsIdentity.GetCurrent();
            if (new WindowsPrincipal(identity).IsInRole(WindowsBuiltInRole.Administrator)) return false;
            using var hive = RegistryKey.OpenBaseKey(RegistryHive.CurrentUser, RegistryView.Registry64);
            using var install = hive.OpenSubKey(Uninstall);
            return install?.GetValue("InstallLocation") is string path &&
                Path.GetFullPath(Path.Combine(path, "JustTypeIt.exe")).Equals(Environment.ProcessPath, StringComparison.OrdinalIgnoreCase);
        }
        catch { return false; }
    }

    internal static bool Enabled
    {
        get { try { return Registry.GetValue(Settings, "Disabled", 0) is null or 0; } catch { return false; } }
        set => Registry.SetValue(Settings, "Disabled", value ? 0 : 1, RegistryValueKind.DWord);
    }

    static bool Due(string name, TimeSpan interval) => UpdateFeed.IsDue(
        Registry.GetValue(Settings, name, 0L) as long? ?? 0, DateTimeOffset.UtcNow, interval);
    static void Defer(string name, TimeSpan delay) => Registry.SetValue(Settings, name,
        DateTimeOffset.UtcNow.Add(delay).ToUnixTimeSeconds(), RegistryValueKind.QWord);

    internal static async Task Check(CancellationToken token)
    {
        if (!Supported() || !Enabled || !Due("CheckAfter", Week)) return;
        Defer("CheckAfter", Retry); // Persist the retry before making any network request.
        Directory.CreateDirectory(Cache);
        var part = Package + ".part";
        try
        {
            var bytes = await Small(Root + "latest/download/" + Manifest, 512, token);
            var sig = await Small(Root + "latest/download/" + Manifest + ".sig", 1024, token);
            var release = UpdateFeed.Read(bytes, sig, PublicKey);
            if (release.IsNewerThan(Current))
            {
                using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
                timeout.CancelAfter(TimeSpan.FromMinutes(10));
                var url = $"{Root}download/v{release.Version}/JustTypeIt-Setup-{release.Version}.exe";
                using var stream = await Web.GetStreamAsync(url, timeout.Token);
                using (var output = new FileStream(part, FileMode.Create, FileAccess.ReadWrite, FileShare.None))
                {
                    var buffer = new byte[81920]; int n;
                    while ((n = await stream.ReadAsync(buffer, timeout.Token)) > 0)
                    {
                        if (output.Position + n > release.Length) throw new InvalidDataException("Oversized update");
                        await output.WriteAsync(buffer.AsMemory(0, n), timeout.Token);
                    }
                    output.Position = 0;
                    if (!release.Matches(output)) throw new InvalidDataException("Setup hash or length mismatch");
                }
                if (!Enabled || token.IsCancellationRequested) return;
                File.Move(part, Package, true);
                await File.WriteAllBytesAsync(Path.Combine(Cache, Manifest), bytes, token);
                await File.WriteAllBytesAsync(Path.Combine(Cache, Manifest + ".sig"), sig, token);
            }
            Defer("CheckAfter", Week);
        }
        finally { File.Delete(part); }
    }

    static async Task<byte[]> Small(string url, int max, CancellationToken token)
    {
        using var request = new HttpRequestMessage(HttpMethod.Get, url);
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
        timeout.CancelAfter(TimeSpan.FromSeconds(45));
        using var response = await Web.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, timeout.Token);
        response.EnsureSuccessStatusCode();
        using var stream = await response.Content.ReadAsStreamAsync(timeout.Token);
        byte[] bytes = new byte[max + 1];
        int count = await stream.ReadAtLeastAsync(bytes, bytes.Length, false, timeout.Token);
        if (count > max) throw new InvalidDataException("Oversized update metadata");
        return bytes[..count];
    }

    internal static bool ApplyBeforeStartup(bool background)
    {
        try
        {
            if (!Supported() || !Enabled || !File.Exists(Package) || !Due("InstallAfter", Retry)) return false;
            var release = UpdateFeed.Read(File.ReadAllBytes(Path.Combine(Cache, Manifest)),
                File.ReadAllBytes(Path.Combine(Cache, Manifest + ".sig")), PublicKey);
            if (!release.IsNewerThan(Current)) { File.Delete(Package); return false; }
            using var locked = new FileStream(Package, FileMode.Open, FileAccess.Read, FileShare.Read);
            if (!release.Matches(locked)) throw new InvalidDataException("Cached installer failed verification");
            Defer("InstallAfter", Retry); // A failed installer must not prevent normal startup indefinitely.
            var setup = new ProcessStartInfo(Package) { UseShellExecute = false, WorkingDirectory = Cache };
            foreach (var arg in new[]{ "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-", "/NOCLOSEAPPLICATIONS",
                "/NORESTARTAPPLICATIONS", "/CURRENTUSER", "/JTIUPDATE=1", background ? "/JTIBACKGROUND=1" : "/JTIBACKGROUND=0",
                "/DIR=" + Path.TrimEndingDirectorySeparator(AppContext.BaseDirectory) }) setup.ArgumentList.Add(arg);
            return Process.Start(setup) is not null;
        }
        catch (Exception e) { Trace.TraceWarning("Windows update deferred: {0}", e.Message); return false; }
    }
}
