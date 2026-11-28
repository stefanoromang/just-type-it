// Just Type It for Windows – created by Stefano Roman Gunness · MIT License

using JustTypeIt;
using Xunit.Abstractions;

public class RewriterTests
{
    readonly ITestOutputHelper log;
    public RewriterTests(ITestOutputHelper log) => this.log = log;

    const string Messy = "hey so i think maybe we should move the meeting to thursday because alot of people cant make it on tuesday, let me know what u think";

    [Fact]
    public void SevenActionsCanBeCustomizedAndRecovered()
    {
        Assert.Equal(7, RewriteModes.Primary.Length);
        Assert.Equal(7, RewriteModes.Primary.Distinct().Count());
        Assert.Contains(RewriteMode.Spanish, RewriteModes.Primary);
        Assert.Contains(RewriteMode.English, RewriteModes.Primary);
        var actions = RewriteModes.Normalize(new[] { RewriteMode.Casual, (RewriteMode)999 });
        Assert.Equal(7, actions.Length);
        Assert.Equal(RewriteMode.Casual, actions[0]);
        Assert.DoesNotContain((RewriteMode)999, actions);
    }

    [Theory]
    [InlineData(RewriteMode.Spanish, "Spanish")]
    [InlineData(RewriteMode.English, "English")]
    public void TranslationDoesNotUseTheEnglishOnlyFallback(RewriteMode mode, string target)
    {
        Assert.Contains("ONLY in " + target, mode.LanguageInstruction());
        Assert.Null(Rewriter.Offline(Messy, mode));
        Assert.False(mode.WorksOffline());
    }

    [Fact]
    public void StaleOrInvalidFixesNeverAlterText()
    {
        var fixes = new[]
        {
            new Issue { Start = -1, Length = 3, Original = "Old", Replacements = new() { "bad" } },
            new Issue { Start = 0, Length = 3, Original = "Old", Replacements = new() { "bad" } },
            new Issue { Start = 500, Length = 3, Original = "Old", Replacements = new() { "bad" } },
        };
        Assert.Equal("New text", Rewriter.ApplyIssues("New text", fixes));
    }

    [Fact]
    public async Task EmptyOversizedAndCancelledRequestsReturnNothing()
    {
        Assert.Empty(await Rewriter.Versions("", RewriteMode.Spanish));
        Assert.Empty(await Rewriter.Versions(new string('x', 6001), RewriteMode.Spanish));
        Assert.Empty(await Rewriter.Versions(Messy, RewriteMode.Spanish, cancellationToken: new CancellationToken(true)));
        Assert.Empty(await Rewriter.Proofread(new string('x', 6001), new CheckOptions()));
        Assert.Empty(await Rewriter.Proofread(Messy, new CheckOptions(), new CancellationToken(true)));
    }

    [Fact]
    public void SpanishNeverGetsEnglishSlangSubstitutions()
    {
        Assert.Null(Rewriter.Offline("El cliente indicó que no puede asistir a la reunión.", RewriteMode.Professional));
    }

    [Theory]
    [InlineData("Order 729: 24 boxes", "Pedido 729: 24 cajas", true)]
    [InlineData("Order 729: 24 boxes", "Pedido 729: 25 cajas", false)]
    [InlineData("Email sam@example.com", "Escribe a sam@wrong.com", false)]
    [InlineData("See https://example.com/729", "Ver https://example.com/729", true)]
    public void TranslationsProtectDetails(string source, string output, bool safe) =>
        Assert.Equal(safe, Rewriter.TranslationPreservesDetails(source, output));

