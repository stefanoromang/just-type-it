# Run from the repository root, only on ephemeral GitHub-hosted Windows runners.
param([switch]$Worker)
$ErrorActionPreference = 'Stop'

function Wait-For($description, [scriptblock]$check, $seconds = 60) {
    $end = [datetime]::UtcNow.AddSeconds($seconds)
    do {
        $result = & $check
        if ($result) { return $result }
        Start-Sleep -Milliseconds 250
    } while ([datetime]::UtcNow -lt $end)
    throw "Timed out: $description"
}

function Run-UserTest {
    # The task has its own profile, HKCU and desktop. Never use a developer's install or draft.
    $account = Split-Path -Leaf $PSScriptRoot
    if ($account -notmatch '^JtiCI[a-f0-9]{12}$' -or $env:USERNAME -ne $account -or
        $PSScriptRoot -ne (Join-Path $env:ProgramData $account) -or
        ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Expected the dedicated unprivileged CI worker'
    }
    $config = Get-Content "$PSScriptRoot\fixture.json" -Raw | ConvertFrom-Json
    $store = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'JustTypeIt'
    $install = Join-Path $env:LOCALAPPDATA 'Programs\Just Type It CI'
    $settings = 'HKCU:\Software\JustTypeIt\Updates'
    $uninstall = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6F8B2C4E-3D7A-4E21-9B5C-1A2D3E4F5A6B}_is1'
    foreach ($path in $store, $install, $settings, $uninstall) {
        if (Test-Path -LiteralPath $path) { throw "Refusing pre-existing user state: $path" }
    }
    $exe = "$install\JustTypeIt.exe"
    $version = { (Get-ItemProperty -LiteralPath $uninstall -ErrorAction SilentlyContinue).DisplayVersion }
    $baseline = Start-Process "$PSScriptRoot\JustTypeIt-Setup-$($config.old).exe" -ArgumentList "/CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /TASKS=startup /DIR=`"$install`"" -PassThru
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

    function Check-OldEditor($reason) {
        $app = Start-Process $exe -PassThru
        Wait-For "$reason must continue to the old editor" { $app.Refresh(); $app.MainWindowTitle -eq 'Just Type It' } | Out-Null
        if ((& $version) -ne $config.old -or (Get-ItemProperty $settings).InstallAfter -or !(Test-Path $staged)) { throw "${reason}: unexpected Setup handoff" }
        if (!$app.CloseMainWindow()) { throw 'Could not close editor' }
        Wait-For 'editor closes to tray' { $app.Refresh(); !$app.HasExited -and $app.MainWindowHandle -eq 0 } | Out-Null
        # Close hides the form by design. Stop only this disposable tray PID after the close/save.
        $app.Kill(); $app.WaitForExit()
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
        $app.Refresh(); if ($app.MainWindowTitle -eq 'Just Type It') { throw 'Editor opened in tray mode' }
        $show = [Threading.EventWaitHandle]::OpenExisting('JustTypeIt.ShowWindow'); try { [void]$show.Set() } finally { $show.Dispose() }
    }
    Wait-For 'updated editor opens' { $app.Refresh(); $app.MainWindowTitle -eq 'Just Type It' } | Out-Null
    if (!$app.CloseMainWindow()) { throw 'Updated editor did not close' }
    Wait-For 'updated editor closed to tray' { $app.Refresh(); !$app.HasExited -and $app.MainWindowHandle -eq 0 } | Out-Null
    if ((Get-FileHash "$install\JustTypeIt.dll").Hash -ne $config.dllHash -or
        [IO.File]::ReadAllText("$store\draft.txt") -cne $draft -or
        (Get-Content "$store\prefs.json" -Raw | ConvertFrom-Json).WordTarget -ne 321 -or
        (Get-ItemProperty $runKey).JustTypeIt -ne $startup) { throw 'Installed assembly, draft, preferences or startup registration mismatch' }
    $app.Kill(); $app.WaitForExit()
}

if ($Worker) {
    try { Run-UserTest; exit 0 } catch { $_ | Out-String | Set-Content "$env:TEMP\jti-lifecycle-error.txt"; exit 1 }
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
    $password = 'Aa1!' + [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
    $user = New-LocalUser -Name $account -Password (ConvertTo-SecureString $password -AsPlainText -Force)
    $users = Get-LocalGroup -SID 'S-1-5-32-545'
    if ($user.SID -notin (Get-LocalGroupMember $users.Name).SID) { Add-LocalGroupMember $users.Name $user }
    $action = New-ScheduledTaskAction -Execute (Get-Process -Id $PID).Path -Argument "-NoProfile -NonInteractive -File `"$root\worker.ps1`" -Worker" -WorkingDirectory $root.FullName
    Register-ScheduledTask -TaskName $account -User "$env:COMPUTERNAME\$account" -Password $password -RunLevel Limited -Action $action | Out-Null
    Start-ScheduledTask -TaskName $account
    Wait-For 'standard user lifecycle task' {
        $info = Get-ScheduledTaskInfo -TaskName $account
        $info.LastRunTime.Year -gt 2000 -and (Get-ScheduledTask $account).State -eq 'Ready' -and $info.LastTaskResult -ne 267009
    } 480 | Out-Null
    $result = (Get-ScheduledTaskInfo -TaskName $account).LastTaskResult
    if ($result) { Get-Content "$env:SystemDrive\Users\$account\AppData\Local\Temp\jti-lifecycle-error.txt" -ErrorAction SilentlyContinue; throw "Worker failed: $result" }
    Write-Host "PASS: $old -> $new, $env:JTI_TEST_MODE, exact release package; opt-out, changed package, draft and preferences checked"
} finally {
    $rsa.Dispose()
    if (Get-ScheduledTask -TaskName $account -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName $account -Confirm:$false }
    if ($user) { Remove-LocalUser -SID $user.SID }
    Remove-Item -LiteralPath $temp.FullName, $root.FullName -Recurse -Force
}
