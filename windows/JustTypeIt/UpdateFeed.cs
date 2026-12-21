using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace JustTypeIt;

// The detached signature covers the package type, canonical version, length and SHA-256.
internal sealed record UpdateFeed(Version Version, int Length, byte[] Digest)
{
    internal const int PackageLimit = 256 * 1024 * 1024;
    internal static UpdateFeed Read(byte[] bytes, byte[] signature, string publicKey)
    {
        using var rsa = RSA.Create();
        var key = Convert.FromBase64String(publicKey);
        rsa.ImportSubjectPublicKeyInfo(key, out int read);
        if (read != key.Length || rsa.KeySize < 3072 || bytes.Length > 512 ||
            !rsa.VerifyData(bytes, signature, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1))
            throw new InvalidDataException("Untrusted Windows update manifest");
        var m = Regex.Match(Encoding.ASCII.GetString(bytes), @"\AJustTypeIt-win-x64-setup\n([0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5})\n([1-9][0-9]{0,8})\n([A-Fa-f0-9]{64})\n\z");
        if (!m.Success || !System.Version.TryParse(m.Groups[1].Value, out var version) ||
            version.ToString(3) != m.Groups[1].Value || !int.TryParse(m.Groups[2].Value, out var size) || size > PackageLimit)
            throw new InvalidDataException("Invalid Windows update manifest");
        return new(version, size, Convert.FromHexString(m.Groups[3].Value));
    }

    internal bool IsNewerThan(Version current) => Version > new Version(current.Major, current.Minor, current.Build);
    internal bool Matches(Stream file) => file.Length == Length && Digest.SequenceEqual(SHA256.HashData(file));

    internal static bool IsDue(long next, DateTimeOffset now, TimeSpan interval) =>
        next <= now.ToUnixTimeSeconds() || next > now.Add(interval).ToUnixTimeSeconds();
}