    [Theory]
    [InlineData(RewriteMode.Spanish, "Please send order A729 for 24 boxes.", "Por favor, envía el pedido A729 de 24 cajas.", "Spanish")]
    [InlineData(RewriteMode.English, "Por favor, envía el pedido A729 de 24 cajas.", "Please send order A729 for 24 boxes.", "English")]
    [InlineData(RewriteMode.GrammarOnly, "The team have sent order A729 yesterday.", "The team sent order A729 yesterday.", "English")]
    [InlineData(RewriteMode.Empathetic, "The delivery is late.", "I understand the delivery delay is frustrating.", "English")]
    [InlineData(RewriteMode.Direct, "Could you perhaps send the invoice?", "Please send the invoice.", "English")]
    [InlineData(RewriteMode.Subject, "Please review the budget.", "Budget review\nIgnored extra line", "English")]
    [InlineData(RewriteMode.Actions, "Ana must send the invoice.", "- Ana: send the invoice.", "English")]
    [InlineData(RewriteMode.FollowUp, "We discussed the quote last week.", "Following up on the quote we discussed last week.", "English")]
    [InlineData(RewriteMode.Decline, "Would you join the meeting?", "Thank you, but I will have to decline.", "English")]
    [InlineData(RewriteMode.Executive, "The supplier approved the discount.", "The discount has supplier approval.", "English")]
    [InlineData(RewriteMode.Agenda, "Review stock and delivery delays.", "- Review stock\n- Discuss delivery delays", "English")]
    [InlineData(RewriteMode.Direct, "Please send order A729.", "Send order B729.", "Reject")]
    [InlineData(RewriteMode.Welcome, "Welcome Ana to the team.", "Welcome to the team, Ana!", "English")]
    [InlineData(RewriteMode.Thanks, "Thank Marco for reviewing the contract.", "Thank you, Marco, for reviewing the contract.", "English")]
    [InlineData(RewriteMode.Support, "The delivery is late.", "Please share the tracking information for the late delivery.", "English")]
    [InlineData(RewriteMode.Explain, "Why is she goes correct?", "She goes uses the present-tense third-person singular.", "English")]
    [InlineData(RewriteMode.Social, "Our inventory guide helps restaurants.", "Help your restaurant plan with our inventory guide.", "English")]
    [InlineData(RewriteMode.Bilingual, "Order A729: 24", "English:\nOrder A729: 24\nEspañol:\nPedido A729: 24", "Bilingual")]
    public async Task TranslationFlowsThroughLocalAI(RewriteMode mode, string source, string translated, string language)
    {
        var portProbe = new System.Net.Sockets.TcpListener(System.Net.IPAddress.Loopback, 0);
        portProbe.Start();
        var port = ((System.Net.IPEndPoint)portProbe.LocalEndpoint).Port;
        portProbe.Stop();
        using var server = new System.Net.HttpListener();
        var url = $"http://127.0.0.1:{port}/";
        server.Prefixes.Add(url); server.Start();
        var previous = Rewriter.OllamaUrl;
        Rewriter.OllamaUrl = url.TrimEnd('/');
        string request = "";
        using var stop = new CancellationTokenSource();
        var serve = Task.Run(async () =>
        {
            try
            {
                while (!stop.IsCancellationRequested)
                {
                    var context = await server.GetContextAsync().WaitAsync(stop.Token);
                    var payload = "";
                    if (context.Request.Url!.AbsolutePath == "/api/tags") payload = "{\"models\":[{\"name\":\"qwen2.5:test\"}]}";
                    else if (context.Request.Url.AbsolutePath == "/api/show") payload = "{\"model_info\":{\"general.architecture\":\"qwen2\"}}";
                    else
                    {
                        using var reader = new StreamReader(context.Request.InputStream);
                        request = await reader.ReadToEndAsync();
                        payload = System.Text.Json.JsonSerializer.Serialize(new { message = new { content = translated } });
                    }
                    var bytes = System.Text.Encoding.UTF8.GetBytes(payload);
                    context.Response.ContentType = "application/json";
                    await context.Response.OutputStream.WriteAsync(bytes);
                    context.Response.Close();
                }
            }
            catch (OperationCanceledException) when (stop.IsCancellationRequested) { }
        });
        try
        {
            var versions = mode == RewriteMode.GrammarOnly
                ? (await Rewriter.Proofread(source, new CheckOptions())).Select(i => i.Replacements[0]).ToList()
                : await Rewriter.Versions(source, mode, count: 1, options: new CheckOptions { PreserveDetails = language == "Reject" });
            if (language == "Reject") Assert.Empty(versions);
            else Assert.Equal(mode == RewriteMode.Subject ? translated.Split('\n')[0] : translated, Assert.Single(versions));
            using var parsed = System.Text.Json.JsonDocument.Parse(request);
            var instruction = parsed.RootElement.GetProperty("messages")[0].GetProperty("content").GetString()!;
            if (mode == RewriteMode.GrammarOnly)
            {
                Assert.Contains("Proofread this English sentence", instruction);
                Assert.Contains("Never translate", instruction);
            }
            else if (mode.IsTranslation())
            {
                Assert.Contains("ONLY in " + language, instruction);
                Assert.DoesNotContain("never translate", instruction);
            }
            else if (mode == RewriteMode.Bilingual) { Assert.Contains("English:", instruction); Assert.Contains("Español:", instruction); Assert.DoesNotContain("Keep the original language", instruction); }
            else { Assert.Contains(mode.Instruction(), instruction); Assert.Contains("original language", instruction); }
        }
        finally { Rewriter.OllamaUrl = previous; stop.Cancel(); await serve; server.Stop(); }
    }

