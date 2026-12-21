using System.Security.Cryptography;
using System.Text;
using JustTypeIt;

public class UpdateFeedTests
{
    [Theory]
    [InlineData(168)]
    [InlineData(6)]
    public void DeadlineSurvivesRestartAndClockRollback(int hours)
    {
        var now = DateTimeOffset.FromUnixTimeSeconds(2_000_000_000);
        var interval = TimeSpan.FromHours(hours);
        long deadline = now.Add(interval).ToUnixTimeSeconds();
        Assert.True(UpdateFeed.IsDue(0, now, interval));
        Assert.False(UpdateFeed.IsDue(deadline, now, interval));
        Assert.False(UpdateFeed.IsDue(deadline, now.Add(interval).AddSeconds(-1), interval));
        Assert.True(UpdateFeed.IsDue(deadline, now.Add(interval), interval));
        Assert.True(UpdateFeed.IsDue(deadline, now.AddDays(-30), interval));
    }

    [Fact]
    public void OnlyPublisherSignedNewerExactPackageIsAccepted()
    {
        using var key = RSA.Create(3072);
        using var other = RSA.Create(3072);
        byte[] package = [42, 43];
        var hash = Convert.ToHexString(SHA256.HashData(package));
        var manifest = Encoding.ASCII.GetBytes($"JustTypeIt-win-x64-setup\n2.0.0\n2\n{hash}\n");
        var signature = key.SignData(manifest, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
        var pin = Convert.ToBase64String(key.ExportSubjectPublicKeyInfo());
        var release = UpdateFeed.Read(manifest, signature, pin);
        Assert.True(release.IsNewerThan(new Version(1, 9, 0, 0)));
        Assert.False(release.IsNewerThan(new Version(2, 0, 0, 0)));
        Assert.False(release.IsNewerThan(new Version(2, 1, 0, 0)));
        Assert.True(release.Matches(new MemoryStream(package)));
        Assert.False(release.Matches(new MemoryStream([42, 44])));
        Assert.False(release.Matches(new MemoryStream([42])));
        Assert.ThrowsAny<Exception>(() => UpdateFeed.Read(manifest, signature, ""));
        Assert.ThrowsAny<Exception>(() => UpdateFeed.Read(manifest, signature, Convert.ToBase64String(other.ExportSubjectPublicKeyInfo())));
        manifest[0] ^= 1;
        Assert.ThrowsAny<Exception>(() => UpdateFeed.Read(manifest, signature, pin));
    }

    [Theory]
    [InlineData("JustTypeIt-win-x64-portable", "2.0.0", "42")]
    [InlineData("JustTypeIt-win-x64-setup", "02.0.0", "42")]
    [InlineData("JustTypeIt-win-x64-setup", "../other", "42")]
    [InlineData("JustTypeIt-win-x64-setup", "2.0.0", "268435457")]
    public void EvenSignedMalformedOrWrongChannelFeedIsRejected(string channel, string version, string size)
    {
        using var key = RSA.Create(3072);
        var bytes = Encoding.ASCII.GetBytes($"{channel}\n{version}\n{size}\n{new string('0',64)}\n");
        var signature = key.SignData(bytes, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
        Assert.Throws<InvalidDataException>(() => UpdateFeed.Read(bytes, signature, Convert.ToBase64String(key.ExportSubjectPublicKeyInfo())));
    }
}
