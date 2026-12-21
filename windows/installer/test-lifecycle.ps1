# Run from the repository root, only on ephemeral GitHub-hosted Windows runners.
param([switch]$Worker)
$ErrorActionPreference = 'Stop'

function Log-Phase($message) {
    [IO.File]::AppendAllText("$PSScriptRoot\logs\progress.txt", "$([datetime]::UtcNow.ToString('o')) $message`r`n")
}

function Wait-For($description, [scriptblock]$check, $seconds = 60) {
    Log-Phase "Waiting up to ${seconds}s: $description"
    $end = [datetime]::UtcNow.AddSeconds($seconds)
    do {
        $result = & $check
        if ($result) { return $result }
        Start-Sleep -Milliseconds 250
    } while ([datetime]::UtcNow -lt $end)
    throw "Timed out: $description"
}

function Run-UserTest {
    # The child has its own logon, loaded profile and HKCU. Never use the runner's draft.
    $account = Split-Path -Leaf $PSScriptRoot
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if ($account -notmatch '^JtiCI[a-f0-9]{12}$' -or $identity.Name -ne "$env:COMPUTERNAME\$account" -or
        $PSScriptRoot -ne (Join-Path $env:ProgramData $account) -or
        ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Expected the dedicated unprivileged CI worker'
    }
    $config = Get-Content "$PSScriptRoot\fixture.json" -Raw | ConvertFrom-Json
    $profilePath = [Environment]::ExpandEnvironmentVariables((Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$($identity.User.Value)").ProfileImagePath)
    $local = [Environment]::GetFolderPath('LocalApplicationData')
    if (!$local -or $local -ne (Join-Path $profilePath 'AppData\Local')) { throw 'Worker did not load its dedicated local profile' }
    $store = Join-Path $local 'JustTypeIt'
    $install = Join-Path $local 'Programs\Just Type It CI'
    $settings = 'HKCU:\Software\JustTypeIt\Updates'
    $uninstall = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6F8B2C4E-3D7A-4E21-9B5C-1A2D3E4F5A6B}_is1'
    foreach ($path in $store, $install, $settings, $uninstall) {
        if (Test-Path -LiteralPath $path) { throw "Refusing pre-existing user state: $path" }
    }
    $exe = "$install\JustTypeIt.exe"
    $version = { (Get-ItemProperty -LiteralPath $uninstall -ErrorAction SilentlyContinue).DisplayVersion }
    Log-Phase "Installing baseline $($config.old) as standard user; 180s deadline"
    $baseline = Start-Process "$PSScriptRoot\JustTypeIt-Setup-$($config.old).exe" -ArgumentList "/CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /TASKS=startup /DIR=`"$install`" /LOG=`"$PSScriptRoot\logs\baseline.log`"" -PassThru
    if (!$baseline.WaitForExit(180000) -or $baseline.ExitCode -ne 0 -or (& $version) -ne $config.old) { throw 'Initial per-user Setup failed' }
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $startup = (Get-ItemProperty $runKey).JustTypeIt
    if ($startup -ne "`"$exe`" --background") { throw 'Initial startup registration missing' }
    $cache = New-Item -ItemType Directory -Path "$store\updates" -Force
    $draft = "Synthetic CI draft - $account"
    [IO.File]::WriteAllText("$store\draft.txt", $draft)
    [IO.File]::WriteAllText("$store\prefs.json", '{"AIEverywhere":false,"CheckEverywhere":false,"WordTarget":321,"Onboarded":true}')
    New-Item $settings -Force | Out-Null
    # Keep remote checks out of this offline staged-update test; deadline must be within one week.
    New-ItemProperty $settings CheckAfter -Value ([DateTimeOffset]::UtcNow.AddDays(1).ToUnixTimeSeconds()) -PropertyType QWord | Out-Null
    $target = "$PSScriptRoot\JustTypeIt-Setup-$($config.new).exe"
    $staged = "$cache\setup.exe"
    Copy-Item $target $staged
    Copy-Item "$PSScriptRoot\windows-update.txt*" $cache.FullName

    # WinForms intentionally hides the editor on WM_CLOSE. Its HWND can remain valid in the tray.
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class LifecycleEditor {
    [DllImport("user32", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
    [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32")] public static extern bool PostMessageW(IntPtr hwnd, uint msg, IntPtr wParam, IntPtr lParam);
    public static IntPtr Visible(int pid) {
        IntPtr h = IntPtr.Zero;
        while ((h = FindWindowEx(IntPtr.Zero, h, null, "Just Type It")) != IntPtr.Zero) {
            GetWindowThreadProcessId(h, out uint owner);
            if (owner == pid && IsWindowVisible(h)) return h;
        }
        return IntPtr.Zero;
    }
}
'@
    function Editor-Handle($app) {
        if ($app.HasExited) { throw "App PID $($app.Id) exited before showing the editor ($($app.ExitCode))" }
        $handle = [LifecycleEditor]::Visible($app.Id)
        if ($handle -ne [IntPtr]::Zero) { $handle }
    }
    function Close-Editor($app, $handle) {
        if (![LifecycleEditor]::PostMessageW($handle, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)) { throw 'WM_CLOSE failed' }
        Wait-For 'editor hidden on close' { ![LifecycleEditor]::IsWindowVisible($handle) } 20 | Out-Null
        if ($app.HasExited) { throw 'Closing the editor unexpectedly exited the tray' }
    }
    function Stop-TestTray($app) {
        $app.Kill(); if (!$app.WaitForExit(10000)) { throw 'Test tray did not exit' }
    }
    function Check-OldEditor($reason) {
        $app = Start-Process $exe -PassThru
        $handle = Wait-For "$reason must continue to the old editor (PID $($app.Id))" { Editor-Handle $app }
        if ((& $version) -ne $config.old -or (Get-ItemProperty $settings).InstallAfter -or !(Test-Path $staged)) { throw "${reason}: unexpected Setup handoff" }
        Close-Editor $app $handle
        # Close hides the form by design. Stop only this disposable tray PID after the close/save.
        Stop-TestTray $app
        Log-Phase "PASS: $reason blocked the staged Setup"
    }
    New-ItemProperty $settings Disabled -Value 1 -PropertyType DWord | Out-Null
    Check-OldEditor 'Opt-out'
    Set-ItemProperty $settings Disabled 0
    $stream = [IO.File]::Open($staged, 'Open', 'ReadWrite', 'None')
    try {
        $stream.Position = $stream.Length - 1; $oldByte = $stream.ReadByte()
        $stream.Position--; $stream.WriteByte($oldByte -bxor 1)
    } finally { $stream.Dispose() }
    Check-OldEditor 'Changed same-length Setup'
    Copy-Item $target $staged -Force
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    if ($config.mode -eq 'background') { $start.ArgumentList.Add('--background') }
    Log-Phase "Launching valid update in $($config.mode) mode; 30s handoff deadline"
    $handoff = [Diagnostics.Process]::Start($start)
    if (!$handoff.WaitForExit(30000) -or $handoff.ExitCode -ne 0) { throw 'Old app did not hand off to Setup' }
    $app = Wait-For 'new version registered and relaunched' {
        if ((& $version) -eq $config.new) {
            Get-Process JustTypeIt -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Select-Object -First 1
        }
    } 180
    Wait-For 'tray initialization' {
        try { $event = [Threading.EventWaitHandle]::OpenExisting('JustTypeIt.ShowWindow'); $event.Dispose(); $true } catch { $false }
    } | Out-Null
    $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($app.Id)").CommandLine
    if ($cmd -notmatch '(?:^|\s)--after-update(?:\s|$)' -or (($cmd -match '(?:^|\s)--background(?:\s|$)') -ne ($config.mode -eq 'background'))) { throw "Wrong relaunch mode: $cmd" }
    if ($config.mode -eq 'background') {
        if (Editor-Handle $app) { throw 'Editor opened in tray mode' }
        $show = [Threading.EventWaitHandle]::OpenExisting('JustTypeIt.ShowWindow'); try { [void]$show.Set() } finally { $show.Dispose() }
    }
    $handle = Wait-For 'updated editor opens' { Editor-Handle $app }
    Close-Editor $app $handle
    if ((Get-FileHash "$install\JustTypeIt.dll").Hash -ne $config.dllHash -or
        [IO.File]::ReadAllText("$store\draft.txt") -cne $draft -or
        (Get-Content "$store\prefs.json" -Raw | ConvertFrom-Json).WordTarget -ne 321 -or
        (Get-ItemProperty $runKey).JustTypeIt -ne $startup) { throw 'Installed assembly, draft, preferences or startup registration mismatch' }
    Stop-TestTray $app
    Log-Phase 'PASS: release DLL, relaunch mode, saved draft, preferences and startup registration'
}

if ($Worker) {
    try { Log-Phase "Worker started PID $PID"; Run-UserTest; exit 0 }
    catch { Log-Phase "FAIL: $($_.Exception.Message) at $($_.ScriptStackTrace)"; exit 1 }
}
if (!$IsWindows -or $env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or
    $env:JTI_DISPOSABLE_CI -ne 'github-hosted' -or $env:JTI_TEST_MODE -notin 'foreground','background') { throw 'Disposable hosted CI only' }

$account = 'JtiCI' + [guid]::NewGuid().ToString('N').Substring(0,12)
$root = New-Item -ItemType Directory (Join-Path $env:ProgramData $account)
$temp = New-Item -ItemType Directory (Join-Path $env:RUNNER_TEMP $account)
$new = [version](([xml](Get-Content windows/JustTypeIt/JustTypeIt.csproj -Raw)).Project.PropertyGroup.Version)
# Only N is synthetic. N+1 is the unmodified distribution Setup downloaded from the build job.
$old = if ($new.Build -gt 0) { "$($new.Major).$($new.Minor).$($new.Build - 1)" } elseif ($new.Minor -gt 0) { "$($new.Major).$($new.Minor - 1).0" } elseif ($new.Major -gt 0) { "$($new.Major - 1).0.0" } else { throw 'No lower baseline version' }
$rsa = [Security.Cryptography.RSA]::Create(3072)
try {
    $target = Copy-Item "built-artifact/windows/dist/JustTypeIt-Setup-$new.exe" $root.FullName -PassThru
    $zip = [IO.Compression.ZipFile]::OpenRead("$PWD/built-artifact/windows/dist/JustTypeIt-$new-win-x64-portable.zip")
    try { $dll = $zip.GetEntry('JustTypeIt.dll').Open(); try { $dllHash = (Get-FileHash -InputStream $dll).Hash } finally { $dll.Dispose() } } finally { $zip.Dispose() }
    $pin = [Convert]::ToBase64String($rsa.ExportSubjectPublicKeyInfo())
    $bytes = [Text.Encoding]::ASCII.GetBytes("JustTypeIt-win-x64-setup`n$new`n$($target.Length)`n$((Get-FileHash $target.FullName).Hash)`n")
    [IO.File]::WriteAllBytes("$root/windows-update.txt", $bytes)
    [IO.File]::WriteAllBytes("$root/windows-update.txt.sig", $rsa.SignData($bytes, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1))
    New-Item -ItemType Directory "$temp/windows/installer", "$temp/windows/JustTypeIt" | Out-Null
    Copy-Item LICENSE $temp.FullName
    Copy-Item windows/JustTypeIt/AppIcon.ico "$temp/windows/JustTypeIt"
    Copy-Item windows/installer/JustTypeIt.iss "$temp/windows/installer"
    dotnet publish windows/JustTypeIt/JustTypeIt.csproj -c Release -r win-x64 --self-contained true "-p:Version=$old" "-p:WindowsUpdatePublicKey=$pin" -o "$temp/windows/dist/JustTypeIt"
    if ($LASTEXITCODE) { throw 'Baseline publish failed' }
    $iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
    if (!(Test-Path $iscc)) { choco install innosetup --no-progress -y; if ($LASTEXITCODE) { throw 'Inno Setup unavailable' } }
    & $iscc "/DAppVersion=$old" "/O$root" "$temp/windows/installer/JustTypeIt.iss"
    if ($LASTEXITCODE) { throw 'Baseline Setup compilation failed' }
    Copy-Item $PSCommandPath "$root/worker.ps1"
    @{ old=$old; new=$new.ToString(); mode=$env:JTI_TEST_MODE; dllHash=$dllHash } | ConvertTo-Json | Set-Content "$root/fixture.json"
    $password = ConvertTo-SecureString ('Aa1!' + [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))) -AsPlainText -Force
    $user = New-LocalUser -Name $account -Password $password
    $users = Get-LocalGroup -SID 'S-1-5-32-545'
    if ($user.SID -notin (Get-LocalGroupMember $users.Name).SID) { Add-LocalGroupMember $users.Name $user }
    $logs = New-Item -ItemType Directory "$root\logs"
    & icacls $root.FullName /grant "*$($user.SID):(OI)(CI)RX" | Out-Null
    if ($LASTEXITCODE) { throw 'Cannot grant worker read access to fixtures' }
    & icacls $logs.FullName /grant "*$($user.SID):(OI)(CI)M" | Out-Null
    if ($LASTEXITCODE) { throw 'Cannot grant worker write access to diagnostics' }
    $progress = "$logs\progress.txt"
    $start = [Diagnostics.ProcessStartInfo]::new((Get-Process -Id $PID).Path)
    $start.UseShellExecute = $false; $start.WorkingDirectory = $root.FullName
    $start.UserName = $account; $start.Domain = $env:COMPUTERNAME
    $start.Password = $password; $start.LoadUserProfile = $true
    foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',"$root\worker.ps1",'-Worker') { $start.ArgumentList.Add($arg) }
    Start-Service seclogon -ErrorAction Stop
    Write-Host 'Starting standard-user process with loaded profile; 45s to first log, 8m total'
    $child = [Diagnostics.Process]::Start($start)
    $clock = [Diagnostics.Stopwatch]::StartNew(); $seen = 0
    do {
        $done = $child.WaitForExit(1000)
        if (Test-Path $progress) {
            $lines = @(Get-Content -LiteralPath $progress)
            while ($seen -lt $lines.Count) { Write-Host $lines[$seen]; $seen++ }
        }
        if (!$done -and (($seen -eq 0 -and $clock.Elapsed.TotalSeconds -gt 45) -or $clock.Elapsed.TotalMinutes -gt 8)) {
            $child.Kill($true); throw 'Standard-user worker timed out; see timestamped phases above'
        }
    } until ($done)
    if ($child.ExitCode -ne 0 -or !(Test-Path $progress) -or (Get-Content $progress -Tail 1) -notmatch 'PASS: release DLL, relaunch mode, saved draft, preferences and startup registration$') {
        throw "Standard-user worker failed or did not complete: exit $($child.ExitCode)"
    }
    Write-Host "PASS: $old -> $new, $env:JTI_TEST_MODE, exact release package; opt-out, changed package, draft and preferences checked"
} finally {
    $rsa.Dispose()
    if ($logs) { Copy-Item $logs.FullName "$env:GITHUB_WORKSPACE\lifecycle-diagnostics" -Recurse }
    if ($user) { Remove-LocalUser -SID $user.SID }
    Remove-Item -LiteralPath $temp.FullName, $root.FullName -Recurse -Force
}