    [Theory]
    [InlineData("[{\"name\":\"gemma4:cloud\"}]", "{}", null)]
    [InlineData("[{\"name\":\"llama3.2:CLOUD\"}]", "{}", null)]
    [InlineData("[{\"name\":\"gemma3:4b-cloud\"}]", "{}", null)]
    [InlineData("[{\"name\":\"local-alias\",\"remote_host\":\"https://ollama.com\"}]", "{}", null)]
    [InlineData("[{\"name\":\"local-alias\",\"remote_model\":\"gemma4\"}]", "{}", null)]
    [InlineData("[{\"name\":\"local-alias\",\"remote_host\":false}]", "{}", null)]
    [InlineData("[{\"name\":\"local-alias\",\"model\":\"gemma4:cloud\"}]", "{}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{\"remote_host\":\"https://ollama.com\",\"model_info\":{\"general.architecture\":\"qwen2\"}}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{\"remote_model\":\"gemma4\",\"model_info\":{\"general.architecture\":\"qwen2\"}}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{\"name\":\"gemma4:cloud\",\"model_info\":{\"general.architecture\":\"qwen2\"}}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "[]", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{\"model_info\":{}}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "{\"model_info\":[]}", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "invalid json", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "unavailable", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "redirect", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "tags-redirect", null)]
    [InlineData("[{\"name\":\"qwen2.5:test\"}]", "chat-redirect", null)]
    [InlineData("[]", "{}", null)]
    [InlineData("[{\"name\":\" \"}]", "{}", null)]
    [InlineData("[{\"name\":\"llama3.2:cloud\"},{\"name\":\"local-alias\"}]", "{\"model_info\":{\"general.architecture\":\"llama\"}}", "local-alias")]
    [InlineData("[{\"name\":\"llama3.2:latest\",\"remote_host\":\"https://ollama.com\"},{\"name\":\"qwen2.5:test\"}]", "{\"model_info\":{\"general.architecture\":\"qwen2\"}}", "qwen2.5:test")]
    [InlineData("[{\"name\":\"qwen2.5:test\",\"remote_host\":null,\"remote_model\":\"\"}]", "{\"remote_host\":\"\",\"model_info\":{\"general.architecture\":\"qwen2\"}}", "qwen2.5:test")]
    public async Task OnlyVerifiedLocalModelsReceiveWriting(string models, string metadata, string? expectedModel)
    {
        var probe = new System.Net.Sockets.TcpListener(System.Net.IPAddress.Loopback, 0);
        probe.Start();
        var port = ((System.Net.IPEndPoint)probe.LocalEndpoint).Port;
        probe.Stop();
        using var server = new System.Net.HttpListener();
        var url = $"http://127.0.0.1:{port}";
        server.Prefixes.Add(url + "/"); server.Start();
        using var stop = new CancellationTokenSource();
        var previous = Rewriter.OllamaUrl;
        Rewriter.OllamaUrl = url;
        var requests = new List<(string path, string body)>();
        int shows = 0;
        var serve = Task.Run(async () =>
        {
            try
            {
                while (!stop.IsCancellationRequested)
                {
                    var context = await server.GetContextAsync().WaitAsync(stop.Token);
                    var path = context.Request.Url!.AbsolutePath;
                    using var reader = new StreamReader(context.Request.InputStream);
                    requests.Add((path, await reader.ReadToEndAsync()));
                    if ((path == "/api/show" && metadata == "redirect") || (path == "/api/tags" && metadata == "tags-redirect")
                        || (path == "/api/chat" && metadata == "chat-redirect"))
                    {
                        context.Response.StatusCode = 307;
                        context.Response.RedirectLocation = url + "/forwarded";
                    }
                    else if (path == "/api/show" && metadata == "unavailable") context.Response.StatusCode = 503;
                    else
                    {
                        var payload = path switch {
                            "/api/tags" => "{\"models\":" + models + "}",
                            "/api/show" => ++shows == 1 ? (metadata == "chat-redirect" ? "{\"model_info\":{\"general.architecture\":\"qwen2\"}}" : metadata)
                                : "{\"remote_host\":\"https://ollama.com\",\"model_info\":{\"general.architecture\":\"llama\"}}",
                            _ => "{\"message\":{\"content\":\"Por favor revisa el mensaje.\"}}",
                        };
                        context.Response.ContentType = "application/json";
                        await context.Response.OutputStream.WriteAsync(System.Text.Encoding.UTF8.GetBytes(payload));
                    }
                    context.Response.Close();
                }
            }
            catch (OperationCanceledException) when (stop.IsCancellationRequested) { }
        });
        try
        {
            var result = await Rewriter.Versions("Please review this confidential message.", RewriteMode.Spanish, count: 1);
            if (expectedModel == null) Assert.Empty(result);
            else Assert.Equal("Por favor revisa el mensaje.", Assert.Single(result));
            // The same tag is remote on the next request: neither rewrites nor proofreading may use stale trust.
            Assert.Empty(await Rewriter.Versions("Please review this confidential message.", RewriteMode.Spanish, count: 1));
            Assert.Empty(await Rewriter.Proofread("Please review this confidential message.", new CheckOptions()));
            Assert.NotEmpty(await Rewriter.Versions(Messy, RewriteMode.GrammarOnly, count: 1));
        }
        finally { Rewriter.OllamaUrl = previous; stop.Cancel(); await serve; server.Stop(); }
        Assert.DoesNotContain(requests, r => r.path == "/forwarded");
        Assert.All(requests.Where(r => r.path != "/api/chat"), r => Assert.DoesNotContain("confidential", r.body));
        var chats = requests.Where(r => r.path == "/api/chat").ToList();
        if (expectedModel == null && metadata != "chat-redirect") Assert.Empty(chats);
        else
        {
            using var sent = System.Text.Json.JsonDocument.Parse(Assert.Single(chats).body);
            Assert.Equal(expectedModel ?? "qwen2.5:test", sent.RootElement.GetProperty("model").GetString());
        }
    }

    [Theory]
    [InlineData("https://ollama.com")]
    [InlineData("http://192.0.2.1:11434")]
    [InlineData("http://localhost.example.com:11434")]
    [InlineData("http://user:password@localhost:11434")]
    [InlineData("file:///localhost")]
    [InlineData("not a URL")]
    public async Task RemoteOrInvalidEndpointsNeverReceiveWriting(string url)
    {
        var previous = Rewriter.OllamaUrl;
        Rewriter.OllamaUrl = url;
        try
        {
            Assert.Null(await Rewriter.AvailableModel());
            Assert.Empty(await Rewriter.Versions("Please review this confidential message.", RewriteMode.Spanish, count: 1));
            Assert.Empty(await Rewriter.Proofread("Please review this confidential message.", new CheckOptions()));
        }
        finally { Rewriter.OllamaUrl = previous; }
    }

    string Run(RewriteMode m)
    {
        var r = Rewriter.Offline(Messy, m);
        log.WriteLine($"{m.Label()}: {r}");
        Assert.NotNull(r);
        return r!;
    }

    [Fact]
    public void GrammarOnlyFixesMistakesAndKeepsWords()
    {
        var r = Run(RewriteMode.GrammarOnly);
        Assert.Contains("a lot", r);
        Assert.Contains("can't", r);
        Assert.StartsWith("Hey so I think", r);
        Assert.Contains("Thursday", r);
    }

    [Fact]
    public void ConfidentRemovesHedging()
    {
        var r = Run(RewriteMode.Confident);
        Assert.DoesNotContain("I think maybe", r);
        Assert.Contains("a lot", r);
    }

    [Fact]
    public void ProfessionalRemovesSlang()
    {
        var r = Run(RewriteMode.Professional);
        Assert.StartsWith("Hello", r);
        Assert.DoesNotContain(" u ", " " + r + " ");
        Assert.Contains("you think", r);
        Assert.DoesNotContain("I think maybe", r);
    }

    [Fact]
    public void FormalExpandsContractions()
    {
        var r = Rewriter.Offline("I can't come and it's late, thanks.", RewriteMode.Formal)!;
        log.WriteLine(r);
        Assert.Contains("cannot", r);
        Assert.Contains("it is", r);
        Assert.Contains("thank you", r);
    }

    [Fact]
    public void CasualContracts()
    {
        var r = Rewriter.Offline("Dear Sam, I am not able to attend. I will send the notes. Kind regards", RewriteMode.Casual)!;
        log.WriteLine(r);
        Assert.StartsWith("Hi", r);
        Assert.Contains("I'm", r);
        Assert.Contains("I'll", r);
    }

    [Fact]
    public void ShorterRemovesWordiness()
    {
        var r = Rewriter.Offline("In order to make a decision, we really need to look at the end result very carefully.", RewriteMode.Shorter)!;
        log.WriteLine(r);
        Assert.True(r.Length < 80);
        Assert.Contains("decide", r);
    }

    [Fact]
    public void CleanTextNeedsNoGrammarRewrite() =>
        Assert.Null(Rewriter.Offline("Thanks for the update. I will send the report on Friday.", RewriteMode.GrammarOnly));

    [Fact]
    public async Task WithoutAIEveryOfflineModeStillReturnsAVersion()
    {
        var previous = Rewriter.OllamaUrl;
        Rewriter.OllamaUrl = "http://127.0.0.1:9"; // nothing listens here
        try
        {
            foreach (var m in Enum.GetValues<RewriteMode>().Where(m => m.WorksOffline()))
            {
                var v = await Rewriter.Versions(Messy, m);
                log.WriteLine($"{m.Label()}: {v.FirstOrDefault()}");
                Assert.NotEmpty(v);
            }
            Assert.Empty(await Rewriter.Versions(Messy, RewriteMode.Enthusiastic)); // needs AI
        }
        finally { Rewriter.OllamaUrl = previous; }
    }
}
